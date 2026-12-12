"""Tiny synthetic inputs. No native compiler, player payload, Git repo or network."""
import json
from pathlib import Path
import zipfile

HEAD = 'a' * 40


def prepare(root, version):
    (root / 'scripts').mkdir(exist_ok=True)
    (root / 'scripts/portable-files.txt').write_text('package-info.json\nexample.txt\n', encoding='utf-8')
    (root / 'version.json').write_text(json.dumps(dict(version=version, native_controller_version=version)),
                                      encoding='utf-8')
    (root / 'docs').mkdir()
    (root / f'docs/RELEASE-v{version}.md').write_text(
        f'# Offline test v{version}\n\n模拟发布\nSynthetic console test', encoding='utf-8')


def make_archive(release, output, *, version=None, data='fixture'):
    output.parent.mkdir(parents=True, exist_ok=True)
    info = json.loads((release.ROOT / 'version.json').read_text('utf-8'))
    if version:
        info['version'] = version
    info['external_runtime'] = True
    archive = Path(str(output) + '.zip')
    with zipfile.ZipFile(archive, 'w') as package:
        package.writestr(output.name + '/package-info.json', json.dumps(info))
        package.writestr(output.name + '/example.txt', data)
    digest = release.sha(archive)
    Path(str(archive) + '.sha256').write_bytes(f'{digest}  {archive.name}\n'.encode('ascii'))
    return digest
