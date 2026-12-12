"""Tiny synthetic, non-runnable PE files for testing the offline scanner."""

from pathlib import Path
import re
import struct


_MARKER = b'MZ AC8 synthetic test fixture'

# name, RVA, file offset, length, characteristics
_SECTIONS = (
    (b'.text', 0x1000, 0x0200, 0x3000, 0x60000020),
    (b'.rdata', 0x4000, 0x3200, 0x2000, 0x40000040),
    (b'.pdata', 0x6000, 0x5200, 0x0200, 0x40000040),
)


def _offset(rva, length):
    for _, start, raw, size, _ in _SECTIONS:
        if start <= rva and rva + length <= start + size:
            return raw + rva - start
    raise ValueError('Fixture write outside a section')


def patch(path, rva, bytes_to_write):
    """Change a generated test fixture only, with its fixed section layout."""
    with Path(path).open('r+b') as stream:
        if stream.read(len(_MARKER)) != _MARKER:
            raise ValueError('Not a test fixture')
        stream.seek(_offset(rva, len(bytes_to_write)))
        stream.write(bytes_to_write)


def _masked_yaw():
    # Independent of the production scanner. Change every wildcard byte.
    source = (Path(__file__).resolve().parents[1] / 'native/src/yaw_signature.h').read_text('utf-8')

    def array(name):
        block = source.split(name + '[]={', 1)[1].split('};', 1)[0]
        return bytes(int(x, 16) for x in re.findall(r'0x[0-9A-Fa-f]{2}', block))

    return bytes(b if mask else b ^ 0x5A for b, mask in zip(array('yawCode'), array('yawMask'), strict=True))


def make_fixture(path, *, shift=0, image_base=0x140000000):
    """Return expected RVAs, unrelated to any real build's address table."""
    if not 0 <= shift <= 0x800 or shift % 8:
        raise ValueError('Shift must be 8-byte aligned and in [0, 0x800]')
    rvas = {name: addr + shift for name, addr in {
        'yaw': 0x1100, 'select': 0x2000, 'site': 0x2100, 'update': 0x2200,
        'cache': 0x2300, 'actor': 0x2400, 'vtable': 0x4100,
    }.items()}
    data = bytearray(0x5400)
    data[:len(_MARKER)] = _MARKER
    struct.pack_into('<I', data, 0x3C, 0x80)
    struct.pack_into('<4sHHIIIHH', data, 0x80, b'PE\0\0', 0x8664, len(_SECTIONS),
                     0x65432100, 0, 0, 0xF0, 0x22)
    opt = 0x98
    struct.pack_into('<H', data, opt, 0x20B)
    struct.pack_into('<QII', data, opt + 24, image_base, 0x1000, 0x200)
    struct.pack_into('<II', data, opt + 56, 0x7000, 0x200)
    struct.pack_into('<I', data, opt + 108, 16)
    for i, (name, rva, raw, size, flags) in enumerate(_SECTIONS):
        struct.pack_into('<8sIIII12xI', data, opt + 0xF0 + i * 40, name, size, rva, size, raw, flags)

    def put(rva, blob):
        offset = _offset(rva, len(blob))
        data[offset:offset + len(blob)] = blob

    # The site calls backwards. Raw RVA-as-offset reads must fail.
    rel32 = rvas['select'] - (rvas['site'] + 20)
    put(rvas['site'], bytes.fromhex('488b8be81a0000 4533c9 4533c0 33d2 e8') + struct.pack('<i', rel32))
    put(rvas['cache'], bytes.fromhex('488d81a0140000 c3'))
    functions = {
        'yaw': _masked_yaw(),
        'select': bytes.fromhex('48895c2418 55 57 4157 4883ec20 f30f1081fc060000 c3'),
        'update': bytes.fromhex('488bc4 48895818 57 4881ec40010000 c3'),
        'actor': bytes.fromhex(
            '48895c2408 4889742410 57 4883ec20 488bd9 488bf2 33ff 33d2 '
            '488b81a0010000 0f108020020000 c3'
        ),
    }
    # Exception table records with a shared minimal unwind info stub.
    struct.pack_into('<II', data, opt + 112 + 3 * 8, 0x6000, 12 * len(functions))
    put(0x5F00, bytes.fromhex('01000000'))
    for i, (name, code) in enumerate(functions.items()):
        start = rvas[name]
        put(start, code)
        put(0x6000 + i * 12, struct.pack('<III', start, start + len(code), 0x5F00))

    # LEA RAX, [RIP+disp32] and a table of full preferred-base VAs.
    lea = 0x2500 + shift
    put(lea, bytes.fromhex('488d05') + struct.pack('<i', rvas['vtable'] - lea - 7))
    slots = [rvas['cache']] * 243
    slots[240:243] = [rvas['select'], rvas['update'], rvas['actor']]
    put(rvas['vtable'], b''.join(struct.pack('<Q', image_base + target) for target in slots))
    target = Path(path)
    if target.exists():
        with target.open('rb') as stream:
            if stream.read(len(_MARKER)) != _MARKER:
                raise ValueError('Not a test fixture')
    target.write_bytes(data)
    return rvas
