"""Bounded, advisory comparison of the already-filtered camera actor candidates.

No build tables, historical addresses or scoring. All addresses below are RVAs.
"""
from bisect import bisect_left
from collections import deque
import hashlib

from capstone import CS_AC_READ, CS_AC_WRITE, CS_ARCH_X86, CS_GRP_JUMP, CS_MODE_64, Cs, CsError
from capstone.x86 import X86_OP_IMM, X86_OP_MEM, X86_OP_REG, X86_REG_RIP

from .actor_calls import incoming_calls

WINDOW = 2048
STATES = 512
SAMPLE = 24
POSITION = 0x220
POSITION_SIZE = 24  # native_camera.h copies three doubles, not just the first load.
VOLATILE = {'rax', 'rcx', 'rdx', 'r8', 'r9', 'r10', 'r11'}
ARGUMENTS = ('rcx', 'rdx', 'r8', 'r9')
FAMILY = {}
for _names in ('rax eax ax al ah', 'rcx ecx cx cl ch', 'rdx edx dx dl dh', 'rbx ebx bx bl bh',
               'rdi edi di dil', 'rsi esi si sil', 'rbp ebp bp bpl'):
    FAMILY.update(dict.fromkeys(_names.split(), _names.split()[0]))
for _i in range(8, 16):
    FAMILY.update({f'r{_i}{suffix}': f'r{_i}' for suffix in ('', 'b', 'w', 'd')})


def _memory_offset(insn, op, aliases):
    if op.type != X86_OP_MEM or op.mem.index or op.mem.segment or insn.addr_size != 8:
        return None
    base = insn.reg_name(op.mem.base)
    if base in aliases:
        return aliases[base] + op.mem.disp
    return None


def _advance(insn, aliases):
    """Track only exact 64-bit copies and constant displacements. No stack reconstruction."""
    after = aliases.copy()
    for reg in insn.regs_access()[1]:
        after.pop(FAMILY.get(insn.reg_name(reg)), None)
    if insn.mnemonic.split()[-1] == 'call':
        for name in VOLATILE:
            after.pop(name, None)
    ops = insn.operands
    if len(ops) == 2 and ops[0].type == X86_OP_REG and ops[0].size == 8:
        dest = insn.reg_name(ops[0].reg)
        src = ops[1]
        value = None
        if insn.mnemonic == 'mov' and src.type == X86_OP_REG:
            value = aliases.get(insn.reg_name(src.reg))
        elif insn.mnemonic == 'lea':
            value = _memory_offset(insn, src, aliases)
        elif insn.mnemonic in ('add', 'sub') and src.type == X86_OP_IMM and dest in aliases:
            value = aliases[dest] + (src.imm if insn.mnemonic == 'add' else -src.imm)
        if dest in FAMILY and value is not None:
            after[dest] = value
    return after


def _shape(insn):
    """Ignore PC-relative layout and immediates when grouping similar prefixes."""
    tokens = [insn.mnemonic]
    for op in insn.operands:
        if op.type == X86_OP_REG:
            tokens.append(insn.reg_name(op.reg))
        elif op.type == X86_OP_MEM:
            mem = op.mem
            displacement = '*' if mem.base == X86_REG_RIP or not mem.base else mem.disp
            tokens.append(f'{op.size}:{mem.base}:{mem.index}:{mem.scale}:{displacement}')
        else:
            tokens.append(f'imm{op.size}')
    return ' '.join(tokens)


def _prefix(decoder, code, start, fingerprint):
    aliases = {'rcx': 0}
    tokens = []
    entry_rcx = False
    after = None
    for insn in decoder.disasm(code, start, count=32):
        tokens.append(_shape(insn))
        if insn.address < fingerprint:
            aliases = _advance(insn, aliases)
        elif insn.address == fingerprint:
            entry_rcx = aliases.get('rcx') == 0
            after = insn.address + insn.size
        if insn.mnemonic.startswith(('ret', 'int', 'jmp', 'ud2')):
            break
    if after is None:
        raise ValueError('顺序解码未到达指纹')
    return after, dict(linear_entry_rcx=entry_rcx, prefix_instructions=len(tokens),
                       shape_sha256=hashlib.sha256('\n'.join(tokens).encode()).hexdigest())


def _zero_test(insn, aliases):
    ops = insn.operands
    if len(ops) != 2 or ops[0].type != X86_OP_REG or ops[0].size != 8:
        return False
    if aliases.get(insn.reg_name(ops[0].reg)) != 0:
        return False
    return ((insn.mnemonic == 'test' and ops[1].type == X86_OP_REG and ops[1].reg == ops[0].reg)
            or (insn.mnemonic == 'cmp' and ops[1].type == X86_OP_IMM and ops[1].imm == 0))


def _reads(insn, aliases, reads, mask):
    # Only plain loads count towards the 24-byte position span. LEA, stores,
    # prefetch, read-modify-write and comparisons cannot establish a copy.
    ops = insn.operands
    if not (insn.mnemonic.startswith(('mov', 'vmov')) and len(ops) >= 2
            and ops[0].type == X86_OP_REG):
        return mask
    for op in ops[1:]:
        offset = _memory_offset(insn, op, aliases)
        if offset is None or not op.access & CS_AC_READ or op.access & CS_AC_WRITE:
            continue
        reads.add((insn.address, offset, op.size, insn.mnemonic))
        lo = max(offset, POSITION)
        hi = min(offset + op.size, POSITION + POSITION_SIZE)
        if hi > lo:
            mask |= ((1 << (hi - lo)) - 1) << (lo - POSITION)
    return mask


def _trace(decoder, image, code, start, after):
    """Track possible paths separately. Never merge partial loads across branches."""
    work = deque([(after, {'rax': 0}, 0, False)])
    seen, reads, tests, indirect, calls, stops = set(), set(), set(), set(), set(), set()
    decoded = {}
    best = 0
    while work:
        pc, aliases, mask, tested = work.popleft()
        state = pc, tuple(sorted(aliases.items())), mask, tested
        if state in seen:
            continue
        if len(seen) >= STATES:
            stops.add('state_limit')
            break
        seen.add(state)
        if not after <= pc < start + len(code):
            stops.add('outside_window')
            continue
        if pc not in decoded:
            decoded[pc] = next(decoder.disasm(code[pc-start:pc-start+15], pc, count=1), None)
        insn = decoded[pc]
        if not insn:
            stops.add('decode_gap')
            continue
        op = insn.mnemonic.split()[-1]
        next_pc = pc + insn.size
        if op.startswith(('ret', 'iret', 'int', 'ud', 'hlt')):
            continue
        if op == 'call' or insn.group(CS_GRP_JUMP):
            if not insn.operands:
                stops.add('unknown_transfer')
                continue
            operand = insn.operands[0]
            target = operand.imm if operand.type == X86_OP_IMM else None
            if op == 'call':
                args = tuple((reg, aliases[reg]) for reg in ARGUMENTS if reg in aliases)
                section = image.section(target) if target is not None else None
                if section and section.executable:
                    calls.add((pc, target, args))
                else:
                    indirect.add(pc)
            else:
                if target is None:
                    stops.add('indirect_jump')
                    continue
                # The path where the pointer is null provides no field evidence.
                if tested and op in ('je', 'jne'):
                    tests.add(pc)
                    work.append((next_pc if op == 'je' else target, aliases, mask, False))
                else:
                    branch_aliases = _advance(insn, aliases)
                    work.append((target, branch_aliases, mask, False))
                    if op != 'jmp':
                        work.append((next_pc, branch_aliases, mask, False))
                continue
        mask = _reads(insn, aliases, reads, mask)
        best = max(best, mask.bit_count())
        work.append((next_pc, _advance(insn, aliases), mask, _zero_test(insn, aliases)))

    return dict(position_bytes_on_one_path=best, null_branches=sorted(tests)[:SAMPLE],
                loads=[dict(site=pc, offset=off, width=size, op=op)
                       for pc, off, size, op in sorted(reads)[:SAMPLE]],
                load_count=len(reads), unresolved_call_sites=sorted(indirect)[:SAMPLE],
                calls=[dict(site=pc, target=target, pointer_registers=dict(args))
                       for pc, target, args in sorted(calls)[:SAMPLE]],
                direct_call_sites=len({pc for pc, _, _ in calls}), stop_reasons=sorted(stops),
                states=len(seen))


def _context(image, functions, entry, decoder):
    start = entry['start']
    index = bisect_left(functions, (start,))
    if index == len(functions) or functions[index][0] != start:
        return dict(error='无可靠的函数边界，不扩展读取')
    end = functions[index][1]
    code = image.read(start, min(end - start, WINDOW))
    after, context = _prefix(decoder, code, start, entry['fingerprint'])
    return dict(end=end, function_size=end - start, window_truncated=end - start > WINDOW,
                **context, **_trace(decoder, image, code, start, after))


def diagnostics(image, functions, entries, anchors):
    """Collect observations, not a second classifier. Input consists only of scan hits."""
    decoder = Cs(CS_ARCH_X86, CS_MODE_64)
    decoder.detail = True
    rows = []
    targets = {e['start'] for e in entries}
    incoming = incoming_calls(image, functions, targets | set(anchors.values())) if targets else {}
    for entry in entries:
        start = entry['start']
        try:
            context = _context(image, functions, entry, decoder)
        except (CsError, ValueError) as error:
            context = dict(error=f'上下文解码失败 {error}')
        callers = {c['start'] for c in incoming[start]['callers']}
        callees = {c['target'] for c in context.get('calls', [])}
        links = []
        shared = {}
        for name, anchor in anchors.items():
            if anchor in callers:
                links.append(f'{name} → actor')
            if anchor in callees:
                links.append(f'actor → {name}')
            common = callers.intersection(c['start'] for c in incoming[anchor]['callers'])
            if common:
                shared[name] = sorted(common)
        rows.append(dict(start=start, incoming=incoming[start], camera_links=links,
                         shared_callers=shared, **context))
    return dict(window_bytes=WINDOW, state_limit=STATES, rows=rows,
                camera_anchors=anchors, sample_limit=SAMPLE,
                position_span=[r['start'] for r in rows if r.get('position_bytes_on_one_path') == POSITION_SIZE],
                direct_camera_edges=[r['start'] for r in rows if r['camera_links']])
