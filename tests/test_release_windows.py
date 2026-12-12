"""Exercise the actual BAT → Windows PowerShell → Python prompt in a private console."""
import ctypes
import io
from ctypes import wintypes as wt
from pathlib import Path
import os
import shutil
import subprocess
import sys
import tempfile
import time
import traceback
import unittest

HERE = Path(__file__).resolve()
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE.parent))
from release_fixture import HEAD, make_archive, prepare

VERSION = '2.5.4.1'
TAG = 'v' + VERSION


def fixture_entry():
    """Only the temporary copy of scripts/release.py calls this entry point."""
    import release_impl as r
    import release_console

    class WouldTag(Exception):
        pass

    def intercept(*args, **kwargs):
        if args == ('git', 'tag', TAG, HEAD):
            raise WouldTag
        raise AssertionError(args)

    def signal_prompt(*args, **kwargs):
        print(*args, **kwargs)
        Path('prompt').touch()

    def confirm(prompt):
        Path('ready').touch()
        until = time.monotonic() + 15
        while not Path('queued').exists():
            if time.monotonic() > until:
                raise AssertionError('No console test driver')
            time.sleep(0.05)
        return release_console.read_confirmation(prompt)

    r.run = r.read = intercept
    r.VERSION_FILES = ('version.json',)
    r.check_publish = lambda tag: HEAD
    r.clean_commit = lambda: HEAD
    r.record_store = lambda: r.ROOT / 'private'
    r.read_confirmation = confirm
    release_console.print = signal_prompt
    if '--build-dir' in ' '.join(sys.argv):
        # A prefilled inherited text stream must not authorize a reuse.
        sys.stdin = io.StringIO(TAG + '\n')
        folder = r.ROOT / 'dist' / 'release-test build'
        digest = make_archive(r, folder / r.package_name(TAG))
        r.save_record(r.ROOT, r.record_store(), folder, TAG, HEAD, digest)
        r.build = r.preflight = intercept
    else:
        r.preflight = lambda: None
        r.build = lambda vc, output: make_archive(r, output)
    try:
        r.main()
    except WouldTag:
        Path('result').write_text('confirmed', encoding='ascii')
        return
    except ValueError as exc:
        if '已取消发布' not in str(exc):
            raise
        Path('result').write_text('cancelled', encoding='ascii')
        sys.exit(1)
    raise AssertionError('Expected a manual decision')


# INPUT_RECORD with the KEY_EVENT_RECORD union member.
class Key(ctypes.Structure):
    _fields_ = [('kind', wt.WORD), ('down', wt.BOOL), ('repeat', wt.WORD), ('vk', wt.WORD),
                ('scan', wt.WORD), ('char', wt.WCHAR), ('state', wt.DWORD)]


def handle(number):
    get = ctypes.windll.kernel32.GetStdHandle
    get.restype = wt.HANDLE
    return wt.HANDLE(get(number))


def send_keys(text):
    keys = []
    for char in text:
        vk = {'.': 0xBE, '-': 0xBD, '/': 0xBF}.get(char, ord(char.upper()))
        keys.extend(Key(1, down, 1, vk, 0, char, 0) for down in (True, False))
    events = (Key * len(keys))(*keys)
    written = wt.DWORD()
    if not ctypes.windll.kernel32.WriteConsoleInputW(handle(-10), events, len(keys), ctypes.byref(written)):
        raise ctypes.WinError()
    if written.value != len(keys):
        raise AssertionError('Incomplete key sequence')


def screen():
    buf = ctypes.create_unicode_buffer(16384)
    length = wt.DWORD()
    # COORD{0,0} is passed by value.
    if not ctypes.windll.kernel32.ReadConsoleOutputCharacterW(handle(-11), buf, len(buf), 0, ctypes.byref(length)):
        raise ctypes.WinError()
    return buf[:length.value].rstrip(' \x00')


def drive(mode):
    # Never type in the caller's console, even if process creation flags change.
    pids = (wt.DWORD * 2)()
    if ctypes.windll.kernel32.GetConsoleProcessList(pids, 2) != 1 or pids[0] != os.getpid():
        raise AssertionError('Expected a private Windows console')
    os.environ['PATH'] = str(Path(sys.executable).parent) + os.pathsep + os.environ['PATH']
    proc = subprocess.Popen(['cmd.exe', '/d', '/c', 'release.bat'])

    def wait_for(condition, name):
        until = time.monotonic() + 20
        while not condition():
            if proc.poll() is not None or time.monotonic() > until:
                raise AssertionError(f'Waiting for {name}: {screen()!r}')
            time.sleep(0.05)

    def still_waiting():
        time.sleep(0.5)
        if Path('result').exists() or proc.poll() is not None:
            raise AssertionError(f'Prompt did not wait: {screen()!r}')

    try:
        wait_for(lambda: '(0-4)' in screen(), 'menu')
        send_keys(mode + '\r')
        if mode == '3':
            wait_for(lambda: 'version.json' in screen(), 'version')
            send_keys('\r')
        else:
            wait_for(lambda: 'dist\\release-' in screen(), 'directory')
            send_keys('dist/release-test build\r')
        wait_for(Path('ready').exists, 'summary')
        # Queue both an empty line and the right answer before the real prompt.
        send_keys('\r' + TAG + '\r')
        Path('queued').touch()
        wait_for(Path('prompt').exists, 'confirmation')
        still_waiting()
        send_keys(TAG if mode == '3' else TAG[:-1])
        still_waiting()
        send_keys('\r')
        wait_for(Path('result').exists, 'decision')
        expected = 'confirmed' if mode == '3' else 'cancelled'
        # PAUSE may discard input that arrived during PowerShell shutdown.
        for _ in range(20):
            if proc.poll() is not None:
                break
            time.sleep(0.25)
            send_keys(' ')
        code = proc.wait(timeout=5)
        if code != (0 if mode == '3' else 1) or Path('result').read_text() != expected:
            raise AssertionError(f'Unexpected decision or BAT exit code {code}: {screen()!r}')
    finally:
        if proc.poll() is None:
            proc.kill()
            proc.wait()


@unittest.skipUnless(os.name == 'nt', 'Needs a real Windows console')
class WindowsReleaseTests(unittest.TestCase):
    def test_menu_waits_for_fresh_input(self):
        for mode in ('3', '4'):
            with self.subTest(mode=mode), tempfile.TemporaryDirectory() as tmp:
                root = Path(tmp)
                prepare(root, VERSION)
                if mode == '4':
                    (root / 'dist' / 'release-test build').mkdir(parents=True)
                for name in ('release.bat', 'release.ps1'):
                    shutil.copy(ROOT / name, root)
                scripts = root / 'scripts'
                for name in ('release_version.py', 'release_console.py', 'release_record.py'):
                    shutil.copy(ROOT / 'scripts' / name, scripts)
                shutil.copy(ROOT / 'scripts/release.py', scripts / 'release_impl.py')
                shutil.copy(HERE, scripts)
                shutil.copy(HERE.with_name('release_fixture.py'), scripts)
                (scripts / 'release.py').write_text(
                    'from test_release_windows import fixture_entry\nfixture_entry()\n', encoding='ascii')
                startup = subprocess.STARTUPINFO()
                startup.dwFlags |= subprocess.STARTF_USESHOWWINDOW
                startup.wShowWindow = subprocess.SW_HIDE
                child = subprocess.run([sys.executable, '-B', '-X', 'utf8', HERE, '--driver', mode],
                                       cwd=root, startupinfo=startup, timeout=90,
                                       creationflags=subprocess.CREATE_NEW_CONSOLE)
                error = root / 'error.txt'
                self.assertEqual(child.returncode, 0, error.read_text('utf-8') if error.exists() else mode)


if __name__ == '__main__':
    if sys.argv[1:2] == ['--driver']:
        try:
            drive(sys.argv[2])
        except Exception:
            Path('error.txt').write_text(traceback.format_exc(), encoding='utf-8')
            sys.exit(1)
    else:
        unittest.main()
