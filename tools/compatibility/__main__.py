"""Run from the checkout with python -B -m tools.compatibility."""
import argparse
from pathlib import Path
import sys

from .profiles import ROOT
from .report import LABELS, MODES, archive, hx, verdict


def clean_path(value):
    return value.strip().strip('"')


def menu(args):
    print('AC8 离线兼容性扫描 · 只读 EXE，不会上传或修改游戏')
    print('1. 基准回归 26581806   2. 新版本扫描   3. 新旧对照   0. 退出')
    choice = input('请选择模式 [2]：').strip() or '2'
    if choice == '0':
        return False
    if choice not in ('1', '2', '3'):
        raise ValueError('无效模式')
    args.mode = {'1': 'baseline', '2': 'new', '3': 'diff'}[choice]
    if not args.exe:
        args.exe = clean_path(input('请拖入或输入待扫描 EXE 的路径：'))
    if args.mode == 'diff':
        args.old = clean_path(input('请拖入或输入旧版 EXE 的路径：'))
    args.out = clean_path(input('报告归档目录 [回车使用 dist/compatibility]：')) or None
    return True


def main():
    parser = argparse.ArgumentParser(description='AC8 本地只读 PE 兼容性分析')
    parser.add_argument('exe', nargs='?', help='当前游戏 EXE 路径')
    parser.add_argument('--mode', choices=MODES, default='new', help='基准回归、新版扫描或新旧对照')
    parser.add_argument('--old', help='diff 模式的对照 EXE')
    parser.add_argument('--out', help='本地归档目录，默认 dist/compatibility')
    parser.add_argument('--menu', action='store_true', help='交互菜单')
    args = parser.parse_args()
    try:
        if args.menu and not menu(args):
            return 0
        if not args.exe or (args.mode == 'diff') != bool(args.old):
            raise ValueError('必须提供当前 EXE，仅 diff 模式还需指定 --old 旧版路径')
        if sys.version_info < (3, 11) or sys.maxsize <= 2**32:
            raise ValueError('请使用 64 位 Python 3.11 或更新版本')
        from .analysis import make_report
        print(f'{MODES[args.mode]}，正在读取 PE、计算 SHA256 并核对特征…', flush=True)
        report = make_report(Path(args.exe), args.mode, Path(args.old) if args.old else None)
        folder = archive(report, args.out or ROOT / 'dist/compatibility')
        for key, label in [('current', '当前文件'), ('previous', '对照文件')]:
            if key not in report:
                continue
            scan = report[key]
            print(f"{label} · Build {scan['build'] or '未知'} · {verdict(scan)}")
            for name, result in scan['targets'].items():
                print(f"  {LABELS[name]}  {hx(result['rva'])}  {result['status']}  "
                      f"原始命中 {result['match_count']}，筛选后 {result['candidate_count']}")
        print('未执行游戏或实机验证。请复核 actor 和各结构体字段。')
        print('中文报告', folder / 'report.md')
        print('JSON 报告', folder / 'report.json')
        return 0 if all(report[k]['static_checks_passed'] for k in ('current', 'previous') if k in report) else 2
    except ImportError as error:
        print(f'扫描依赖不可用（{error}），请运行 python -m pip install -r tools/compatibility/requirements.txt',
              file=sys.stderr)
    except (ValueError, OSError, EOFError, MemoryError) as error:
        print(f'扫描中止，请检查文件、目录和可用内存。{error}', file=sys.stderr)
    except KeyboardInterrupt:
        print('已取消。', file=sys.stderr)
    return 1


if __name__ == '__main__':
    sys.exit(main())
