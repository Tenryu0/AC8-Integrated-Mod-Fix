"""Create a verified portable release without reading a game installation or player data."""

import argparse
import hashlib
import json
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path, PureWindowsPath


REPO = Path(__file__).resolve().parents[1]
MODULE_PATH = Path('Game/Binaries/Win64/ue4ss/Mods/AC8MouseAim/Scripts/ac8_mouse_aim_010.dll')
UPSTREAM_MOUSE_DLL_SHA256 = '5af00958dc3ba4c5c1d670c6be36c2a7fa0bc7f6787a646fe91a31f31ecc361a'


def sha(path):
    with path.open('rb') as handle:
        return hashlib.file_digest(handle, 'sha256').hexdigest()


def portable_ignores(directory, names):
    relative = Path(directory).relative_to(REPO / 'package-template').as_posix()
    if relative == '.':
        return {'ue4ss-mods'}
    if relative == 'app':
        return set(names) - {'AC8.ico'}
    return set()


def player_files():
    names = (REPO / 'scripts/portable-files.txt').read_text(encoding='utf-8').splitlines()
    if len({name.casefold() for name in names}) != len(names):
        raise ValueError('玩家包白名单含重复路径')
    for name in names:
        path = PureWindowsPath(name)
        if (not name or path.drive or path.root or '..' in path.parts or path.as_posix() != name
                or name.lower().startswith(('tools/compatibility/', 'source/', 'native/', 'tests/', 'scripts/', 'app/host'))
                or path.name.lower() in ('report.json', 'report.md', 'scan.bat', 'release.bat', 'release.ps1')
                or (path.suffix.lower() == '.exe' and name != 'AC8 Integrated.exe')
                or name.startswith('ue4ss-mods/')):
            raise ValueError(f'禁止加入玩家包的路径 {name}')
    return set(names)


def verify_native_dll(path):
    if not path.is_file():
        raise ValueError('Build native/build.cmd first, or supply --native-dll')
    image = path.read_bytes()
    if len(image) < 64 or image[:2] != b'MZ':
        raise ValueError('Native module is missing its DOS header')
    pe_offset = struct.unpack_from('<I', image, 60)[0]
    if pe_offset > len(image) - 26 or image[pe_offset:pe_offset + 4] != b'PE\0\0':
        raise ValueError('Native module is missing its PE header')
    machine = struct.unpack_from('<H', image, pe_offset + 4)[0]
    flags, optional_magic = struct.unpack_from('<HH', image, pe_offset + 22)
    if machine != 0x8664 or optional_magic != 0x20B or not flags & 0x2000:
        raise ValueError('Native module must be a Windows x64 PE32+ DLL')
    if hashlib.sha256(image).hexdigest() == UPSTREAM_MOUSE_DLL_SHA256:
        raise ValueError('The supplied DLL is the incompatible upstream release binary')


def write_json(path, value, newline=None):
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + '\n', encoding='utf-8', newline=newline)


def write_archive(output, pinned_files):
    files = sorted(path for path in output.rglob('*') if path.is_file())
    file_digests = {}
    for path in files:
        if path.suffix.lower() in ('.sav', '.csv', '.log', '.vdf', '.dmp', '.pdb', '.obj',
                                  '.uasset', '.uexp', '.usmap', '.utoc', '.ucas', '.pak'):
            raise ValueError(f'Unexpected artifact: {path.name}')
        raw = path.read_bytes()
        digest = hashlib.sha256(raw).hexdigest()
        # Pinned vendor binaries may contain their publisher's compiler paths.
        if pinned_files.get(path) != digest and re.search(rb'(?i)[a-z]:[/\\]+users[/\\]+[^/\\\r\n]+', raw):
            raise ValueError(f'Private user-directory path: {path.name}')
        file_digests[path.relative_to(output).as_posix()] = digest

    listing = output / 'FILES.sha256'
    listing.write_text(''.join(f'{digest}  {name}\n' for name, digest in file_digests.items()),
                       encoding='utf-8', newline='\n')
    archive = Path(f'{output}.zip')
    with zipfile.ZipFile(archive, 'w', zipfile.ZIP_DEFLATED, 6) as zipped:
        for name in (*file_digests, listing.name):
            zipped.write(output / name, f'{output.name}/{name}')
    with zipfile.ZipFile(archive) as zipped:
        invalid = zipped.testzip()
        if invalid is not None:
            raise ValueError(f'Corrupt ZIP entry: {invalid}')
        for name, digest in file_digests.items():
            if hashlib.sha256(zipped.read(f'{output.name}/{name}')).hexdigest() != digest:
                raise ValueError(f'ZIP content differs from FILES.sha256: {name}')
        if zipped.read(f'{output.name}/{listing.name}') != listing.read_bytes():
            raise ValueError('ZIP contains an altered FILES.sha256')
    return archive


def build(runtime_root, native_dll, output, launcher_exe=REPO / 'native/build/AC8 Integrated.exe',
          powershell='powershell.exe', vc_redist=None, external_runtime=False, player_only=False):
    subprocess.run([sys.executable, str(REPO / 'scripts/generate-hud-theme.py'), '--check'], check=True)
    version = json.loads((REPO / 'version.json').read_text(encoding='utf-8'))
    runtime = json.loads((REPO / 'runtime-dependencies.json').read_text(encoding='utf-8'))
    redistributable = runtime['visual_cpp_redistributable']
    if external_runtime and vc_redist is not None:
        raise ValueError('The external-runtime package uses the system Microsoft runtime')
    for entry in runtime['files']:
        source = runtime_root / entry['path']
        if not source.is_file() or source.stat().st_size != entry['bytes'] or sha(source) != entry['sha256']:
            raise ValueError(f"Pinned runtime mismatch: {entry['path']}")
    if vc_redist is not None and (not vc_redist.is_file() or vc_redist.stat().st_size != redistributable['bytes']
                                  or sha(vc_redist) != redistributable['sha256']):
        raise ValueError('Pinned Microsoft Visual C++ x64 Redistributable mismatch')
    verify_native_dll(native_dll)
    if not launcher_exe.is_file():
        raise ValueError('Build native/launcher/build.cmd first, or supply --launcher-exe')
    archive = Path(f'{output}.zip')
    archive_checksum = Path(f'{archive}.sha256')
    if any(path.exists() for path in (output, archive, archive_checksum)):
        raise ValueError('Output already exists; use a fresh directory')
    output.parent.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory(prefix='.pack-', dir=output.parent) as build_dir:
        staged = Path(build_dir) / output.name
        shutil.copytree(REPO / 'package-template', staged, ignore=portable_ignores)
        for script in staged.rglob('*.ps1'):
            if script.read_bytes().startswith(b'\xef\xbb\xbf\xef\xbb\xbf'):
                raise ValueError(f'Duplicate UTF-8 BOM: {script.name}')
        gate = staged / 'validation-status.json'
        validation = json.loads(gate.read_text(encoding='utf-8'))
        if (validation.get('deploymentAllowed') is not True or validation.get('nativeControllerVersion') != version['version']
                or validation.get('gameBuild') != version['game_build']):
            raise ValueError('Missing, disabled or mismatched distribution gate')

        payload = staged / 'payload'
        pinned_files = {}
        runtime_targets = []
        for entry in runtime['files']:
            target = payload / entry['path']
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(runtime_root / entry['path'], target)
            pinned_files[target] = entry['sha256']
            runtime_targets.append(target)
        if vc_redist is not None:
            target = staged / redistributable['path']
            target.parent.mkdir()
            shutil.copy2(vc_redist, target)
            pinned_files[target] = redistributable['sha256']
        if external_runtime:
            shutil.copy2(REPO / 'runtime-dependencies.json', staged / 'runtime-dependencies.json')
        dll = payload / MODULE_PATH
        shutil.copy2(native_dll, dll)
        shutil.copy2(launcher_exe, staged / 'AC8 Integrated.exe')
        if player_only:
            # Do not even stage development tools, reports or unlisted files from the documentation tree.
            expected = player_files()
            for name in sorted(expected):
                if name.startswith(('tools/', 'models/', 'licenses/', 'docs/')):
                    target = staged / name
                    target.parent.mkdir(exist_ok=True, parents=True)
                    shutil.copy2(REPO / name, target)
        else:
            for name in ('tools', 'models', 'licenses', 'docs'):
                shutil.copytree(REPO / name, staged / name, ignore=shutil.ignore_patterns('__pycache__', '*.pyc'))
        for name in ('README.md', 'README.en.md', 'LICENSE', 'THIRD_PARTY_NOTICES.md', 'CHANGELOG.md'):
            shutil.copy2(REPO / name, staged / name)
        native_digest = sha(dll)
        if player_only:
            if not external_runtime:
                raise ValueError('玩家包必须使用外部运行库')
            for path in staged.rglob('*'):
                if path.is_file() and path not in runtime_targets and path.relative_to(staged).as_posix() not in expected:
                    path.unlink()
        else:
            native_source = staged / 'source/MouseAim'
            shutil.copytree(REPO / 'native', native_source,
                            ignore=shutil.ignore_patterns('build', 'test-runtime', '__pycache__', '*.pyc'))

            write_json(staged / 'docs/SOURCE-SNAPSHOT.json', {
                'source_version': version['version'],
                'native_sha256': native_digest.upper(),
                'note': 'Native source and DLL hashes generated from the contents of this portable package.',
                'files': [
                    {'path': path.relative_to(staged).as_posix(), 'sha256': sha(path)}
                    for path in sorted(native_source.rglob('*')) if path.is_file()
                ],
            })
        # Match the Windows release manifest when packaging on another host.
        order = PureWindowsPath if player_only else None
        newline = '\r\n' if player_only else None
        manifest = [
            {'Path': path.relative_to(payload).as_posix(), 'SHA256': sha(path).upper()}
            for path in sorted(payload.rglob('*'), key=order) if path.is_file()
        ]
        write_json(staged / 'payload-manifest.json', manifest, newline)
        write_json(staged / 'package-info.json', dict(
            version, native_sha256=native_digest, runtime_version=runtime['version'],
            external_runtime=external_runtime,
            visual_cpp_runtime=dict(redistributable, bundled=vc_redist is not None),
        ), newline)
        subprocess.run([powershell, '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File',
                        str(staged / 'Check-Package.ps1'), '-PackageRoot', str(staged)], check=True)
        if external_runtime:
            for target in runtime_targets:
                target.unlink()
        staged_archive = write_archive(staged, pinned_files)
        if player_only:
            with zipfile.ZipFile(staged_archive) as package:
                required = {f'{output.name}/{name}' for name in expected}
                if len(package.namelist()) != len(required) or set(package.namelist()) != required:
                    raise ValueError(f'玩家包文件清单不符: {required ^ set(package.namelist())}')
        digest = sha(staged_archive)
        staged.rename(output)
        staged_archive.rename(archive)
    archive_checksum.write_text(f'{digest}  {archive.name}\n', encoding='utf-8', newline='\n')
    return {'archive': str(archive), 'bytes': archive.stat().st_size, 'sha256': digest,
            'payload_files': len(manifest), 'native_sha256': native_digest,
            'vc_redist_bundled': vc_redist is not None, 'external_runtime': external_runtime}


if __name__ == '__main__':
    version = json.loads((REPO / 'version.json').read_text(encoding='utf-8'))['version']
    parser = argparse.ArgumentParser()
    parser.add_argument('--runtime-root', type=Path, required=True, help='payload from the pinned upstream portable ZIP')
    parser.add_argument('--native-dll', type=Path, default=REPO / 'native/build/ac8_mouse_aim_010.dll')
    parser.add_argument('--launcher-exe', type=Path, default=REPO / 'native/build/AC8 Integrated.exe')
    parser.add_argument('--output', type=Path, default=REPO / f'dist/AC8-Integrated-Mod-v{version}-Portable')
    parser.add_argument('--powershell', default='powershell.exe', help='PowerShell executable for the package check')
    parser.add_argument('--vc-redist', type=Path, help='unmodified pinned Microsoft Visual C++ x64 Redistributable')
    parser.add_argument('--external-runtime', action='store_true',
                        help='exclude upstream binaries from the ZIP and provision them from their official release')
    parser.add_argument('--player-only', action='store_true', help='restrict to the reviewed portable player files')
    args = parser.parse_args()
    print(json.dumps(build(args.runtime_root.resolve(), args.native_dll.resolve(), args.output.resolve(),
                           args.launcher_exe.resolve(), args.powershell, args.vc_redist, args.external_runtime,
                           args.player_only), indent=2))
