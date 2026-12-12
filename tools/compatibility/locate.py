"""Offline AC8 guard analysis. This module has no build IDs or reference RVAs."""
from bisect import bisect_left, bisect_right
from collections import defaultdict
import re
import struct

from capstone import Cs, CS_AC_READ, CS_ARCH_X86, CS_MODE_64
from capstone.x86 import X86_OP_MEM, X86_REG_RAX

from .actor_context import diagnostics

CONFIRMED, CANDIDATE, CONFLICT, FAILED = '已确认', '候选', '冲突', '失败'
SAMPLE = 24
SLOT = 241
ACTOR_OFFSET = 0x19


def result(raw, candidates, reason, *, tentative=False, **details):
    """Count all matches, limit only the examples serialized into a report."""
    candidates = sorted(set(candidates))
    unique = len(candidates) == 1
    if unique:
        status = CANDIDATE if tentative else CONFIRMED
    else:
        status = CONFLICT if raw else FAILED
    return dict(status=status, rva=candidates[0] if unique else None, reason=reason,
                match_count=len(raw), hits=raw[:SAMPLE], candidate_count=len(candidates),
                candidates=candidates[:SAMPLE], **details)


def helmet(image, selects, sites):
    # Native caller[] ends in E8. Its signed displacement is *after* the signature.
    entries = set(selects)
    calls = []
    for site in sites:
        target = None
        if image.section(site, 20):
            disp, = struct.unpack('<i', image.read(site + 16, 4))
            target = site + 20 + disp
        calls.append(dict(site=site, return_rva=site + 20, target=target, linked=target in entries))
    links = [c for c in calls if c['linked']]
    reason = f'入口 21 字节，调用点 16 字节。site + 0x14 + 有符号 rel32 指向入口的组合有 {len(links)} 组。'
    if not links and (selects or sites):
        reason += '不能证明两者相连。'
    # Never confirm the entry alone when several call sites reach it.
    targets = [c['target'] for c in links]
    select = result(selects, targets, reason, tentative=len(links) != 1)
    site = result(sites, [c['site'] for c in links], reason,
                  calls=calls[:SAMPLE], linked_calls=links[:SAMPLE], link_count=len(links))
    return select, site


# Common x64 LEA r64,[RIP+disp32]. A reference is corroboration, not proof of class identity.
LEA = re.compile(rb'[\x48\x4c]\x8d[\x05\x0d\x15\x1d\x25\x2d\x35\x3d]')


def plausible_lea(image, functions, decoder, rva):
    # A raw LEA pattern can also occur inside an immediate. Check instruction
    # boundaries when a nearby RUNTIME_FUNCTION describes the containing code.
    idx = bisect_right(functions, (rva, image.size_of_image)) - 1
    if idx < 0:
        return True
    start, end = functions[idx]
    if rva >= end or rva - start > 4096:
        return True
    if rva + 7 > end:
        return False
    code = image.read(start, rva + 7 - start)
    return any(address == rva and op == 'lea' and size == 7
               for address, size, op, _ in decoder.disasm_lite(code, start))


def table_references(image, bases, functions):
    decoder = Cs(CS_ARCH_X86, CS_MODE_64)
    refs = defaultdict(list)
    if bases:
        for s in image.sections:
            if not s.executable or s.size < 7:
                continue
            for m in LEA.finditer(image.data, s.raw_offset, s.raw_offset + s.size - 4):
                pos = m.start()
                rva = s.rva + pos - s.raw_offset
                target = rva + 7 + struct.unpack_from('<i', image.data, pos + 3)[0]
                if target in bases and plausible_lea(image, functions, decoder, rva):
                    refs[target].append(rva)
    return refs


def table_links(image, updates):
    """Look for preferred VAs, never file offsets, RVAs or runtime ASLR addresses."""
    targets = {image.image_base + rva for rva in updates}
    if not targets:
        return [], []
    slots, links = [], []
    view = memoryview(image.data)
    for s in image.sections:
        if not s.readable or s.executable or s.writable:
            continue
        start = s.raw_offset + (-s.rva % 8)
        size = (s.raw_offset + s.size - start) // 8 * 8
        if size <= 0:
            continue
        for index, (value,) in enumerate(struct.iter_unpack('<Q', view[start:start + size])):
            if value not in targets:
                continue
            slot = s.rva + start - s.raw_offset + index * 8
            slots.append(slot)
            base = slot - SLOT * 8
            if image.section(base, (SLOT + 2) * 8) != s:
                continue
            neighbors = []
            for n in (0, SLOT - 1, SLOT + 1):
                va, = struct.unpack('<Q', image.read(base + n * 8, 8))
                code = image.section(va - image.image_base)
                if not code or not code.executable:
                    break
                neighbors.append(va - image.image_base)
            else:
                links.append(dict(vtable=base, slot=slot, update=value - image.image_base,
                                  first=neighbors[0], before=neighbors[1], after=neighbors[2]))
    return slots, links


def camera(image, updates, functions):
    slots, links = table_links(image, updates)
    refs = table_references(image, {link['vtable'] for link in links}, functions)
    for link in links:
        addresses = refs.get(link['vtable'], [])
        link.update(lea_count=len(addresses), lea_rvas=addresses[:SAMPLE])
    supported = [link for link in links if link['lea_count']]
    choices = supported or links
    reason = (f'只读数据中有 {len(slots)} 个指向 update 签名的 VA。'
              f'槽 241 反推表首且槽 0、240、242 均指向代码的有 {len(links)} 组，'
              f'其中另有 RIP 相对 LEA 模式指向表首的有 {len(supported)} 组。')
    if not supported:
        reason += '缺少表首交叉引用，不能确认虚表起点。'
    tables = result(slots, [x['vtable'] for x in choices], reason, tentative=not supported,
                    links=(supported + [x for x in links if not x['lea_count']])[:SAMPLE],
                    link_count=len(links), supported_count=len(supported))
    selected = [x['update'] for x in choices] if choices else updates
    update = result(updates, selected, reason, tentative=len(supported) != 1)
    return update, tables


def actor_evidence(decoder, image, start, end):
    """Decode from the proposed start, never from a raw mid-instruction byte hit."""
    pos = start + ACTOR_OFFSET
    # Bound the supplementary root-field check to a short straight-line window.
    block = image.read(start, min(end - start, 128))
    decoded = False
    root_read = None
    for insn in decoder.disasm(block, start):
        if insn.address == pos:
            if insn.mnemonic != 'mov' or insn.size != 7:
                return None
            decoded = True
        elif insn.address > pos:
            if not decoded or insn.mnemonic.startswith(('j', 'call', 'ret', 'int')):
                break
            if insn.mnemonic != 'lea' and any(
                    op.type == X86_OP_MEM and op.mem.base == X86_REG_RAX and not op.mem.index
                    and op.mem.disp == 0x220 and op.access & CS_AC_READ for op in insn.operands):
                root_read = insn.address
                break
            if any(insn.reg_name(reg) in ('rax', 'eax', 'ax', 'al', 'ah') for reg in insn.regs_access()[1]):
                break
        elif insn.mnemonic.startswith(('ret', 'int3', 'jmp')):
            break
    if decoded:
        return dict(start=start, fingerprint=pos, root_220_read=root_read)
    return None


def actor(image, hits, functions, note):
    decoder = Cs(CS_ARCH_X86, CS_MODE_64)
    decoder.detail = True
    evidence = []
    eligible = 0
    for hit in hits:
        start = hit - ACTOR_OFFSET
        section = image.section(start, ACTOR_OFFSET + 7)
        if not section or not section.executable:
            continue
        end = section.rva + section.size
        if functions:
            index = bisect_left(functions, (start,))
            if index == len(functions) or functions[index][0] != start:
                continue
            end = functions[index][1]
            if end < hit + 7:
                continue
        eligible += 1
        detail = actor_evidence(decoder, image, start, end)
        if detail:
            evidence.append(detail)
    reason = (note + f'从 7 字节指纹回溯 0x19，范围与可用的函数表筛选后有 {eligible} 项，'
              f'指令边界复核后剩 {len(evidence)} 项。'
              '后续 [rax+0x220] 读取仅作旁证。不能凭短指纹或历史外推确认函数语义。')
    return result(hits, [item['start'] for item in evidence], reason, tentative=True,
                  exception_entries=len(functions), eligible_starts=eligible, evidence=evidence)


def locate(image, patterns):
    hits = {name: list(sig.matches(image)) for name, sig in patterns.items()}
    yaw = result(hits['yaw'], hits['yaw'], '按 yawMask 核验全部固定字节，遍历所有可执行节，要求唯一。')
    select, site = helmet(image, hits['select'], hits['site'])
    try:
        functions = image.functions()
        note = '已读取异常目录。' if functions else '没有异常目录，仅作弱候选。'
    except ValueError as error:
        functions = []
        note = f'{error}，不能核对函数边界。'
    update, vtable = camera(image, hits['update'], functions)
    cache = result(hits['cache'], hits['cache'], '精确匹配返回 rcx + 0x14A0 的 getter，要求唯一。')
    actors = actor(image, hits['actor'], functions, note)
    # Diagnostics observe the existing survivors only. They never select a winner.
    anchors = {key: item['rva'] for key, item in [('update', update), ('cache', cache)]
               if item['status'] == CONFIRMED}
    actors['diagnostics'] = diagnostics(image, functions, actors['evidence'][:SAMPLE], anchors)
    return dict(yaw=yaw, select=select, site=site, vtable=vtable, update=update,
                cache=cache, actor=actors)
