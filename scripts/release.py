"""Windows portable release workflow. Run from release.ps1."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.request
import zipfile

ROOT = Path(__file__).resolve().parents[1]
REPO = 'Tenryu0/AC8-Integrated-Mod-Fix'
REMOTE = f'https://github.com/{REPO}.git'
VERSION_FILES = (
    'version.json', 'package-template/validation-status.json',
    'package-template/开始使用.md', 'package-template/验收反馈模板.txt',
    'README.md', 'README.en.md', 'docs/INSTALL.md', 'docs/DEVELOPMENT.md',
    'tests/Test-PortableCompatibility.ps1', '.github/workflows/portable.yml',
)
PS = ('powershell.exe', '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File')


def require(condition, message):
    if not condition:
        raise ValueError(message)


def run(*args, capture=False, cwd=ROOT):
    result = subprocess.run(args, cwd=cwd, check=True,
                            stdout=subprocess.PIPE if capture else None)
    if capture:
        return result.stdout.decode('utf-8').strip()


def read(*args):
    return run(*args, capture=True)


def sha(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def version_changes(old, new):
    match = re.fullmatch(r'([0-9]+)\.([0-9]+)\.([0-9]+)(?:-[A-Za-z0-9]+(?:[.-][A-Za-z0-9]+)*)?', new)
    require(match and len(new) <= 64 and max(map(int, match.groups())) <= 65534,
            '版本号无效，例如 2.5.3-26581806-unofficial-r3')
    changes = {}
    for name in VERSION_FILES:
        path = ROOT / name
        raw = path.read_bytes()
        require(old.encode() in raw, f'{name} 版本与 version.json 不一致')
        if name == 'version.json':
            updated = raw
            for key in ('version', 'native_controller_version'):
                prefix = f'"{key}": "{old}'
                require(prefix.encode() in raw, f'版本字段不一致 {key}')
                updated = updated.replace(prefix.encode(), f'"{key}": "{new}'.encode(), 1)
        else:
            updated = raw.replace(old.encode(), new.encode())
        if updated != raw:
            changes[path] = updated
    return changes


def preflight():
    require(os.name == 'nt' and os.environ.get('ProgramFiles(x86)'),
            '需要 Windows x64、Visual Studio 2022 C++ 工具及 Windows SDK。')
    for tool in ('git', 'powershell.exe', 'cmd.exe'):
        require(shutil.which(tool), f'找不到 {tool}')
    compiler = Path(os.environ['SystemRoot']) / 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
    require(compiler.is_file(), '缺少 .NET Framework 4 x64 C# 编译器')
    finder = Path(os.environ['ProgramFiles(x86)']) / 'Microsoft Visual Studio/Installer/vswhere.exe'
    require(finder.is_file(), '未找到 vswhere，请安装 Visual Studio Build Tools。')
    vs = read(finder, '-utf8', '-latest', '-products', '*', '-requires',
              'Microsoft.VisualStudio.Component.VC.Tools.x86.x64', '-property', 'installationPath')
    vc = Path(vs) / 'VC/Auxiliary/Build/vcvars64.bat'
    require(vs and vc.is_file(), '找不到 MSVC x64 工具链')
    run(sys.executable, '-B', '-c', 'import numpy, lupa, PIL')
    return vc


def runtime(folder):
    config = json.loads(Path('runtime-dependencies.json').read_text('utf-8'))
    upstream = config['upstream_archive']
    archive = folder / 'UE4SS.zip'
    print('下载并校验固定版本的 UE4SS…', flush=True)
    with urllib.request.urlopen(upstream['url'], timeout=90) as response, archive.open('xb') as out:
        shutil.copyfileobj(response, out)
    require(sha(archive) == upstream['sha256'], 'UE4SS 压缩包 SHA256 不匹配')
    with zipfile.ZipFile(archive) as z:
        for entry in config['files']:
            target = folder / entry['path']
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(z.read(entry['archive_path']))
            require(sha(target) == entry['sha256'], f'运行库校验失败 {target.name}')
    return archive


DLL = 'ac8_mouse_aim_010.dll'
EXE = 'AC8 Integrated.exe'
DLL_MEMBER = 'payload/Game/Binaries/Win64/ue4ss/Mods/AC8MouseAim/Scripts/' + DLL


def compile_native(env, output):
    build_dir = ROOT / 'native/build'
    binaries = (build_dir / DLL, build_dir / EXE)
    # Save previous outputs outside the compiler's search path, never restore as a fallback.
    for binary in binaries:
        if binary.exists():
            backup = output.parent / 'previous'
            backup.mkdir(exist_ok=True)
            binary.rename(backup / binary.name)
    subprocess.run(['cmd.exe', '/d', '/c', r'scripts\release-native.cmd'], env=env, check=True)
    for binary in binaries:
        require(binary.is_file() and binary.stat().st_size > 0, f'编译未生成有效文件 {binary}')
    return {DLL_MEMBER: sha(binaries[0]), EXE: sha(binaries[1])}


def verify_binaries(output, digests):
    with zipfile.ZipFile(str(output) + '.zip') as package:
        for name, digest in digests.items():
            data = package.read(f'{output.name}/{name}')
            require(hashlib.sha256(data).hexdigest() == digest, f'包内文件与本次编译结果不符 {name}')


def build(vc, output):
    python = (sys.executable, '-X', 'utf8')
    run(*python, 'scripts/validate-source.py')
    run(*python, 'tools/check-localization.py')
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        archive = runtime(folder)
        print('编译 DLL、运行原生回归测试并构建启动器…', flush=True)
        # dumpbin and the native tests need the same vcvars64 environment.
        env = dict(os.environ, AC8_RELEASE_VC=str(vc),
                   AC8_RELEASE_RUNTIME=str(folder / 'Game/Binaries/Win64/ue4ss/UE4SS.dll'),
                   AC8_RELEASE_REPORT=str(output.parent / 'checks'))
        digests = compile_native(env, output)
        for name in ('Discovery', 'Launcher', 'Keybindings', 'MouseSettings'):
            run(*PS, f'tests/Test-{name}.ps1')
        for name in ('helmet', 'native_style', 'observation', 'view_context'):
            run(*python, f'tests/test_{name}.py')
        run(*python, 'scripts/build-package.py', '--runtime-root', folder, '--external-runtime',
            '--player-only', '--output', output)
        verify_binaries(output, digests)
        run(*PS, 'tests/Test-PortableCompatibility.ps1', '-PackageRoot', output,
            '-RuntimeArchive', archive)


def check_publish(tag):
    require(shutil.which('gh'), '请安装 GitHub CLI 并运行 gh auth login')
    for flag in ([], ['--push']):
        require(read('git', 'remote', 'get-url', *flag, '--all', 'origin') == REMOTE,
                'origin 读取或推送地址与本项目不一致，已停止。')
    require(read('git', 'branch', '--show-current') == 'main', '仅允许从 main 发布')
    require(not read('git', '--no-optional-locks', 'status', '--porcelain', '-uall'),
            '工作区不干净，请先审查、提交并推送修改。')
    head = read('git', 'rev-parse', 'HEAD')
    refs = read('git', 'ls-remote', 'origin', 'refs/heads/main', f'refs/tags/{tag}').splitlines()
    require(f'{head}\trefs/heads/main' in refs, '当前提交与 origin/main 不同步')
    require(len(refs) == 1 and not read('git', 'tag', '--list', tag), '本地或远程标签已存在')
    endpoint = f'repos/{REPO}'
    require(read('gh', 'api', '--hostname', 'github.com', endpoint, '--jq', '.permissions.push') == 'true',
            'GitHub CLI 缺少推送权限，请检查 gh auth status')
    tags = read('gh', 'api', '--hostname', 'github.com', endpoint + '/releases',
                '--paginate', '--jq', '.[].tag_name').splitlines()
    require(tag not in tags, '同名 Release 或草稿已存在，禁止覆盖。')
    return head


def publish(tag, head, notes, assets):
    digests = [sha(p) for p in assets]
    print(f'\n发布摘要\n{REMOTE}\nmain @ {head}\n标签 {tag}，GitHub 预发布\n说明 {notes}')
    for path, digest in zip(assets, digests):
        print(path, digest)
    body = notes.read_text('utf-8-sig')
    print(body)
    require(input(f'输入完整标签 {tag} 确认发布，其他输入取消：').strip() == tag, '已取消发布')
    require(check_publish(tag) == head and [sha(p) for p in assets] == digests
            and notes.read_text('utf-8-sig') == body, '确认期间内容发生变化，已停止')
    run('git', 'tag', tag, head)
    run('git', 'push', '--no-follow-tags', 'origin', f'refs/tags/{tag}:refs/tags/{tag}')
    run('gh', 'release', 'create', tag, *assets, '--repo', 'github.com/' + REPO,
        '--verify-tag', '--prerelease', '--title', f'AC8 Integrated Mod {tag}', '--notes-file', notes)

    result = json.loads(read('gh', 'api', '--hostname', 'github.com', f'repos/{REPO}/releases/tags/{tag}'))
    uploaded = {item['name']: item.get('digest') for item in result['assets']}
    require(result['prerelease'] and not result['draft'] and
            uploaded == {path.name: 'sha256:' + digest for path, digest in zip(assets, digests)},
            '远程发布已创建，但附件摘要或状态未通过验证。请在 GitHub 核对，勿重复发布。')
    print('发布及附件校验完成', result['html_url'])


def main():
    require(sys.version_info >= (3, 11), '请安装 Python 3.11 或更新版本，推荐 3.13')
    os.chdir(ROOT)
    parser = argparse.ArgumentParser()
    parser.add_argument('--version')
    parser.add_argument('--notes', type=Path)
    parser.add_argument('--publish', action='store_true')
    parser.add_argument('--dry-run', action='store_true')
    args = parser.parse_args()
    old = json.loads(Path('version.json').read_text('utf-8'))['version']
    version = (args.version or old).removeprefix('v')
    changes = version_changes(old, version)
    tag = 'v' + version
    name = f'AC8-Integrated-Mod-{tag}-Portable'
    print(f'版本 {old} → {version}\n目标 dist/<独立目录>/{name}.zip 和 .zip.sha256')
    for path in changes:
        print('同步版本', path.relative_to(ROOT))
    print('检查依赖 → 编译 DLL 和 EXE → 回归测试 → 玩家包清单及 SHA256 校验', flush=True)
    if args.publish:
        print(f'发布至 {REPO}，检查 main、工作区、远程、标签和 Release，确认后推送 {tag}')
        require(args.notes and args.notes.suffix.lower() == '.md' and args.notes.is_file()
                and args.notes.read_text('utf-8-sig').strip(), '请用 -Notes 指定非空 Markdown 文件')
        require(not changes, '先本地构建新版本，审查并提交、推送版本修改，再发布。')
        head = check_publish(tag)
    if args.dry_run:
        print('只读预览结束，未编译、写入或上传。')
        return
    vc = preflight()
    for path, data in changes.items():
        path.write_bytes(data)
    Path('dist').mkdir(exist_ok=True)
    output = Path(tempfile.mkdtemp(dir=ROOT / 'dist', prefix='release-')) / name
    build(vc, output)
    package = Path(str(output) + '.zip')
    checksum = Path(str(package) + '.sha256')
    digest = sha(package)
    require(checksum.read_text('utf-8').strip() == f'{digest}  {package.name}', 'ZIP SHA256 校验失败')
    print(f'构建验证通过 {package}\nSHA256 {digest}', flush=True)
    if args.publish:
        publish(tag, head, args.notes, [package, checksum])


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, subprocess.CalledProcessError, zipfile.BadZipFile, EOFError) as error:
        sys.exit(f'操作失败，已停止：{error}')
