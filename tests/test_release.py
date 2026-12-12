"""Release safety checks. All remote writes and native builds are mocked."""
import contextlib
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


class ReleaseTests(unittest.TestCase):
    def setUp(self):
        self.old = json.loads((r.ROOT / 'version.json').read_text('utf-8'))['version']
        self.tag = 'v' + self.old
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.notes = Path(folder.name) / 'notes.md'
        self.notes.write_text('测试', encoding='utf-8')
        self.assets = [Path(folder.name) / name for name in ('mod.zip', 'mod.zip.sha256')]
        for path in self.assets:
            path.write_bytes(b'test')
        stack = contextlib.ExitStack()
        self.addCleanup(stack.close)
        stack.enter_context(contextlib.redirect_stdout(io.StringIO()))
        self.run_command = stack.enter_context(patch.object(r, 'run'))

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
        result = dict(prerelease=True, draft=False, html_url='example',
                      assets=[dict(name=p.name, digest='sha256:' + r.sha(p)) for p in self.assets])
        with patch('builtins.input', return_value=self.tag), patch.object(r, 'check_publish', return_value='abc'), \
                patch.object(r, 'read', return_value=json.dumps(result)):
            r.publish(self.tag, 'abc', self.notes, self.assets)
        calls = [call.args for call in self.run_command.call_args_list]
        self.assertEqual(calls[0], ('git', 'tag', self.tag, 'abc'))
        self.assertEqual(calls[1][:4], ('git', 'push', '--no-follow-tags', 'origin'))
        self.assertEqual(calls[2][:6], ('gh', 'release', 'create', self.tag, *self.assets))
        self.assertIn('--verify-tag', calls[2])
        self.assertEqual(len(calls), 3)


if __name__ == '__main__':
    unittest.main()
