"""End-to-end checks with generated data only. No game, network or Windows required."""
import json
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch as mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from compatibility_fixture import make_fixture, patch
from tools.compatibility import analysis
from tools.compatibility.pe import Image
from tools.compatibility.profiles import BASELINE, ISSUE_IDENTITY, ISSUE_RVAS, ROOT, load_profiles


class ReportTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.folder = Path(tmp.name) / '归档 & 中文 空格'
        self.exe = Path(tmp.name) / '游戏 备份 (x64) !.exe'
        self.rvas = make_fixture(self.exe)

    def cli(self, *args, stdin='', code=0):
        result = subprocess.run([sys.executable, '-B', '-X', 'utf8', '-m', 'tools.compatibility', *args],
                                input=stdin, cwd=ROOT, capture_output=True, encoding='utf-8')
        self.assertEqual(result.returncode, code, result.stdout + result.stderr)
        return result

    def read_report(self):
        path, = self.folder.glob('*/report.json')
        raw = path.read_text(encoding='utf-8')
        md = path.with_suffix('.md').read_text(encoding='utf-8')
        self.assertNotIn(self.exe.name, raw + md)
        self.assertIn('待离线实机验证', md)
        return json.loads(raw), md

    def test_native_reference_and_patterns(self):
        patterns, tables, hashes = load_profiles()
        self.assertEqual(hashes[BASELINE], ISSUE_IDENTITY['sha256'])
        self.assertEqual(tables[analysis.BASE_KEY], {k: v for k, v in ISSUE_RVAS.items() if k != 'yaw'})
        self.assertEqual(len(tables), 3)
        self.assertEqual(patterns['yaw'].mask.count(0), 212)
        self.assertEqual(patterns['yaw'].mask.count(255), 2111)
        self.assertEqual({k: len(v.code) for k, v in patterns.items()},
                         dict(yaw=2323, select=21, site=16, update=15, cache=8, actor=7))

    def test_menu_drag_and_repeat_archive(self):
        original = self.exe.read_bytes()
        self.cli('--menu', self.exe, stdin=f'2\n"{self.folder}"\n')
        report, md = self.read_report()
        self.assertIn('主飞控 yaw', md)
        info = report['current']
        self.assertTrue(info['static_checks_passed'])
        self.assertFalse(info['runtime_verified'])
        self.assertIsNone(info['build'])
        self.assertEqual({v['status'] for v in info['field_checks']}, {'待实机验证'})
        self.assertEqual(set(v['group'] for v in info['field_checks']), {'飞控', 'F2', 'F3'})
        self.assertEqual(info['targets']['actor']['status'], '候选')
        self.cli('--menu', '', stdin=f'\n"{self.exe}"\n{self.folder}\n')
        self.assertEqual(len(list(self.folder.glob('*/report.json'))), 2)
        self.assertEqual(self.exe.read_bytes(), original)

    def test_baseline_refuses_filename_even_with_all_patterns(self):
        path = self.exe.rename(self.exe.with_name('AceCombat8_26581806.exe'))
        self.cli('--mode', 'baseline', path, '--out', self.folder, code=2)
        report, md = self.read_report()
        self.assertIn('基准身份不符', md)
        info = report['current']
        self.assertFalse(info['is_baseline'] or info['static_checks_passed'])
        for name, t in info['targets'].items():
            self.assertEqual(t['rva'], self.rvas[name])
            self.assertEqual(t['issue_rva'], ISSUE_RVAS[name])
            self.assertEqual(t['source_rva'], None if name == 'yaw' else ISSUE_RVAS[name])
        self.assertFalse(info['targets']['actor']['issue_probe']['fingerprint_match'])

    def test_synthetic_reference_does_not_override_detection(self):
        # Replace *only* reference data for this test, never an EXE digest or scanner.
        image = Image(self.exe)
        ref = {k: image.metadata()[k] for k in ISSUE_IDENTITY}
        key = (image.timestamp, image.size_of_image)
        table = {k: v for k, v in self.rvas.items() if k != 'yaw'}
        profiles = (load_profiles()[0], {key: table}, {BASELINE: image.sha256})
        with mock.multiple(analysis, BASE_KEY=key, ISSUE_IDENTITY=ref, ISSUE_RVAS=self.rvas):
            scan = analysis.analyze(self.exe, profiles, baseline=True)
            self.assertTrue(scan['static_checks_passed'])
            self.assertTrue(scan['targets']['actor']['issue_probe']['survived_filters'])
            table['cache'] += 16
            mismatch = analysis.analyze(self.exe, profiles, baseline=True)
            self.assertFalse(mismatch['static_checks_passed'])
            self.assertEqual(mismatch['targets']['cache']['status'], '冲突')
            self.assertEqual(mismatch['targets']['cache']['rva'], self.rvas['cache'])

    def test_known_header_unknown_hash_is_not_known_build(self):
        data = bytearray(self.exe.read_bytes())
        struct.pack_into('<I', data, 0x88, ISSUE_IDENTITY['timestamp'])
        struct.pack_into('<I', data, 0x98 + 56, ISSUE_IDENTITY['size_of_image'])
        self.exe.write_bytes(data)
        scan = analysis.make_report(self.exe, 'new')['current']
        self.assertFalse(scan['static_checks_passed'])
        self.assertIsNone(scan['build'])

    def test_diff_scans_both_and_does_not_extrapolate(self):
        other = self.exe.with_name('新版.exe')
        rvas = make_fixture(other, shift=0x300)
        patch(other, rvas['cache'], b'\x90')
        self.cli(other, '--mode', 'diff', '--old', self.exe, '--out', self.folder, code=2)
        report, md = self.read_report()
        self.assertIn('独立扫描', md)
        self.assertEqual(report['diff']['yaw']['delta'], 0x300)
        self.assertIsNone(report['diff']['cache']['delta'])
        self.assertIsNone(report['current']['targets']['cache']['rva'])
        self.assertEqual(report['previous']['targets']['cache']['rva'], self.rvas['cache'])

    def test_bad_input_creates_no_success_report(self):
        self.cli(self.exe, '--mode', 'diff', '--out', self.folder, code=1)
        self.cli(self.exe, '--old', self.exe, '--out', self.folder, code=1)
        self.exe.write_bytes(b'broken')
        self.cli(self.exe, '--out', self.folder, code=1)
        self.assertFalse(self.folder.exists())


if __name__ == '__main__':
    unittest.main()
