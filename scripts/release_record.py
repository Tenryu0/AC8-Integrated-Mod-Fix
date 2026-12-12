"""Local evidence for reusing a verified Windows build. Never included in the ZIP."""
import hashlib
import json
import re
import zipfile

RECORD = 'build-record.json'


def sha(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def require(condition, message):
    if not condition:
        raise ValueError(message)


def package_name(tag):
    return f'AC8-Integrated-Mod-{tag}-Portable'


def build_directory(root, selection, tag):
    selected = selection.resolve(strict=True)
    if selected.is_file():
        require(selected.name in (package_name(tag) + '.zip', RECORD), '请选择当前版本的 ZIP 或构建目录。')
        selected = selected.parent
    require(selected.is_dir() and selected.parent == (root / 'dist').resolve()
            and selected.name.startswith('release-'), '只可使用本仓库 dist/release-* 下的独立构建目录。')
    return selected


def attachments(folder, tag):
    archive = folder / (package_name(tag) + '.zip')
    return [archive, archive.with_suffix('.zip.sha256')]


def verify_checksum(assets):
    archive, checksum = assets
    for path in assets:
        require(path.is_file() and not path.is_symlink(), f'附件缺失或为链接 {path}')
    digest = sha(archive)
    require(checksum.read_bytes() == f'{digest}  {archive.name}\n'.encode('ascii'), 'ZIP SHA256 校验失败')
    return digest


def _record(root, tag, head, assets, digest):
    require(re.fullmatch('[0-9a-f]{40}', head), '构建提交必须为完整 Git SHA。')
    archive, checksum = assets
    version = json.loads((root / 'version.json').read_text('utf-8'))
    require('v' + version['version'] == tag, '版本号与当前源码不符。')
    prefix = package_name(tag) + '/'
    names = (root / 'scripts/portable-files.txt').read_text('utf-8').splitlines()
    with zipfile.ZipFile(archive) as package:
        require(len(package.namelist()) == len(names)
                and set(package.namelist()) == {prefix + name for name in names}, 'ZIP 与玩家白名单不符。')
        info = json.loads(package.read(prefix + 'package-info.json'))
        require(isinstance(info, dict) and all(info.get(k) == v for k, v in version.items())
                and info.get('external_runtime') is True,
                '包内版本、游戏 Build 或运行库模式与源码不符。')
    data = dict(schema=1, commit=head, version=version['version'], tag=tag, checks='passed',
                sha256={archive.name: digest, checksum.name: sha(checksum)})
    return (json.dumps(data, indent=2, sort_keys=True) + '\n').encode('utf-8')


def _pin(store, record):
    # A portable sidecar alone could be replaced together with both attachments.
    return store / (hashlib.sha256(record).hexdigest() + '.json')


def save_record(root, store, folder, tag, head, built_digest):
    """Called only after the full build, native hash comparison and compatibility tests."""
    assets = attachments(folder, tag)
    digest = verify_checksum(assets)
    require(digest == built_digest, '构建后的 ZIP 已变化，拒绝记录。')
    record = _record(root, tag, head, assets, digest)
    store.mkdir(parents=True, exist_ok=True)
    pin = _pin(store, record)
    if not pin.exists():
        with pin.open('xb') as stream:
            stream.write(record)
    require(pin.read_bytes() == record, '本地 Git 构建记录不一致。')
    path = folder / RECORD
    with path.open('xb') as stream:
        stream.write(record)
    return path


def verify_record(root, store, folder, tag, head):
    path = folder / RECORD
    require(path.is_file() and not path.is_symlink(), '缺少有效构建记录，请从干净的当前提交重新构建并验收。')
    record = path.read_bytes()
    pin = _pin(store, record)
    require(pin.is_file() and not pin.is_symlink() and pin.read_bytes() == record,
            '本仓库缺少对应的验证记录或记录被改动，禁止复用。')
    assets = attachments(folder, tag)
    digest = verify_checksum(assets)
    require(record == _record(root, tag, head, assets, digest),
            '源码提交、版本或附件 SHA256 与构建记录不符，禁止复用。')
    return assets, [digest, sha(assets[1])]
