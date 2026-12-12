"""Synthetic variants of actor's short fingerprint, never a game image."""
from pathlib import Path
import struct
import sys
import tempfile
import unittest
from unittest.mock import patch as override

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from compatibility_fixture import make_fixture, patch
from tools.compatibility import actor_context, analysis, report
from tools.compatibility.pe import Image

LOAD16 = '0f108020020000'  # [rax + 0x220]
LOAD8 = '488b9030020000'   # [rax + 0x230]


def call(site, dest):
    return b'\xe8' + struct.pack('<i', dest - site - 5)


class ActorDiagnosticsTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.path = Path(directory.name) / '上下文 测试.exe'
        self.rvas = make_fixture(self.path, shift=0x80)
        self.start = self.rvas['actor']
        self.prefix = Image(self.path).read(self.start, 32)

    def body(self, tail, index=0):
        # One independent exception-directory record per candidate.
        start = self.start + index * 0x200
        data = self.prefix + tail
        patch(self.path, start, data)
        patch(self.path, 0x6000 + (3 + index) * 12,
              struct.pack('<III', start, start + len(data), 0x5F00))
        with self.path.open('r+b') as file:
            file.seek(0x98 + 112 + 3 * 8 + 4)
            file.write(struct.pack('<I', (4 + index) * 12))
        return start

    def row(self, hex_tail):
        self.body(bytes.fromhex(hex_tail))
        return analysis.make_report(self.path, 'new')['current']['targets']['actor']['diagnostics']['rows'][0]

    def test_trace_past_null_test_copy_and_lea(self):
        # test rax,rax / jne +1 / ret / mov rbx,rax / lea rdi,[rbx+0x220]
        # movups xmm0,[rdi] / mov rdx,[rdi+16] / ret
        row = self.row('4885c0 7501 c3 488bd8 488dbb20020000 0f1007 488b5710 c3')
        self.assertEqual(row['null_branches'], [self.start + 35])
        self.assertTrue(row['linear_entry_rcx'])
        self.assertEqual(row['position_bytes_on_one_path'], 24)
        self.assertEqual([a['offset'] for a in row['loads']], [0x220, 0x230])

    def test_do_not_count_null_branch_or_unrelated_paths_together(self):
        for prefix, expected in [('4885c0 7508', 8), ('4885c0 7408', 16), ('4885d2 7408', 16)]:
            with self.subTest(prefix=prefix):
                row = self.row(prefix + LOAD16 + 'c3' + LOAD8 + 'c3')
                self.assertEqual(row['position_bytes_on_one_path'], expected)

    def test_writes_unrelated_loads_and_clobbers_do_not_count(self):
        for tail in ['488d9020020000', '0f118020020000', 'b000' + LOAD16, '31c0' + LOAD16,
                     'ffd2' + LOAD16, 'c3' + LOAD16, '0f108320020000', '488b00' + LOAD16]:
            with self.subTest(tail=tail):
                self.assertEqual(self.row(tail + 'c3')['position_bytes_on_one_path'], 0)
        row = self.row('488bd8 ffd2 0f108320020000 c3')
        self.assertEqual(row['position_bytes_on_one_path'], 16)
        self.assertEqual(row['unresolved_call_sites'], [self.start + 35])

    def test_provenance_and_context_digest(self):
        first = self.row(LOAD16 + 'c3')
        self.prefix = bytes.fromhex('488bca9090') + self.prefix[5:]  # rcx = rdx
        second = self.row(LOAD16 + 'c3')
        self.assertFalse(second['linear_entry_rcx'])
        self.assertNotEqual(first['shape_sha256'], second['shape_sha256'])

    def test_calls_shared_caller_and_context_normalization(self):
        u, c = self.rvas['update'], self.rvas['cache']
        patch(self.path, u+15, call(u+15, self.start) + call(u+20, c) + b'\xc3')
        patch(self.path, 0x6000 + 2 * 12 + 4, struct.pack('<I', u+26))
        for i, target in enumerate((c, u)):
            self.body(bytes.fromhex('488bc8') + call(self.start + 0x200*i + 35, target) + b'\xc3', i)
        data = analysis.make_report(self.path, 'new')['current']['targets']['actor']
        a, b = data['diagnostics']['rows']
        self.assertEqual(data['status'], '冲突')
        self.assertEqual(a['shape_sha256'], b['shape_sha256'])
        self.assertEqual(a['calls'][0]['pointer_registers'], {'rcx': 0})
        self.assertEqual(a['camera_links'], ['update → actor', 'actor → cache'])
        self.assertEqual(a['shared_callers'], {'cache': [u]})
        self.assertEqual(b['camera_links'], ['actor → update'])

    def test_ten_survivors_never_promote_single_context_match(self):
        for i in range(10):
            self.body(bytes.fromhex('4885c0 740e ' + LOAD16 + LOAD8 + 'c3' if i == 7 else 'c3'), i)
        original = self.path.read_bytes()
        data = analysis.make_report(self.path, 'new')
        actor = data['current']['targets']['actor']
        diag = actor['diagnostics']
        self.assertEqual(self.path.read_bytes(), original)
        self.assertEqual(len(diag['rows']), 10)
        self.assertEqual(diag['position_span'], [self.start + 0xE00])
        self.assertEqual(actor['candidate_count'], 10)
        self.assertEqual(actor['status'], '冲突')
        self.assertIsNone(actor['rva'])
        self.assertFalse(data['current']['static_checks_passed'])
        md = report.markdown(data)
        self.assertIn('24/24', md)
        for key, value in self.rvas.items():
            if key != 'actor':
                target = data['current']['targets'][key]
                self.assertEqual((target['rva'], target['status']), (value, '已确认'))
        for candidate in actor['candidates']:
            self.assertIn(f'|0x{candidate:X}|', md)

    def test_missing_bounds_and_bounded_analysis(self):
        with override.object(actor_context, 'STATES', 2):
            row = self.row('4883c008 ebfa')
            self.assertIn('state_limit', row['stop_reasons'])
        with self.path.open('r+b') as file:
            file.seek(0x98 + 112 + 3 * 8)
            file.write(bytes(8))
        data = analysis.make_report(self.path, 'new')
        self.assertFalse(data['current']['static_checks_passed'])
        self.assertIn('无可靠的函数边界', report.markdown(data))


if __name__ == '__main__':
    unittest.main()
