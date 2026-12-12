"""Attach build provenance and comparisons only after independent detection."""
from .locate import ACTOR_OFFSET, CANDIDATE, CONFIRMED, CONFLICT, SAMPLE, locate
from .pe import Image
from .profiles import BASELINE, ISSUE, ISSUE_IDENTITY, ISSUE_RVAS, load_profiles

FIELDS = {
    '飞控': [
        ('pawn → FE', 0x2268), ('pawn → state', 0x22A0), ('pawn → R', 0x2300),
        ('pawn → P', 0x2C28), ('context → FE 指针', 0), ('context → P 指针', 8),
        ('state → yaw', 8), ('R → 角速度', 0x178), ('R → 速度', 0x18),
        ('FE → 四元数选择', 0x868), ('FE → 四元数 1', 0x8F8), ('FE → 四元数 2', 0x920),
    ],
    'F2': [('pawn → component', 0x1AE8), ('component → selected', 0x750),
           ('component → candidates', 0x870), ('component → count', 0x878)],
    'F3': [('pawn → root', 0x1A0), ('root → 位置', 0x220),
           ('manager → POV', 0x14A0), ('manager → FOV', 0x14D0)],
}
RUNTIME = [
    '离线单人任务中确认主飞控输入、手动接管、暂停和切换视角后的恢复。',
    'F2 核对 HMD ready 和 HMD_SELECT 日志、候选列表与实际选择，确认自动选择未受影响。',
    'F3 核对 native camera post-update registered 和 POST-UPDATE ACTIVE，验证视角、FOV、过场及重生恢复。',
    '核对每个字段的反射布局和运行日志。静态命中不能证明对象身份或运行时数据有效。',
]
LENGTH_NOTE = 'Issue #13 的 update/cache 长度为 14/9，当前 C++ 数组实际为 15/8，扫描以源码为准。'
BASE_KEY = (ISSUE_IDENTITY['timestamp'], ISSUE_IDENTITY['size_of_image'])


def field_checks(targets):
    hints = {}
    if targets['site']['rva'] is not None:
        hints['pawn → component'] = '调用点指令包含 +0x1AE8'
    if targets['cache']['rva'] is not None:
        hints['manager → POV'] = 'getter 包含 +0x14A0'
    actor = targets['actor']
    if actor['rva'] is not None:
        hints['pawn → root'] = 'actor 候选包含 +0x1A0'
        if actor['evidence'][0]['root_220_read'] is not None:
            hints['root → 位置'] = '同一候选中观察到 [rax+0x220] 读取'
    return [dict(group=group, field=field, offset=offset, status='待实机验证',
                 evidence=hints.get(field, '无法静态确认'))
            for group, items in FIELDS.items() for field, offset in items]


def analyze(path, profiles, baseline=False):
    patterns, tables, hashes = profiles
    image = Image(path)
    targets = locate(image, patterns)
    info = image.metadata()
    build = next((b for b, digest in hashes.items() if digest.upper() == image.sha256), None)
    identity_checks = {k: info[k] == v for k, v in ISSUE_IDENTITY.items()}
    identity_checks['version_json'] = hashes.get(BASELINE, '').upper() == ISSUE_IDENTITY['sha256']
    is_baseline = all(identity_checks.values())
    key = (image.timestamp, image.size_of_image)
    compare_baseline = baseline or image.sha256 == ISSUE_IDENTITY['sha256']
    # For unknown files a familiar timestamp alone cannot identify a Steam build.
    native = tables.get(BASE_KEY if compare_baseline else key, {})
    problems = []
    if compare_baseline and not is_baseline:
        problems.append('基准身份不符，检查 ' + '、'.join(k for k, ok in identity_checks.items() if not ok))
    if not build and key in tables:
        problems.append('PE 时间戳与映像大小命中历史表但 SHA256 未知，不能认定为该版本。')
    if build and not native:
        problems.append('已知 SHA256 没有对应的源码 PE 表项。')
    for name, item in targets.items():
        found = item['rva']
        item['issue_rva'] = ISSUE_RVAS[name]
        item['source_rva'] = native.get(name)
        item['issue_match'] = None if found is None else found == ISSUE_RVAS[name]
        item['source_match'] = None if found is None or name not in native else found == native[name]
        if is_baseline and name != 'yaw' and native.get(name) != ISSUE_RVAS[name]:
            problems.append(f'{name} 源码地址与 Issue #13 存在差异。')
        if found is not None and ((is_baseline and found != ISSUE_RVAS[name])
                                  or (build and name in native and found != native[name])):
            item['status'] = CONFLICT
            item['reason'] += '独立定位与已知版本记录不一致，保留扫描值供人工核对。'
        if item['status'] != CONFIRMED:
            problems.append(f"{name} 为{item['status']}，复核签名、函数边界及关联证据。")
    actor = targets['actor']
    # Report whether the Issue estimate itself passed the individual checks, even
    # if unrelated matches would otherwise push it out of the displayed sample.
    if compare_baseline:
        guess = ISSUE_RVAS['actor']
        pos = guess + ACTOR_OFFSET
        section = image.section(pos, 7)
        actor['issue_probe'] = {
            'fingerprint_match': bool(section and section.executable
                                      and image.read(pos, 7) == patterns['actor'].code),
            'survived_filters': any(e['start'] == guess for e in actor['evidence']),
        }
    actor['evidence'] = actor['evidence'][:SAMPLE]
    if not actor['exception_entries']:
        problems.append('actor 无可靠异常目录，需独立确认函数入口。')
    if not build:
        problems.append('用 Steam 本地清单核对 Build ID，未知哈希不能由文件名推断。')
    guards = all(t['status'] == CONFIRMED for n, t in targets.items() if n != 'actor')
    # This validates the actor fingerprint as a guard, never the semantic identity.
    guards = guards and actor['status'] == CANDIDATE and actor['exception_entries'] > 0
    if compare_baseline:
        guards = (guards and is_baseline and
                  all(native.get(k) == v for k, v in ISSUE_RVAS.items() if k != 'yaw'))
    if (not build and key in tables) or (build and not native):
        guards = False
    return dict(identity=info, build=build, baseline_identity_checks=identity_checks,
                is_baseline=is_baseline, source_table_key=BASE_KEY if compare_baseline else key,
                targets=targets, static_checks_passed=guards, runtime_verified=False,
                field_checks=field_checks(targets), review=problems)


def make_report(path, mode, old=None):
    if mode not in ('baseline', 'new', 'diff') or (mode == 'diff') != (old is not None):
        raise ValueError('仅 diff 模式需要且必须提供旧版 EXE')
    profiles = load_profiles()
    signatures = {name: dict(source=p.source, length=len(p.code), fixed=p.mask.count(255),
                             pattern=p.pattern()) for name, p in profiles[0].items()}
    current = analyze(path, profiles, baseline=mode == 'baseline')
    report = dict(schema=1, mode=mode, current=current, runtime_checks=RUNTIME,
                  reference=dict(build=BASELINE, identity=ISSUE_IDENTITY, issue=ISSUE,
                                 actor_estimated=True, note=LENGTH_NOTE),
                  signatures=signatures, sample_limit=SAMPLE)
    if old is not None:
        previous = analyze(old, profiles)
        report['previous'] = previous
        report['diff'] = {}
        for name, target in current['targets'].items():
            earlier = previous['targets'][name]
            a, b = earlier['rva'], target['rva']
            report['diff'][name] = dict(old_rva=a, new_rva=b, old_status=earlier['status'],
                                        new_status=target['status'],
                                        delta=b - a if None not in (a, b) else None)
    return report
