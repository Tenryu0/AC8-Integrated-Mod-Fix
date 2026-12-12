"""Release safety checks. All remote writes and native builds are mocked."""
import contextlib
import importlib.util
import re
import io
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from scripts import release as r

spec = importlib.util.spec_from_file_location('build_package', r.ROOT / 'scripts/build-package.py')
packaging = importlib.util.module_from_spec(spec)
spec.loader.exec_module(packaging)


class ReleaseTests(unittest.TestCase):
    def setUp(self):
        self.old = json.loads((r.ROOT / 'version.json').read_text('utf-8'))['version']
        self.tag = 'v' + self.old
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.notes = Path(folder.name) / 'notes.md'
        self.title = f'AC8 Integrated Mod {self.tag} — Community Maintained Edition'
        self.canonical = self.notes.parent / f'RELEASE-{self.tag}.md'
        self.notes.write_text(f'# {self.title}\n\n测试说明\nEnglish notes', encoding='utf-8')
        self.canonical.write_bytes(self.notes.read_bytes())
        self.assets = [Path(folder.name) / name for name in ('mod.zip', 'mod.zip.sha256')]
        for path in self.assets:
            path.write_bytes(b'test')
        stack = contextlib.ExitStack()
        self.addCleanup(stack.close)
        self.output = stack.enter_context(contextlib.redirect_stdout(io.StringIO()))
        self.run_command = stack.enter_context(patch.object(r, 'run'))
        stack.enter_context(patch.object(r, 'default_notes', return_value=self.canonical))

    def test_preview(self):
        with patch.object(sys, 'argv', ['release', '--version=v3.0.1-rc.1', '--dry-run']), \
                patch.object(Path, 'write_bytes') as write, patch.object(r, 'preflight') as check:
            r.main()
            write.assert_not_called()
            check.assert_not_called()
            self.run_command.assert_not_called()

    def test_version(self):
        new = '3.1.2-rc.3'
        changes = r.version_changes(self.old, new)
        self.assertEqual(len(changes), len(r.VERSION_FILES))
        self.assertEqual(json.loads(changes[r.ROOT / 'version.json'])['version'], new)
        for invalid in ('../../bad', '1.2.3 & whoami', '65535.0.0', '1.2.3-a..b'):
            with self.assertRaises(ValueError):
                r.version_changes(self.old, invalid)

    def test_four_part_versions_and_historical_tags(self):
        for version in ('2.5.4.1', '2.5.4.2', '2.5.5.1', '65534.0.0.65534'):
            self.assertEqual(r.numeric_version(version), version)
            self.assertFalse(r.is_prerelease('v' + version))
        for suffix in ('-26581806-unofficial-r1', '-26581806-unofficial-r2', '-rc.3', ''):
            self.assertEqual(r.numeric_version('2.5.3' + suffix), '2.5.3')
            self.assertTrue(r.is_prerelease('v2.5.3' + suffix))
        for bad in ('1.2', '1.2.3.65535', '1.2.3.4.5', '1.2.3.-4', '2.5.4.1\n', '-1.2.3.4'):
            with self.assertRaises(ValueError):
                r.numeric_version(bad)
        changed = r.version_changes(self.old, '3.9.1.42')
        self.assertEqual(len(changed), len(r.VERSION_FILES))
        for path, data in changed.items():
            self.assertIn(b'3.9.1.42', data)
            self.assertNotIn('RELEASE-v', path.name)
        before = json.loads((r.ROOT / 'version.json').read_bytes())
        after = json.loads(changed[r.ROOT / 'version.json'])
        for key in ('game_build', 'supported_game_builds', 'release_approved'):
            self.assertEqual(before[key], after[key])
        with patch.object(sys, 'argv', ['release', '--version=v3.9.1.42', '--dry-run']):
            r.main()
        self.assertIn('AC8-Integrated-Mod-v3.9.1.42-Portable.zip', self.output.getvalue())
        self.run_command.assert_not_called()

    def test_launcher_assembly_version(self):
        with tempfile.TemporaryDirectory() as tmp:
            metadata = Path(tmp) / 'LauncherVersion.cs'
            subprocess.run([sys.executable, '-B', r.ROOT / 'native/launcher/assembly-info.py', metadata], check=True)
            source = metadata.read_text('utf-8')
        number = self.old.split('-')[0]
        assembly = number if number.count('.') == 3 else number + '.0'
        self.assertIn(f'AssemblyVersion("{assembly}")', source)
        self.assertIn(f'AssemblyFileVersion("{number}")', source)
        self.assertIn(f'AssemblyInformationalVersion("{self.old}")', source)

    def test_notes_missing_blank_or_wrong_tag(self):
        with patch.object(r, 'default_notes', return_value=self.notes.parent / 'docs' / ('RELEASE-' + self.tag + '.md')):
            canonical = r.default_notes(self.tag)
            canonical.parent.mkdir()
            with self.assertRaisesRegex(ValueError, '缺少'):
                r.release_notes(self.tag)
            for invalid in ('', '   ', '# ' + self.title, '# v0.0.0.0\n中文\nEnglish notes',
                            '# ' + self.tag + '0\n中文\nEnglish notes', '# ' + self.title + '\nEnglish only'):
                canonical.write_text(invalid, encoding='utf-8')
                with self.assertRaises(ValueError):
                    r.release_notes(self.tag)
            canonical.write_bytes(self.notes.read_bytes())
            self.assertEqual(r.release_notes(self.tag)[:2], (canonical, self.title))
        self.run_command.assert_not_called()

    def test_default_notes_and_preview(self):
        path = self.canonical
        with patch.object(sys, 'argv', ['release', '--publish', '--dry-run']), \
                patch.object(r, 'check_publish', return_value='abc'), patch.object(r, 'preflight') as check:
            r.main()
            check.assert_not_called()
        self.assertIn(str(path), self.output.getvalue())
        self.assertIn(r.release_notes(self.tag)[2], self.output.getvalue())
        self.run_command.assert_not_called()

    def test_missing_notes_only_block_publishing(self):
        self.canonical.unlink()
        with patch.object(sys, 'argv', ['release', '--dry-run']):
            r.main()
        for args in ([], ['--notes', str(self.notes)]):
            with patch.object(sys, 'argv', ['release', '--publish', *args]), \
                    patch.object(r, 'preflight') as preflight, patch.object(r, 'check_publish') as check, \
                    self.assertRaisesRegex(ValueError, '缺少'):
                r.main()
            check.assert_not_called()
            preflight.assert_not_called()
        self.run_command.assert_not_called()

    def test_summary_before_confirmation_and_tampering(self):
        for path in (self.notes, *self.assets):
            original = path.read_bytes()

            def confirm(prompt):
                printed = self.output.getvalue()
                self.assertIn(self.title, printed)
                self.assertIn(self.notes.read_text('utf-8'), printed)
                for asset in self.assets:
                    self.assertIn(str(asset), printed)
                    self.assertIn(r.sha(asset), printed)
                path.write_bytes(original + b'change')
                return self.tag

            with patch('builtins.input', side_effect=confirm), patch.object(r, 'check_publish', return_value='abc'), \
                    self.assertRaises(ValueError):
                r.publish(self.tag, 'abc', self.notes, self.assets)
            path.write_bytes(original)
        self.run_command.assert_not_called()

    def test_zip_checksums_for_synthetic_four_part_output(self):
        # Exercise the actual ZIP writer only on tiny synthetic files, never player artifacts.
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp) / 'Fixture-v2.5.4.1-Portable'
            folder.mkdir()
            data = {'features.ini': b'missile_mode=none', 'payload/example.lua': b'return true'}
            for name, raw in data.items():
                path = folder / name
                path.parent.mkdir(exist_ok=True)
                path.write_bytes(raw)
            archive = packaging.write_archive(folder, {})
            self.assertEqual(archive.name, folder.name + '.zip')
            with r.zipfile.ZipFile(archive) as package:
                listing = package.read(folder.name + '/FILES.sha256').decode().splitlines()
                self.assertEqual(listing, [f'{r.sha(folder / name)}  {name}' for name in data])
                for name, raw in data.items():
                    self.assertEqual(package.read(folder.name + '/' + name), raw)

    def test_portable_whitelist_and_player_links(self):
        expected = packaging.player_files()
        template = r.ROOT / 'package-template'
        generated = {r.EXE, r.DLL_MEMBER, 'FILES.sha256', 'package-info.json', 'payload-manifest.json'}
        for name in expected - generated:
            source = template / name
            if not source.is_file():
                source = r.ROOT / name
            self.assertTrue(source.is_file(), name)
            if name.endswith('.md') and name != 'CHANGELOG.md':
                for link in re.findall(r'\]\(([^)#]+)', source.read_text('utf-8')):
                    if '://' not in link:
                        target = (r.ROOT / name).parent / link
                        self.assertIn(target.resolve().relative_to(r.ROOT).as_posix(), expected)
        mods = template / 'payload/Game/Binaries/Win64/ue4ss/Mods'
        for lua in mods.rglob('*.lua'):
            self.assertIn(lua.relative_to(template).as_posix(), expected)
        for name in ('Choose-Features.cmd', 'Choose-Features.ps1', 'ExtraMods-GUI.xaml',
                     'ExtraMods-GUI.ps1', 'ExtraMods-Settings.ps1', 'features.ini'):
            self.assertIn(name, expected)
        for name in ('release.bat', 'release.ps1', 'scan.bat', 'tools/compatibility/report.py',
                     'report.json', 'AceCombat8.exe', 'tests/test_release.py', 'app/Host.ps1',
                     'ue4ss-mods/Unwanted/Scripts/main.lua', '../bad'):
            with patch.object(Path, 'read_text', return_value=name), self.assertRaises(ValueError):
                packaging.player_files()

    def test_conflicts(self):
        answers = [r.REMOTE, r.REMOTE, 'main', '', 'abc', 'abc\trefs/heads/main', '', 'true', '']
        for index, value in enumerate(('wrong', 'wrong', 'dev', ' M x', 'other',
                                       answers[5] + '\nabc\trefs/tags/' + self.tag,
                                       self.tag, 'false', self.tag)):
            case = answers.copy()
            case[index] = value
            with self.subTest(index=index), patch.object(r.shutil, 'which', return_value='gh'), \
                    patch.object(r, 'read', side_effect=case), self.assertRaises(ValueError):
                r.check_publish(self.tag)

    def test_old_outputs_cannot_mask_failed_or_incomplete_build(self):
        root = self.notes.parent
        build = root / 'native/build'
        build.mkdir(parents=True)
        for mode in ('failure', 'missing-dll', 'missing-exe', 'empty', 'success'):
            output = root / mode / 'portable'
            output.parent.mkdir()
            dll, exe = build / r.DLL, build / r.EXE
            for path in (dll, exe):
                path.write_bytes(b'old')

            def compiler(*args, **kwargs):
                self.assertTrue(kwargs['check'])
                self.assertFalse(dll.exists() or exe.exists())
                if mode == 'failure':
                    raise subprocess.CalledProcessError(1, 'cl')
                if mode != 'missing-dll':
                    dll.write_bytes(b'fresh')
                if mode != 'missing-exe':
                    exe.write_bytes(b'' if mode == 'empty' else b'fresh')

            with self.subTest(mode=mode), patch.object(r, 'ROOT', root), \
                    patch.object(r.subprocess, 'run', side_effect=compiler):
                if mode != 'success':
                    with self.assertRaises(subprocess.CalledProcessError if mode == 'failure' else ValueError):
                        r.compile_native({}, output)
                else:
                    hashes = r.compile_native({}, output)
                    for data in (b'fresh', b'old'):
                        with r.zipfile.ZipFile(str(output) + '.zip', 'w') as package:
                            package.writestr('portable/' + r.DLL_MEMBER, b'fresh')
                            package.writestr('portable/' + r.EXE, data)
                        if data == b'fresh':
                            r.verify_binaries(output, hashes)
                        else:
                            with self.assertRaises(ValueError):
                                r.verify_binaries(output, hashes)

    def test_build_failure_stops_publish(self):
        with patch.object(sys, 'argv', ['release', '--publish', '--notes', str(self.notes)]), \
                patch.object(r, 'check_publish'), patch.object(r, 'preflight'), \
                patch.object(r.tempfile, 'mkdtemp', return_value=str(self.notes.parent)), \
                patch.object(r, 'build', side_effect=subprocess.CalledProcessError(1, 'cl')), \
                patch.object(r, 'publish') as publish, self.assertRaises(subprocess.CalledProcessError):
            r.main()
        publish.assert_not_called()

    def test_cancel_or_changed_head(self):
        for response in ('', self.tag):
            with patch('builtins.input', return_value=response), \
                    patch.object(r, 'check_publish', return_value='changed'), self.assertRaises(ValueError):
                r.publish(self.tag, 'abc', self.notes, self.assets)
        self.run_command.assert_not_called()

    def test_confirmed_commands(self):
        result = dict(tag_name=self.tag, prerelease=r.is_prerelease(self.tag), name=self.title, draft=False, html_url='example',
                      assets=[dict(name=p.name, size=p.stat().st_size, state='uploaded', digest='sha256:' + r.sha(p)) for p in self.assets])
        with patch('builtins.input', return_value=self.tag), patch.object(r, 'check_publish', return_value='abc'), \
                patch.object(r, 'read', side_effect=[json.dumps(result), f'abc\trefs/tags/{self.tag}']):
            r.publish(self.tag, 'abc', self.notes, self.assets)
        calls = [call.args for call in self.run_command.call_args_list]
        self.assertEqual(calls[0], ('git', 'tag', self.tag, 'abc'))
        self.assertEqual(calls[1][:4], ('git', 'push', '--no-follow-tags', 'origin'))
        self.assertEqual(calls[2][:6], ('gh', 'release', 'create', self.tag, *self.assets))
        self.assertIn('--verify-tag', calls[2])
        self.assertEqual(len(calls), 3)
        self.assertEqual('--prerelease' in calls[2], r.is_prerelease(self.tag))
        self.assertEqual(calls[2][calls[2].index('--title') + 1], self.title)
        self.assertEqual(calls[2][calls[2].index('--notes-file') + 1], self.notes)


if __name__ == '__main__':
    unittest.main()
