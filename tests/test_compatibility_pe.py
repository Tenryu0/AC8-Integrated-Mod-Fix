"""Exercise the offline PE reader without redistributing a game binary."""
import hashlib
from pathlib import Path
import struct
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools.compatibility.pe import Image


PE = 0x80
OPT = PE + 24
TABLE = OPT + 240
EXCEPTIONS = OPT + 112 + 3 * 8


def sample():
    # Raw offsets deliberately differ from RVAs. The directory points inside a
    # read-only section whose name doesn't reveal its role.
    data = bytearray(0x600)
    struct.pack_into('<2s58xI', data, 0, b'MZ', PE)
    struct.pack_into('<4sHHI8xHH', data, PE, b'PE\0\0', 0x8664, 2, 0x77778888, 240, 0x22)
    struct.pack_into('<H', data, OPT, 0x20B)
    struct.pack_into('<QII', data, OPT + 24, 0x140000000, 0x1000, 0x200)
    struct.pack_into('<II', data, OPT + 56, 0x3000, 0x200)
    struct.pack_into('<I', data, OPT + 108, 16)
    struct.pack_into('<II', data, EXCEPTIONS, 0x2020, 24)
    struct.pack_into('<8sIIII12xI', data, TABLE, b'.text', 0x180, 0x1000, 0x200, 0x200, 0x60000020)
    struct.pack_into('<8sIIII12xI', data, TABLE + 40, b'.rdata', 0x300, 0x2000, 0x200, 0x400, 0x40000040)
    struct.pack_into('<III', data, 0x420, 0x1080, 0x1090, 0x2100)
    struct.pack_into('<III', data, 0x42C, 0x1000, 0x1080, 0x2100)
    data[0x378:0x380] = b'boundary'
    return data


class PeTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.path = Path(folder.name) / '测试 样本.exe'

    def load(self, data):
        self.path.write_bytes(data)
        return Image(self.path)

    def test_identity_and_read_only(self):
        data = sample()
        image = self.load(data)
        info = image.metadata()
        self.assertEqual(info['file_size'], len(data))
        self.assertEqual(info['timestamp'], 0x77778888)
        self.assertEqual(info['image_base'], 0x140000000)
        self.assertEqual(info['size_of_image'], 0x3000)
        self.assertEqual(info['sha256'], hashlib.sha256(data).hexdigest().upper())
        self.assertEqual(info['sections'][0], {
            'name': '.text', 'virtual_size': 0x180, 'rva': 0x1000,
            'raw_size': 0x200, 'raw_offset': 0x200, 'size': 0x180,
            'executable': True, 'readable': True, 'writable': False,
        })
        self.assertEqual(image.functions(), [(0x1000, 0x1080), (0x1080, 0x1090)])
        self.assertEqual(self.path.read_bytes(), data)

    def test_file_backed_only(self):
        image = self.load(sample())
        self.assertEqual(image.read(0x1178, 8), b'boundary')
        for pair in [(-1, 1), (0, 1), (0x1178, 9), (0x1180, 1), (0x2200, 1),
                     (0x2000, -1), (0x2000, 0), (0x10FF, 0x1000)]:
            with self.subTest(pair=pair):
                self.assertIsNone(image.section(*pair))
                with self.assertRaises(ValueError):
                    image.read(*pair)

    def test_no_exception_table(self):
        data = sample()
        struct.pack_into('<I', data, OPT + 108, 3)
        self.assertEqual(self.load(data).functions(), [])
        struct.pack_into('<I', data, OPT + 108, 16)
        struct.pack_into('<II', data, EXCEPTIONS, 0, 0)
        self.assertEqual(self.load(data).functions(), [])

    def test_truncations(self):
        data = sample()
        for size in (0, 63, PE + 5, OPT + 111, TABLE + 78, 0x500, len(data) - 1):
            with self.subTest(size=size), self.assertRaises(ValueError):
                self.load(data[:size])

    def test_malformed_image(self):
        for offset, fmt, value in [
            (0, 'H', 0), (60, 'I', 0xFFFFFFFF), (PE, 'I', 0), (PE + 4, 'H', 0x14C),
            (PE + 6, 'H', 97), (PE + 20, 'H', 64), (OPT, 'H', 0x10B),
            (OPT + 56, 'I', 0x2100), (OPT + 60, 'I', TABLE), (OPT + 108, 'I', 17),
            (TABLE + 20, 'I', 0x10), (TABLE + 40 + 20, 'I', 0x300),
            (TABLE + 40 + 12, 'I', 0x1170),
        ]:
            data = sample()
            struct.pack_into('<' + fmt, data, offset, value)
            with self.subTest(offset=offset, value=value), self.assertRaises(ValueError):
                self.load(data)

    def test_invalid_exception_table(self):
        for offset, value in [(EXCEPTIONS, 0x21FF), (EXCEPTIONS + 4, 13),
                              (0x420, 0x1070), (0x424, 0x1020), (0x424, 0x1200)]:
            data = sample()
            struct.pack_into('<I', data, offset, value)
            with self.subTest(offset=offset, value=value), self.assertRaises(ValueError):
                self.load(data).functions()


if __name__ == '__main__':
    unittest.main()
