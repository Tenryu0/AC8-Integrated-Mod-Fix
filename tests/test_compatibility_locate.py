"""Exercise candidate discovery and cross-checks on synthetic PE files only."""
from pathlib import Path
import struct
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from compatibility_fixture import make_fixture, patch
from tools.compatibility.locate import CANDIDATE, CONFIRMED, CONFLICT, FAILED, locate
from tools.compatibility.pe import Image
from tools.compatibility.profiles import load_profiles


class LocationTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.patterns = load_profiles()[0]

    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.path = Path(folder.name) / '合成 版本.exe'
        self.rvas = make_fixture(self.path)

    def scan(self):
        return locate(Image(self.path), self.patterns)

    def exception_directory(self, count):
        # IMAGE_DIRECTORY_ENTRY_EXCEPTION in the synthetic PE32+ optional header.
        with self.path.open('r+b') as stream:
            stream.seek(0x98 + 112 + 3 * 8)
            stream.write(struct.pack('<II', 0x6000 if count else 0, count * 12))

    def test_shifted_targets_and_preferred_image_bases(self):
        for shift, base in [(0, 0x140000000), (0x200, 0x180000000), (0x800, 0x400000)]:
            with self.subTest(shift=shift, base=base):
                expected = make_fixture(self.path, shift=shift, image_base=base)
                original = self.path.read_bytes()
                result = self.scan()
                self.assertEqual(self.path.read_bytes(), original)
                self.assertEqual({k: v['rva'] for k, v in result.items()}, expected)
                for key, item in result.items():
                    self.assertEqual(item['status'], CANDIDATE if key == 'actor' else CONFIRMED)
                    self.assertEqual(item['match_count'], 1)
                self.assertEqual(result['site']['calls'][0]['target'], expected['select'])
                self.assertEqual(result['site']['calls'][0]['return_rva'], expected['site'] + 20)
                self.assertEqual(result['vtable']['links'][0]['slot'], expected['vtable'] + 241 * 8)
                actor = result['actor']['evidence'][0]
                self.assertEqual(actor['fingerprint'], expected['actor'] + 0x19)
                self.assertEqual(actor['root_220_read'], expected['actor'] + 0x20)

    def test_short_executable_section_does_not_search_file_tail(self):
        image = Image(self.path)
        # A zero-filled section with no file bytes can have PointerToRawData=0.
        from dataclasses import replace
        image.sections = [replace(image.sections[0], raw_size=0, raw_offset=0)]
        self.assertEqual(list(self.patterns['yaw'].matches(image)), [])

    def test_yaw_mask_duplicate_and_fixed_byte(self):
        # The fixture changes all wildcards. A second copy using the native
        # placeholder bytes must still be counted, even at the section end.
        code = self.patterns['yaw'].code
        other = 0x4000 - len(code)
        patch(self.path, other, code)
        result = self.scan()['yaw']
        self.assertEqual(result['hits'], [self.rvas['yaw'], other])
        self.assertEqual(result['status'], CONFLICT)
        self.assertIsNone(result['rva'])
        for start in result['hits']:
            patch(self.path, start, bytes([code[0] ^ 1]))
        self.assertEqual(self.scan()['yaw']['status'], FAILED)

    def test_non_executable_decoy_and_duplicate_cache(self):
        code = self.patterns['cache'].code
        patch(self.path, 0x5000, code)
        self.assertEqual(self.scan()['cache']['hits'], [self.rvas['cache']])
        patch(self.path, 0x3000, code)
        item = self.scan()['cache']
        self.assertEqual(item['status'], CONFLICT)
        self.assertIsNone(item['rva'])

    def test_unlinked_f2_and_truncated_displacement(self):
        site = self.rvas['site']
        patch(self.path, site + 16, struct.pack('<i', self.rvas['select'] + 1 - (site + 20)))
        for truncated in (False, True):
            with self.subTest(truncated=truncated):
                if truncated:
                    patch(self.path, site, b'\0')
                    # Adjacent raw .rdata bytes cannot complete a .text call.
                    patch(self.path, 0x3FF0, self.patterns['site'].code)
                result = self.scan()
                self.assertEqual(result['site']['link_count'], 0)
                self.assertEqual(result['site']['calls'][0]['target'],
                                 None if truncated else self.rvas['select'] + 1)
                for key in ('site', 'select'):
                    self.assertEqual(result[key]['status'], CONFLICT)
                    self.assertIsNone(result[key]['rva'])

    def test_ambiguous_f2_callers_do_not_confirm_single_entry(self):
        other = 0x3000
        patch(self.path, other, self.patterns['site'].code +
              struct.pack('<i', self.rvas['select'] - (other + 20)))
        result = self.scan()
        self.assertEqual(result['site']['link_count'], 2)
        self.assertEqual(result['site']['status'], CONFLICT)
        self.assertEqual(result['select']['status'], CANDIDATE)

    def test_f3_checks_neighbours_and_uses_va_not_rva(self):
        for slot in (0, 240, 241, 242):
            with self.subTest(slot=slot):
                rvas = make_fixture(self.path)
                invalid = rvas['update'] if slot == 241 else 0x140000000 + rvas['vtable']
                patch(self.path, rvas['vtable'] + slot * 8, struct.pack('<Q', invalid))
                result = self.scan()
                self.assertEqual(result['vtable']['status'], FAILED if slot == 241 else CONFLICT)
                self.assertIsNone(result['vtable']['rva'])
                self.assertEqual(result['update']['status'], CANDIDATE)

    def test_update_decoy_and_missing_table_reference(self):
        patch(self.path, 0x3000, self.patterns['update'].code)
        update = self.scan()['update']
        self.assertEqual(update['match_count'], 2)
        self.assertEqual(update['rva'], self.rvas['update'])
        self.assertEqual(update['status'], CONFIRMED)
        patch(self.path, 0x2500, b'\0' * 7)  # erase the LEA referencing the table
        result = self.scan()
        for key in ('vtable', 'update'):
            self.assertEqual(result[key]['status'], CANDIDATE)

    def test_lea_inside_immediate_does_not_confirm_table(self):
        patch(self.path, 0x24FE, bytes.fromhex('48b8'))
        patch(self.path, 0x6000 + 4 * 12, struct.pack('<III', 0x24FE, 0x2510, 0x5F00))
        self.exception_directory(5)
        self.assertEqual(self.scan()['vtable']['status'], CANDIDATE)

    def test_two_referenced_tables_are_ambiguous(self):
        patch(self.path, 0x5000, Image(self.path).read(self.rvas['vtable'], 243 * 8))
        patch(self.path, 0x3000, bytes.fromhex('488d05') + struct.pack('<i', 0x5000 - 0x3007))
        result = self.scan()
        self.assertEqual(result['vtable']['supported_count'], 2)
        self.assertEqual(result['vtable']['status'], CONFLICT)
        self.assertEqual(result['update']['status'], CANDIDATE)

    def test_actor_requires_instruction_boundary_and_offset(self):
        actor = self.rvas['actor']
        for change in ('misaligned', 'wrong_start', 'short_range'):
            with self.subTest(change=change):
                make_fixture(self.path)
                if change == 'misaligned':
                    # MOV rax, imm64 consumes the fingerprint as data.
                    patch(self.path, actor + 0x17, bytes.fromhex('48b8'))
                elif change == 'wrong_start':
                    patch(self.path, 0x6000 + 3 * 12, struct.pack('<I', actor - 1))
                else:
                    patch(self.path, 0x6000 + 3 * 12 + 4, struct.pack('<I', actor + 0x1F))
                result = self.scan()['actor']
                self.assertEqual(result['match_count'], 1)
                self.assertEqual(result['status'], CONFLICT)
                self.assertIsNone(result['rva'])

    def test_actor_extra_hit_requires_independent_function_boundary(self):
        actor = self.rvas['actor']
        patch(self.path, 0x3000, Image(self.path).read(actor, 40))
        item = self.scan()['actor']
        self.assertEqual(item['match_count'], 2)
        self.assertEqual(item['rva'], actor)
        self.assertEqual(item['status'], CANDIDATE)
        patch(self.path, 0x6000 + 4 * 12, struct.pack('<III', 0x3000, 0x3028, 0x5F00))
        self.exception_directory(5)
        item = self.scan()['actor']
        self.assertEqual(item['status'], CONFLICT)
        self.assertEqual(item['candidates'], [actor, 0x3000])
        self.assertIsNone(item['rva'])

    def test_address_calculation_is_not_a_root_position_read(self):
        patch(self.path, self.rvas['actor'] + 0x20, bytes.fromhex('488d9020020000'))
        self.assertIsNone(self.scan()['actor']['evidence'][0]['root_220_read'])

    def test_actor_without_pdata_or_root_evidence_is_only_a_candidate(self):
        self.exception_directory(0)
        patch(self.path, self.rvas['actor'] + 0x20, b'\xc3')
        item = self.scan()['actor']
        self.assertEqual(item['exception_entries'], 0)
        self.assertEqual(item['status'], CANDIDATE)
        self.assertIsNone(item['evidence'][0]['root_220_read'])


if __name__ == '__main__':
    unittest.main()
