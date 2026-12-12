"""Local-only reports. Do not include absolute input paths or executable contents."""
from datetime import datetime, timezone
import json
from pathlib import Path
import re
import tempfile

LABELS = {'yaw': '主飞控 yaw', 'select': 'F2 select', 'site': 'F2 site',
          'vtable': 'F3 vtable', 'update': 'F3 update', 'cache': 'F3 cache', 'actor': 'F3 actor'}
MODES = {'baseline': '基准回归', 'new': '新版本扫描', 'diff': '新旧文件对照'}


def hx(n):
    return '—' if n is None else f'0x{n:X}'


def addresses(values):
    return '、'.join(map(hx, values)) or '—'


def verdict(scan):
    return '静态检查通过' if scan['static_checks_passed'] else '静态检查未通过，需复核'


def actor_comparison(actor):
    diag = actor.get('diagnostics')
    if not diag or not diag['rows']:
        return []
    rows = diag['rows']
    lines = ['', '### F3 actor 候选对照', '',
             f"扩展检查 {len(rows)}/{actor['candidate_count']} 个候选。旧记录中的空值只表示短窗口未发现直接读取。",
             '下表各项仅供人工复核，不改变原始候选集、状态或退出码。', '',
             '|入口 RVA|函数字节|前缀摘要|入口 RCX 可追踪|判空分支|单路径读取位置字节|直接入站 已核对/原始|相机直接调用|',
             '|---|---:|---|---|---:|---:|---:|---|']
    for row in rows:
        inc = row['incoming']
        calls = f"{inc['verified_count']}/{inc['raw_count']}"
        start = hx(row['start'])
        if 'error' in row:
            lines.append(f"|{start}|—|—|—|—|—|{calls}|{row['error']}|")
            continue
        summary = row['shape_sha256'][:12]
        entry = '是' if row['linear_entry_rcx'] else '未知'
        links = '、'.join(row['camera_links']) or '—'
        lines.append(f"|{start}|{row['function_size']}|{summary}|{entry}|{len(row['null_branches'])}|"
                     f"{row['position_bytes_on_one_path']}/24|{calls}|{links}|")

    lines += ['', '- 单路径覆盖 +0x220 至 +0x237 的候选　' + addresses(diag['position_span']),
              '- 与已定位 update 或 cache 存在直接调用线索的候选　' + addresses(diag['direct_camera_edges']),
              '- 两类线索均非必要条件。覆盖字节不证明数据类型，空值不排除间接访问或其他路径。',
              f"- 每个函数最多分析 {diag['window_bytes']} 字节、{diag['state_limit']} 个状态。"
              '前缀摘要按指令形态分组。入口 RCX 只检查顺序路径，不能证明对象类型。', '']
    for row in rows:
        if 'error' in row:
            continue
        inc = row['incoming']
        loads = '、'.join(f"{load['offset']:+#x}×{load['width']}B" for load in row['loads']) or '—'
        callers = sorted({c['start'] for c in inc['callers']})
        limits = list(row['stop_reasons'])
        if row['window_truncated']:
            limits.append('window_limit')
        if inc['unverified_count']:
            limits.append('部分入站未核对')
        lines.append(f"- **{hx(row['start'])}**　指针相关读取 {loads}，直接调用者样例 {addresses(callers)}。")
        for name, shared in row['shared_callers'].items():
            lines.append(f"  - 与 {name} 的共同调用者样例 {addresses(shared)}")
        if limits:
            lines.append('  - 分析限制　' + '、'.join(limits))
    lines += ['', '更多证据见 JSON 的 targets.actor.diagnostics.rows，包括调用点、出站目标和未核对原因。']
    return lines


def describe(scan, title):
    info = scan['identity']
    build = scan['build'] or '未知（SHA256 未收录）'
    lines = [
        f'## {title} · {verdict(scan)}', '',
        f"- Steam Build（以 SHA256 对照 version.json） {build}",
        f"- 文件大小 {info['file_size']:,} 字节",
        f"- SHA256 `{info['sha256']}`",
        f"- PE TimeDateStamp {hx(info['timestamp'])}，SizeOfImage {hx(info['size_of_image'])}，"
        f"ImageBase {hx(info['image_base'])}",
        '- 与 26581806 基准对照 ' + '、'.join(
            k + (' ✓' if ok else ' ✗') for k, ok in scan['baseline_identity_checks'].items()),
        '', '### PE 节区', '', '|节区|RVA|虚拟大小|文件偏移|原始大小|实扫范围大小|权限|',
        '|---|---:|---:|---:|---:|---:|---|',
    ]
    for s in info['sections']:
        rights = ''.join(flag if s[key] else '-' for key, flag in
                         [('readable', 'R'), ('writable', 'W'), ('executable', 'X')])
        safe = re.sub(r'[^a-zA-Z0-9_.$-]', '?', s['name'])
        columns = [hx(s[key]) for key in ('rva', 'virtual_size', 'raw_offset', 'raw_size', 'size')]
        lines.append('|'.join(['', safe, *columns, rights, '']))
    lines += ['', '### 定位结果', '',
              '源码表按时间戳和映像大小查询，键为 ' + addresses(scan['source_table_key']) +
              '。yaw 无源码固定地址。Issue 列始终指 26581806，地址不同本身不代表新版本失败。',
              '', '|目标|Issue #13|源码表|本次 RVA|原始命中|筛选后|静态状态|',
              '|---|---:|---:|---:|---:|---:|---|']
    for key, t in scan['targets'].items():
        lines.append(f"|{LABELS[key]}|{hx(t['issue_rva'])}|{hx(t['source_rva'])}|{hx(t['rva'])}|"
                     f"{t['match_count']}|{t['candidate_count']}|{t['status']}|")
    lines += ['', '### 定位证据', '']
    for key, t in scan['targets'].items():
        lines.append(f"- **{LABELS[key]}**　{t['reason']}")
        if t['candidate_count'] > 1:
            lines.append('  - 候选起点 ' + addresses(t['candidates']))
        if t['match_count'] and not t['candidate_count']:
            lines.append('  - 未通过筛选的原始命中 ' + addresses(t['hits']))
        if key == 'site':
            for call in t['linked_calls'] or t['calls']:
                lines.append(f"  - {hx(call['site'])} 的返回地址 {hx(call['return_rva'])}，"
                             f"调用目标 {hx(call['target'])}")
        if key == 'vtable':
            for link in t['links']:
                lines.append(f"  - 表首 {hx(link['vtable'])}，槽 241 位于 {hx(link['slot'])} → "
                             f"{hx(link['update'])}，相邻指针指向 {hx(link['before'])}、"
                             f"{hx(link['after'])}，表首 LEA 引用 {addresses(link['lea_rvas'])}")
        if key == 'actor':
            if 'issue_probe' in t:
                probe = t['issue_probe']
                lines.append('  - Issue 外推地址的 +0x19 指纹' +
                             ('命中' if probe['fingerprint_match'] else '未命中') +
                             ('，通过独立筛选。' if probe['survived_filters'] else '，未通过独立筛选。'))
            for e in t['evidence']:
                lines.append(f"  - 候选 {hx(e['start'])}，指纹 {hx(e['fingerprint'])}，"
                             f"后续 +0x220 读取 {hx(e['root_220_read'])}")
    lines += actor_comparison(scan['targets']['actor'])
    lines += ['', '### 结构体字段独立检查', '', '|模块|字段|沿用偏移|静态线索|状态|',
              '|---|---|---:|---|---|']
    for f in scan['field_checks']:
        lines.append(f"|{f['group']}|{f['field']}|{hx(f['offset'])}|{f['evidence']}|{f['status']}|")
    lines += ['', '### 人工或 Codex 复核', '', *['- ' + s for s in scan['review']], '']
    return lines


def markdown(report):
    ref = report['reference']
    lines = [
        '# AC8 兼容性分析 · ' + MODES[report['mode']], '',
        '> 只读静态扫描，未运行游戏。已确认仅指满足静态规则。actor 始终需要人工复核，禁止直接写回地址。', '',
        f"[Issue #13]({ref['issue']}) 的 actor 值为外推估计。{ref['note']}",
        f"命中总数不截断，每类最多展示 {report['sample_limit']} 条样例。完整机器码掩码见 JSON。", '',
    ]
    if 'diff' in report:
        lines += ['## 两个文件独立扫描的差异', '', '差值仅供复查，不用于推导地址。', '',
                  '|目标|旧 RVA|旧状态|新 RVA|新状态|差值|', '|---|---:|---|---:|---|---:|']
        for key, item in report['diff'].items():
            delta = item['delta']
            amount = '—' if delta is None else f'{delta:+#x}'
            lines.append(f"|{LABELS[key]}|{hx(item['old_rva'])}|{item['old_status']}|"
                         f"{hx(item['new_rva'])}|{item['new_status']}|{amount}|")
        lines.append('')
    lines += describe(report['current'], '当前文件')
    if 'previous' in report:
        lines += describe(report['previous'], '对照文件')
    lines += ['## 签名来源', '']
    for key, sig in report['signatures'].items():
        lines.append(f"- {LABELS[key]}　{sig['source']}，{sig['length']} 字节，固定 {sig['fixed']} 字节")
    lines += ['', '## 待离线实机验证', '', *['- ' + s for s in report['runtime_checks']], '']
    return '\n'.join(lines)


def archive(report, directory):
    directory = Path(directory)
    directory.mkdir(parents=True, exist_ok=True)
    stamp = datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%SZ')
    digest = report['current']['identity']['sha256'][:12]
    # Never replace a prior report, even for the same input in the same second.
    folder = Path(tempfile.mkdtemp(dir=directory, prefix=f"{stamp}-{report['mode']}-{digest}-"))
    (folder / 'report.json').write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n', 'utf-8')
    (folder / 'report.md').write_text(markdown(report), 'utf-8')
    return folder
