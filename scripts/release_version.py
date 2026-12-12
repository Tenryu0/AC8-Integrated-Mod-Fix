"""Shared version validation for the Windows launcher and release tooling."""
import re


def numeric_version(version):
    """Keep all four parts when present. Read historical triples and suffixed tags."""
    match = re.fullmatch(r'([0-9]+(?:\.[0-9]+){2,3})(?:-[A-Za-z0-9]+(?:[.-][A-Za-z0-9]+)*)?', version)
    if not match or len(version) > 64 or max(map(int, match[1].split('.'))) > 65534:
        raise ValueError('版本号无效，示例 2.5.4.1。每段必须在 0 到 65534 之间。')
    return match[1]
