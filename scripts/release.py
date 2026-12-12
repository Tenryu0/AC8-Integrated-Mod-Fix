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
sys.path.insert(0, str(ROOT / 'scripts'))
from release_version import numeric_version
from release_console import read_confirmation
from release_record import (attachments, build_directory, package_name, require, save_record, sha,
                            verify_checksum, verify_record)

REPO = 'Tenryu0/AC8-Integrated-Mod-Fix'
REMOTE = f'https://github.com/{REPO}.git'
VERSION_FILES = (
    'version.json', 'package-template/validation-status.json',
    'package-template/开始使用.md', 'package-template/验收反馈模板.txt',
    'README.md', 'README.en.md', 'docs/INSTALL.md', 'docs/DEVELOPMENT.md',
    'tests/Test-PortableCompatibility.ps1', 'native/src/mouse_aim.cpp', 'docs/en/INSTALL.md',
)
PS = ('powershell.exe', '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File')


def run(*args, capture=False, cwd=ROOT):
    result = subprocess.run(args, cwd=cwd, check=True, stdin=subprocess.DEVNULL,
                            stdout=subprocess.PIPE if capture else None)
    if capture:
        return result.stdout.decode('utf-8').strip()


def read(*args):
    return run(*args, capture=True)


def version_changes(old, new):
    numeric_version(new)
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
            # Avoid editing historical examples, partial version numbers or unrelated constants.
            token = rb'(?<![0-9.])' + re.escape(old.encode()) + rb'(?![0-9.]|-[0-9])'
            updated, count = re.subn(token, new.encode(), raw, count=1)
            require(count, f'{name} 未找到完整版本号')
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
    subprocess.run(['cmd.exe', '/d', '/c', r'scripts\release-native.cmd'], env=env, check=True, stdin=subprocess.DEVNULL)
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
        for name in ('Discovery', 'Launcher', 'Keybindings', 'MouseSettings', 'Features', 'GUI',
                     'GuiLayout', 'ExtraMods', 'ExtraModsManager', 'Package'):
            run(*PS, f'tests/Test-{name}.ps1')
        for name in ('helmet', 'native_style', 'observation', 'view_context', 'integration', 'visuals',
                     'missile_modes', 'feature_groups', 'release'):
            run(*python, f'tests/test_{name}.py')
        run(*python, 'scripts/build-package.py', '--runtime-root', folder, '--external-runtime',
            '--player-only', '--output', output)
        package = Path(str(output) + '.zip')
        built_digest = sha(package)
        verify_binaries(output, digests)
        run(*PS, 'tests/Test-PortableCompatibility.ps1', '-PackageRoot', output,
            '-RuntimeArchive', archive)
        require(sha(package) == built_digest, '测试期间 ZIP 已变化，已停止。')
        return built_digest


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


def default_notes(tag):
    return ROOT / 'docs' / f'RELEASE-{tag}.md'


def release_notes(tag, override=None):
    path = default_notes(tag)
    require(path.is_file(), f'缺少对应版本的发布说明 {path}，已停止发布。')
    title, body = read_notes(tag, path)
    if override:
        path = override
        title, body = read_notes(tag, path)
    return path, title, body


def read_notes(tag, path):
    require(path.suffix.lower() == '.md' and path.is_file(), f'请检查发布说明文件 {path}')
    body = path.read_text('utf-8-sig').strip()
    title, _, content = body.partition('\n')
    require(title.startswith('# ') and re.search(r'(?<![\w.])' + re.escape(tag) + r'(?![\w.-])', title),
            f'发布说明缺少对应版本标题 {tag}，请检查 {path}')
    require(re.search(r'[\u4e00-\u9fff]', content) and re.search(r'[A-Za-z]{2,} +[A-Za-z]{2,}', content),
            f'请填写中英文发布说明 {path}，禁止空白发布。')
    return title[2:].strip(), body


def is_prerelease(tag):
    # Historical three-part releases and explicitly suffixed versions retain their preview status.
    return '-' in tag or numeric_version(tag.removeprefix('v')).count('.') == 2


def clean_commit():
    if read('git', '--no-optional-locks', 'status', '--porcelain', '-uall'):
        return None
    return read('git', 'rev-parse', 'HEAD')


def record_store():
    return Path(read('git', 'rev-parse', '--absolute-git-dir')) / 'ac8-verified-builds'


def publish(tag, head, notes, folder, *, reuse=False, dry_run=False):
    assets, digests = verify_record(ROOT, record_store(), folder, tag, head)
    notes, title, body = release_notes(tag, notes)
    preview = is_prerelease(tag)
    kind = 'GitHub 预发布' if preview else 'GitHub 正式版'
    print(f'\n发布摘要\n{REMOTE}\nmain @ {head}\n标签 {tag}，{kind}\n标题 {title}\n说明 {notes}')
    print(body, '\n\n待上传附件及 SHA256')
    for path, digest in zip(assets, digests):
        print(path, digest)
    if reuse:
        print('复用本地构建。请核对以上 SHA256，确认你已实机验收此 ZIP。')
    if dry_run:
        print('只读预览结束，未编译、写入或上传。')
        return
    answer = read_confirmation(f'输入完整标签 {tag} 确认发布，其他输入取消：')
    require(answer == tag, '已取消发布，输入与完整标签不一致。')
    require(check_publish(tag) == head and
            verify_record(ROOT, record_store(), folder, tag, head) == (assets, digests)
            and release_notes(tag, notes) == (notes, title, body), '确认期间内容发生变化，已停止')
    run('git', 'tag', tag, head)
    run('git', 'push', '--no-follow-tags', 'origin', f'refs/tags/{tag}:refs/tags/{tag}')
    run('gh', 'release', 'create', tag, *assets, '--repo', 'github.com/' + REPO,
        '--verify-tag', *(['--prerelease'] if preview else []), '--title', title, '--notes-file', notes)

    result = json.loads(read('gh', 'api', '--hostname', 'github.com', f'repos/{REPO}/releases/tags/{tag}'))
    uploaded = {item['name']: item.get('digest') for item in result['assets']}
    sizes = {path.name: path.stat().st_size for path in assets}
    require(result['tag_name'] == tag and len(result['assets']) == len(assets) and
            all(item['state'] == 'uploaded' and item['size'] == sizes.get(item['name']) for item in result['assets']),
            '远程标签、附件大小或上传状态不匹配，请检查 GitHub。')
    require(result['prerelease'] == preview and not result['draft'] and result['name'] == title and
            uploaded == {path.name: 'sha256:' + digest for path, digest in zip(assets, digests)},
            '远程发布已创建，但附件摘要或状态未通过验证。请在 GitHub 核对，勿重复发布。')
    require(read('git', 'ls-remote', 'origin', f'refs/tags/{tag}') == f'{head}\trefs/tags/{tag}',
            '远程标签未指向确认的提交，请检查 GitHub。')
    print('发布及附件校验完成', result['html_url'])


def main():
    require(sys.version_info >= (3, 11), '请安装 Python 3.11 或更新版本，推荐 3.13')
    os.chdir(ROOT)
    parser = argparse.ArgumentParser()
    parser.add_argument('--version')
    parser.add_argument('--notes', type=Path)
    parser.add_argument('--publish', action='store_true')
    parser.add_argument('--build-dir', type=Path)
    parser.add_argument('--dry-run', action='store_true')
    args = parser.parse_args()
    reuse = args.build_dir is not None
    require(not reuse or args.publish, '复用验收包需要显式指定 -Publish。')
    old = json.loads(Path('version.json').read_text('utf-8'))['version']
    version = (args.version or old).removeprefix('v')
    changes = version_changes(old, version)
    tag = 'v' + version
    name = package_name(tag)
    print(f'版本 {old} → {version}')
    if reuse:
        require(not changes, '复用验收包不能更改版本。')
        folder = build_directory(ROOT, args.build_dir, tag)
        print(f'复用 {folder}，核对提交、构建记录、版本和两个附件的 SHA256，不重新编译。')
    else:
        print(f'目标 dist/<独立目录>/{name}.zip 和 .zip.sha256')
        print('检查依赖 → 编译 DLL 和 EXE → 回归测试 → 玩家包清单及 SHA256 校验', flush=True)
    for path in changes:
        print('同步版本', path.relative_to(ROOT))
    if not args.publish:
        path = default_notes(tag)
        print(f'发布说明 {path}' + ('' if path.is_file() else '（缺失，仅影响发布）'))
    if args.publish:
        print(f'发布至 {REPO}，检查 main、工作区、远程、标签和 Release，确认后推送 {tag}')
        notes, title, body = release_notes(tag, args.notes)
        print(f'标题 {title}\n发布说明 {notes}')
        if args.dry_run and not reuse:
            print(body)
        require(not changes, '先本地构建新版本，审查并提交、推送版本修改，再发布。')
        head = check_publish(tag)
        if reuse:
            publish(tag, head, notes, folder, reuse=True, dry_run=args.dry_run)
            return
    if args.dry_run:
        print('只读预览结束，未编译、写入或上传。')
        return
    vc = preflight()
    source = head if args.publish else (None if changes else clean_commit())
    for path, data in changes.items():
        path.write_bytes(data)
    Path('dist').mkdir(exist_ok=True)
    output = Path(tempfile.mkdtemp(dir=ROOT / 'dist', prefix='release-')) / name
    built_digest = build(vc, output)
    package, checksum = attachments(output.parent, tag)
    require(verify_checksum([package, checksum]) == built_digest, '构建后的 ZIP 已变化，已停止。')
    if source and clean_commit() == source:
        record = save_record(ROOT, record_store(), output.parent, tag, source, built_digest)
        print(f'可复用构建记录 {record}\n源码提交 {source}')
    else:
        require(not args.publish, '构建前后源码提交或工作区发生变化，已停止发布。')
        print('本次版本有变更或源码未保持干净，安装包仅供本地使用，不能复用发布。')
    print(f'构建验证通过 {package}\nSHA256 {built_digest}', flush=True)
    if args.publish:
        require(release_notes(tag, args.notes) == (notes, title, body), '构建期间发布说明已变化')
        publish(tag, head, notes, output.parent)


if __name__ == '__main__':
    try:
        main()
    except (EOFError, KeyboardInterrupt):
        sys.exit('确认或操作被中断，已停止。')
    except (OSError, ValueError, subprocess.CalledProcessError, zipfile.BadZipFile) as error:
        sys.exit(f'操作失败，已停止：{error}')
