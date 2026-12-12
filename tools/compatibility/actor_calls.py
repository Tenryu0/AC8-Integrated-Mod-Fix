"""Local evidence for direct calls to already-discovered actor candidates.

Counts are sites, not distinct functions. Verification establishes an instruction
boundary on a linear fall-through path, not execution, reachability along other
paths, the type of the receiver or the identity of the target.
"""
from bisect import bisect_right
import re
from struct import Struct

from capstone import Cs, CS_ARCH_X86, CS_MODE_64


_SAMPLE = 24
_MAX_PREFIX = 8192
_DECODE_BUDGET = 4 * 1024 * 1024
_CALL = re.compile(b'\xe8')
_DISP = Struct('<i')


def _verified(decoder, code, start, site):
    pos = start
    for address, size, mnemonic, _ in decoder.disasm_lite(code, start):
        if address != pos:
            return False
        if address == site:
            return mnemonic == 'call' and size == 5
        # A byte sequence after an unconditional transfer may be data or
        # reachable only by a different path. Do not restart decoding there.
        op = mnemonic.split()[-1]  # also handles prefixes such as "repz ret"
        if op in ('jmp', 'ljmp', 'hlt', 'sysexit') or op.startswith(
                ('ret', 'iret', 'int', 'ud', 'sysret')):
            return False
        pos += size
    return False


def incoming_calls(image, functions, targets):
    """Scan executable bytes once. Only matched sites consume a decoding budget.

    functions is Image.functions() or [] if unavailable. Each target gets up to
    24 verified examples; all raw hits count, including budget-limited ones.
    """
    results = {rva: dict(raw_count=0, verified_count=0, unverified_count=0,
                         callers=[], unverified={}, sample_limit=_SAMPLE,
                         max_prefix_bytes=_MAX_PREFIX, decode_budget_bytes=_DECODE_BUDGET)
               for rva in sorted(set(targets))}
    if not results:
        return results
    decoder = Cs(CS_ARCH_X86, CS_MODE_64)
    remaining = _DECODE_BUDGET
    for section in image.sections:
        if not section.executable or section.size < 5:
            continue
        offset = section.raw_offset
        bias = section.rva - offset
        # Only E8 + four displacement bytes wholly inside one section.
        for match in _CALL.finditer(image.data, offset, offset + section.size - 4):
            raw = match.start()
            site = raw + bias
            target = site + 5 + _DISP.unpack_from(image.data, raw + 1)[0]
            item = results.get(target)
            if item is None:
                continue
            item['raw_count'] += 1
            index = bisect_right(functions, (site + 1,)) - 1
            if index < 0 or functions[index][1] < site + 5:
                reason = 'no_range'
            else:
                start = functions[index][0]
                length = site + 5 - start
                if length > _MAX_PREFIX:
                    reason = 'prefix_limit'
                elif length > remaining:
                    reason = 'budget'
                else:
                    remaining -= length
                    if _verified(decoder, image.read(start, length), start, site):
                        item['verified_count'] += 1
                        if len(item['callers']) < _SAMPLE:
                            item['callers'].append(dict(start=start, site=site))
                        continue
                    reason = 'not_boundary_or_unreachable'
            item['unverified_count'] += 1
            counts = item['unverified']
            counts[reason] = counts.get(reason, 0) + 1
    return results
