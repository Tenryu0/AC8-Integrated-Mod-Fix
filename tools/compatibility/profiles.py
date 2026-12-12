"""Read the actual native guards. Reference RVAs are only for post-scan comparisons."""
from dataclasses import dataclass
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[2]
BASELINE = '26581806'
ISSUE = 'https://github.com/CreeperUX/AC8-Integrated-Mod/issues/13'
# andyraptor007, Issue #13 §§2–4. Preserve the published values independently
# of the local C++ tables so drift is visible. The actor entry is an estimate.
ISSUE_IDENTITY = {
    'file_size': 551534192, 'timestamp': 0x6AF3D2BA, 'size_of_image': 0x215F4000,
    'image_base': 0x140000000,
    'sha256': '388CF1CD0E9EF5C4ED3D447451C3E203DC3BF93AABB93E23948C1D5DF0AE608F',
}
ISSUE_RVAS = {
    'yaw': 0x04D2E420, 'select': 0x728E490, 'site': 0x7D6EDAC,
    'vtable': 0xC9E94E0, 'update': 0x70BB590, 'cache': 0x48F1170, 'actor': 0x3FCD550,
}


@dataclass(frozen=True)
class Signature:
    code: bytes
    mask: bytes
    source: str

    def __post_init__(self):
        if (not any(self.mask) or len(self.mask) != len(self.code)
                or not set(self.mask) <= {0, 255}):
            raise ValueError(f'签名与掩码不匹配 {self.source}')

    def matches(self, image):
        """Anchor on the longest fixed run, verify every other fixed run too."""
        spans = [(m.start(), self.code[m.start():m.end()])
                 for m in re.finditer(b'\xff+', self.mask)]
        delta, anchor = max(spans, key=lambda item: len(item[1]))
        for s in image.sections:
            if not s.executable or s.virtual_size < len(self.code) or s.size < len(self.code):
                continue
            pos = s.raw_offset + delta
            stop = s.raw_offset + s.size - len(self.code) + delta + len(anchor)
            while (pos := image.data.find(anchor, pos, stop)) >= 0:
                start = pos - delta
                if all(image.data.startswith(part, start + offset) for offset, part in spans):
                    yield s.rva + start - s.raw_offset
                pos += 1  # Count overlapping hits as well.

    def pattern(self):
        return ' '.join(f'{b:02X}' if m else '??' for b, m in zip(self.code, self.mask))


def _array(text, name):
    arrays = re.findall(rf'\b{name}\s*\[\s*\]\s*=\s*\{{([^}}]+)\}}\s*;', text)
    if len(arrays) != 1:
        raise ValueError(f'找不到唯一源码数组 {name}，请核对源码格式')
    return arrays[0]


def _bytes(text, name):
    return bytes(int(s.strip(), 0) for s in _array(text, name).rstrip().rstrip(',').split(','))


def _rows(text, array, fields):
    rows = {}
    for line in _array_rows(text, array):
        values = [v.strip() for v in line.split(',')]
        if values[-1] in ('true', 'false'):
            values.pop()
        stamp, size, *rvas = [int(s, 0) for s in values]
        if (stamp, size) in rows:
            raise ValueError(f'版本表中存在重复 PE 身份 {array}')
        rows[stamp, size] = dict(zip(fields, rvas, strict=True))
    return rows


def _array_rows(text, name):
    block = re.search(rf'\b{name}\s*\[\s*\]\s*=\s*\{{(.*?)\}}\s*;', text, re.S)
    if not block:
        raise ValueError(f'找不到版本表 {name}')
    return re.findall(r'\{([^{}]+)\}', block[1])


def load_profiles(root=ROOT):
    def source(name):
        text = (root / 'native/src' / name).read_text(encoding='utf-8')
        return re.sub(r'//[^\n]*|/\*.*?\*/', '', text, flags=re.S)

    yaw = source('yaw_signature.h')
    helmet = source('helmet_selection.h')
    camera = source('native_camera.h')
    patterns = {'yaw': Signature(_bytes(yaw, 'yawCode'), _bytes(yaw, 'yawMask'),
                                 'yaw_signature.h · yawCode/yawMask')}
    for key, array, length in [('select', 'entry_bytes', 21), ('site', 'caller', 16),
                               ('update', 'update_bytes', 15), ('cache', 'cache_bytes', 8),
                               ('actor', 'actor_bytes', 7)]:
        is_f2 = key in ('select', 'site')
        file = 'helmet_selection.h' if is_f2 else 'native_camera.h'
        code = _bytes(helmet if is_f2 else camera, array)
        patterns[key] = Signature(code, b'\xff' * length, f'{file} · {array}')
    if (patterns['site'].code[-1] != 0xE8 or not re.search(r'build\.actor\s*\+\s*0x19\b', camera)
            or not re.search(r'build->vtable\s*\+\s*241\s*\*\s*sizeof', camera)):
        raise ValueError('原生调用点、actor 位移或虚表槽规则变化，请先复核扫描规则')
    f2 = _rows(helmet, 'builds', ('select', 'site'))
    f3 = _rows(camera, 'camera_builds', ('vtable', 'update', 'cache', 'actor'))
    if not f2 or f2.keys() != f3.keys():
        raise ValueError('F2 和 F3 源码版本表不一致')
    tables = {key: f2[key] | f3[key] for key in f2}
    hashes = json.loads((root / 'version.json').read_text(encoding='utf-8'))['supported_game_builds']
    return patterns, tables, hashes
