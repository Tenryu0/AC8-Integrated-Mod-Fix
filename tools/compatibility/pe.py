"""Read an AMD64 PE32+ as plain bytes. Never load its imports or run its code."""
from dataclasses import asdict, dataclass
import hashlib
from pathlib import Path
import struct


@dataclass(frozen=True)
class Section:
    name: str
    rva: int
    virtual_size: int
    raw_size: int
    raw_offset: int
    executable: bool
    readable: bool
    writable: bool

    @property
    def size(self) -> int:
        # Skip both on-disk alignment padding and virtual zero-fill.
        return min(self.raw_size, self.virtual_size or self.raw_size)


class Image:
    def __init__(self, path):
        self.data = data = Path(path).read_bytes()
        self.file_size = len(data)
        if len(data) < 64 or data[:2] != b'MZ':
            raise ValueError('无效或截断的 DOS 文件头')
        pe, = struct.unpack_from('<I', data, 60)
        opt = pe + 24
        if pe < 64 or opt > len(data) or data[pe:pe + 4] != b'PE\0\0':
            raise ValueError('无效或截断的 PE 文件头')
        machine, count, self.timestamp, opt_size = struct.unpack_from('<HHI8xH', data, pe + 4)
        table = opt + opt_size
        if opt_size < 112 or table > len(data) or not 1 <= count <= 96:
            raise ValueError('PE 可选文件头长度或节区数量异常')
        if machine != 0x8664 or struct.unpack_from('<H', data, opt)[0] != 0x20B:
            raise ValueError('仅支持 x64 (AMD64) PE32+ 文件')
        self.image_base, = struct.unpack_from('<Q', data, opt + 24)
        self.size_of_image, headers = struct.unpack_from('<II', data, opt + 56)
        if not table + count * 40 <= headers <= min(len(data), self.size_of_image):
            raise ValueError('PE 节表截断或文件头大小异常')
        directories, = struct.unpack_from('<I', data, opt + 108)
        if 112 + directories * 8 > opt_size:
            raise ValueError('PE 数据目录超出可选文件头')
        self._exceptions = (0, 0)
        if directories > 3:
            self._exceptions = struct.unpack_from('<II', data, opt + 112 + 3 * 8)

        self.sections = []
        for pos in range(table, table + count * 40, 40):
            name, vsize, rva, size, offset, flags = struct.unpack_from('<8sIIII12xI', data, pos)
            if size and (offset < headers or offset + size > len(data)):
                raise ValueError('PE 节区原始数据超出文件范围或覆盖文件头')
            if rva < headers or rva + (vsize or size) > self.size_of_image:
                raise ValueError('PE 节区 RVA 超出映像范围或覆盖文件头')
            self.sections.append(Section(
                name.partition(b'\0')[0].decode('ascii', 'replace'), rva, vsize, size, offset,
                bool(flags & 0x20000000), bool(flags & 0x40000000), bool(flags & 0x80000000),
            ))
        self._check_ranges((s.raw_offset, s.raw_size) for s in self.sections)
        self._check_ranges((s.rva, s.virtual_size or s.raw_size) for s in self.sections)
        self.sha256 = hashlib.sha256(data).hexdigest().upper()

    @staticmethod
    def _check_ranges(ranges):
        end = 0
        for start, size in sorted(ranges):
            if size:
                if start < end:
                    raise ValueError('PE 节区重叠，无法唯一映射文件偏移和 RVA')
                end = start + size

    def section(self, rva: int, size: int = 1) -> Section | None:
        """Return a single file-backed section containing the entire requested range."""
        if size > 0:
            for section in self.sections:
                if section.rva <= rva and rva + size <= section.rva + section.size:
                    return section
        return None

    def read(self, rva: int, size: int) -> bytes:
        section = self.section(rva, size)
        if section is None:
            raise ValueError(f'RVA {rva:#x} 长度 {size} 无法映射到单个文件节区')
        start = section.raw_offset + rva - section.rva
        return self.data[start:start + size]

    def functions(self) -> list[tuple[int, int]]:
        """Return half-open code ranges recorded by the x64 exception directory."""
        rva, size = self._exceptions
        if not rva and not size:
            return []
        if not rva or not size or size % 12:
            raise ValueError('PE 异常目录地址或长度异常')
        functions = []
        for start, end, unwind in struct.iter_unpack('<III', self.read(rva, size)):
            if start == end == unwind == 0:
                continue
            section = self.section(start, end - start)
            if section is None or not section.executable:
                raise ValueError(f'异常目录中的函数范围无效 {start:#x}–{end:#x}')
            functions.append((start, end))
        functions.sort()
        if any(functions[i][0] < functions[i-1][1] for i in range(1, len(functions))):
            raise ValueError('PE 异常目录中的函数范围重叠')
        return functions

    def metadata(self) -> dict:
        return {
            'file_size': self.file_size,
            'sha256': self.sha256,
            'timestamp': self.timestamp,
            'size_of_image': self.size_of_image,
            'image_base': self.image_base,
            'sections': [dict(asdict(s), size=s.size) for s in self.sections],
        }
