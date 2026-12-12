# AC8 游戏更新后的兼容性检查

在仓库根目录启动 `scan.bat`。也可以把单个游戏 EXE 拖放到它上面。菜单 1 用于验证已备份的 Build 26581806，菜单 2 单独扫描新版，菜单 3 比较两份 EXE。**没有更早版本的游戏也可以完成基准回归和新版扫描。**

扫描器只读取本地文件和仓库内的源码，不启动游戏、不连接 Steam 或 GitHub、不加载游戏模块、不改写地址。安装 Python 包需要包源，扫描本身可以断网。不要把游戏 EXE、游戏安装目录或含原始文件的压缩包提交、上传或放进云端同步目录。

## 第一次准备（Windows 10/11 x64）

1. 使用现有仓库。先在仓库根目录检查 `git status --short`。本地有修改时先妥善保留。需要更新时在 main 上运行 `git pull --ff-only origin main`。
2. 安装 64 位 Python 3.11 或更新版本，推荐 Python 3.13。以下 PowerShell 命令使用 PATH 中的 `python`，双击入口也使用它。若用虚拟环境，请先激活，再从该终端运行 `.\scan.bat`。无需安装 Visual Studio、GitHub CLI 或游戏运行库。
3. 安装扫描器独立依赖并运行合成样本测试。测试不读取游戏 EXE。

```powershell
python --version
python -c "import struct,sys; assert sys.version_info >= (3,11) and struct.calcsize('P') == 8"
python -m pip install -r tools/compatibility/requirements.txt
python -B -X utf8 -m unittest discover -s tests -p 'test_compatibility*.py' -v
```

依赖为 Capstone 5.0.9。PE 读取、SHA256 和匹配使用 Python 标准库。扫描时会将当前文件读入内存并解析函数表，需为大型 EXE 预留足够内存。两份文件按顺序分析。

## Windows 本地验收

关闭游戏，等待 Steam 完成更新或校验。不要在扫描过程中替换文件。将以下路径替换为自己的本地位置。可使用中文及空格，交互模式也可粘贴带双引号的路径。开始时只需要第一份备份。

```powershell
$base = 'D:\AC8 归档\AceCombat8_26581806.exe'
$out = 'D:\AC8 归档\扫描报告'
$before = (Get-FileHash -LiteralPath $base -Algorithm SHA256).Hash
(Get-Item -LiteralPath $base).Length
$before
python -B -X utf8 -m tools.compatibility --mode baseline "$base" --out "$out"
$code = $LASTEXITCODE
if ((Get-FileHash -LiteralPath $base -Algorithm SHA256).Hash -ne $before) { throw '输入文件在扫描期间变化，请检查备份' }
Write-Host "扫描退出码 $code"
```

1. 核对文件大小 **551534192** 字节，SHA256 应为 `388CF1CD0E9EF5C4ED3D447451C3E203DC3BF93AABB93E23948C1D5DF0AE608F`。PE TimeDateStamp 为 `0x6AF3D2BA`，SizeOfImage 为 `0x215F4000`，ImageBase 为 `0x140000000`。名称和时间戳不足以确认版本。
2. 打开终端打印的本次 `report.md` 和 `report.json`。无论身份是否匹配，合法 PE 都从实际字节定位。核对 `current.is_baseline`、各项原始命中数、关联证据及下表。检查 `current.targets.actor.issue_probe`，不要把历史估计当作扫描结果。
3. 将备份拖到 `scan.bat` 上选择 1 再扫一次。双击选择 2，手工输入同一备份路径。相同文件的 SHA256、各项命中和 RVA 应一致，报告保存在不同目录。退出不会触发构建或发布。
4. 只有一份 EXE 时也能用同一文件同时作为 `--old` 和当前文件测试模式 3。双方均定位的项目差值应为零，无法定位的项目差值为空。这只验证差异分析入口。

默认输出在已被 Git 忽略的 `dist/compatibility/`，也可指定仓库外本地归档目录。每次新建含 UTC 时间、模式、哈希前缀和随机后缀的子目录。报告不包含输入的完整路径。JSON 中的地址和差值为整数，Markdown 使用十六进制。JSON 的 `signatures` 保存源码数组名与匹配模式，`??` 表示通配字节。原始命中数全量统计，样例列表每类最多展示 24 项。

## Build 26581806 第二轮真实 EXE 基准结论

2026-12-12，维护者在 Windows 10 上用归档的 `AceCombat8_26581806.exe` 完成第二轮扫描。两份报告的版本身份、签名和结果一致，`diagnostics.rows` 覆盖全部 10 个 actor 候选。下列结果可用作后续更新的对照基准。

|目标|原始命中 → 筛选后|独立定位 RVA|静态结论|
|---|---:|---|---|
|主飞控 yaw|1 → 1|`0x04D2E420`|已确认|
|F2 select|1 → 1|`0x728E490`|已确认|
|F2 site|1 → 1|`0x7D6EDAC`|已确认，调用目标为 select|
|F3 vtable|1 → 1|`0xC9E94E0`|已确认，槽 241 指向 update|
|F3 update|4 → 1|`0x70BB590`|已确认，虚表关系排除了其他命中|
|F3 cache|1 → 1|`0x48F1170`|已确认|
|F3 actor|11,327 → 10|`null`|冲突，保留全部候选|

**`0x3FCD550` 是 Build 26581806 实际使用的 actor 兼容性参考地址。** 它来自 Issue #13 的外推，已用于 `native/src/native_camera.h` 的版本表。真实 EXE 中该地址的 `+0x19` 指纹命中，且通过独立候选筛选。源码沿用同一估计，不能算作第二份独立证据。注册时检查指纹，运行时另行读取 pawn 和 root。实机功能正常也不能证明该函数身份唯一。

- 四个候选在单条可能路径上覆盖了位置区间的 24 字节，其中两个还能将指纹处的 RCX 追溯到入口参数。
- 这两个候选为 `0x3FCD550`（121 字节）和 `0x7D239E0`（125 字节）。二者的前缀指令形态摘要相同，均在 `+0x23` 判空，随后在 `+0x25` 和 `+0x30` 读取相对指针的 `+0x220` 和 `+0x230`。没有观察到可区分它们的 update 或 cache 直接调用关系。
- 这两项只用于人工对照。扫描器仍保留 10 个候选、`actor.status=冲突`、`actor.rva=null` 和 `static_checks_passed=false`。本次基准的预期退出码为 **2**。本阶段到此收尾，无需继续第三轮身份分析。

## 下次 Steam 更新后，优先用归档基准做新旧对照

1. 保留原基准 EXE 和本机报告，勿用新版覆盖。退出游戏，等待 Steam 完成更新。在 `steamapps\appmanifest_2288340.acf` 记录当前安装的 buildid，并另存新版 EXE。未知哈希不能仅凭文件名或当前清单认定版本。
2. 首选 `scan.bat` 菜单 **3**。先输入新版 EXE，再输入归档的 `AceCombat8_26581806.exe` 作为旧版，最后指定仓库外的本地归档目录。也可以在仓库根目录执行以下 PowerShell 命令，先将路径改为实际位置。

```powershell
$base = 'D:\AC8 归档\AceCombat8_26581806.exe'
$new = 'D:\AC8 归档\新版\AceCombat8.exe'
$out = 'D:\AC8 归档\扫描报告'
$expected = '388CF1CD0E9EF5C4ED3D447451C3E203DC3BF93AABB93E23948C1D5DF0AE608F'
if ((Get-FileHash -LiteralPath $base -Algorithm SHA256 -ErrorAction Stop).Hash -ne $expected) {
    throw '旧版文件与 Build 26581806 不符，请检查归档路径'
}
if ((Get-FileHash -LiteralPath $new -Algorithm SHA256 -ErrorAction Stop).Hash -eq $expected) {
    throw '两份文件相同，请确认 Steam 已更新并检查新版路径'
}
python -B -X utf8 -m tools.compatibility --mode diff "$new" --old "$base" --out "$out"
$code = $LASTEXITCODE
if ($code -notin @(0, 2)) { throw "对照扫描未完成，退出码 $code" }
Write-Host "已生成对照报告，退出码 $code。请分别检查 previous 和 current。"
```

3. **先复核旧版。** 打开本次输出的 `report.json`。确认 `previous.is_baseline=true`，检查 `previous.targets` 能否复现上表。若基准出现额外差异，先检查文件、扫描器及源码签名版本。旧版 actor 的已知冲突就会让整个 diff 返回 2，不能仅据此判断新版是否回归。
4. **按功能匹配。** 同一套源码签名分别扫描两份文件。将 `current.targets` 与 `previous.targets` 逐项比较，先核对 yaw 的完整掩码命中、F2 调用点到入口的关系、F3 表首引用和槽 241 到 update 的关系，再核对 cache。查看原始命中数与筛选后的唯一性，不能用历史 RVA 差值补齐缺失结果。
5. **单独对照 actor。** 在两侧的 `targets.actor.diagnostics.rows` 中，以旧版实际使用的参考行及其相似候选为对照，人工比较新版各候选的前缀摘要、RCX 来源、判空、字段读取宽度与调用关系。摘要相同只表示局部形态相似。保留冲突和未确认字段，禁止按最近地址或旧版表项自动选定。任一侧无唯一 RVA 时，`diff.actor.delta` 为空。
6. 将新旧文件的 Build ID、SHA256、扫描器提交和复核结论在本机分开归档。仅在拿不到旧版备份时，才使用菜单 2 或 `python -B -X utf8 -m tools.compatibility --mode new "$new" --out "$out"` 单独扫描，并注明缺少双文件对照。

### 归档与提交边界

游戏 EXE 和原始扫描报告只保存在本地。推荐使用仓库外、未开启云同步的目录。仓库的 `.gitignore` 排除了默认 `dist/`、任意层级的 EXE 及扫描器生成的 `report.json`、`report.md`。不要强制添加、改名后提交或将它们打包进其他附件。提交前用 `git diff --cached --name-only` 检查暂存区，只提交源码、测试和必要的结论摘要。

### 如何判读

|退出码|含义|行动|
|---|---|---|
|0|静态规则通过，actor 有唯一、有函数边界支持的候选|继续人工核查。运行验证状态仍为 false|
|1|依赖、输入、PE、配置或写入出错|检查本次错误，勿误用旧报告|
|2|报告已生成，基准身份不符、证据不足、存在冲突或其他静态检查未通过|阅读复核列表和候选证据。差异模式下任一文件未通过都会返回 2|

**已确认**仅表示指定的静态签名和关系成立。**候选**有支持但仍有不足。**冲突**包括多解、关系矛盾及已知版本对照不一致。**失败**表示没有命中。没有唯一结果的 RVA 为 null。所有模式都保留 `runtime_verified=false`。新文件即使静态通过也不会加入支持列表。

### 七个目标与证据来源

参考 [andyraptor007 的 Issue #13](https://github.com/CreeperUX/AC8-Integrated-Mod/issues/13) 和仓库原生源码。下表列出 26581806 的参考值与独立检查方法。实际结果见上方第二轮基准结论。

|目标|参考 RVA|独立检查|
|---|---:|---|
|yaw|0x04D2E420|从 yaw_signature.h 读取 yawCode/yawMask，在所有可执行节的文件映射区间匹配。2323 字节中固定 2111、通配 212，必须全局唯一|
|F2 select|0x728E490|helmet_selection.h 中 21 字节 entry_bytes，要求有唯一的调用关系|
|F2 site|0x7D6EDAC|16 字节 caller 以 E8 结束。读取 site+16 的有符号小端 rel32，验证 site+0x14+rel32 等于 select|
|F3 vtable|0xC9E94E0|搜索只读非执行节中 8 字节对齐的 ImageBase+update 指针。由槽 241 反推表首，槽 0、240、242 必须指向可执行节，再核对 RIP 相对 LEA 对表首的引用|
|F3 update|0x70BB590|native_camera.h 的 update_bytes 与表槽联合筛选，缺少表首引用只能给候选|
|F3 cache|0x48F1170|唯一精确匹配 cache_bytes，核对返回 rcx+0x14A0 的 getter|
|F3 actor|0x3FCD550，当前版本实际使用的参考值|先全局匹配 actor_bytes，再检查函数内偏移、异常目录与指令边界。始终需要独立复核|

表首引用按 RIP 相对 LEA 模式查找。若命中在异常目录记录的函数起点后 4096 字节以内，还会从起点反汇编排除指令内部误匹配。缺少这种边界信息时，模式命中无法单独证明类型归属。

Issue 正文的 update/cache 签名长度写作 14/9，当前源码实际为 **15/8**。扫描器运行时读取源码，F2/F3 按原生校验逐字节匹配，只有 yaw 使用源码掩码。C++ 表按 PE 时间戳和映像大小查询，包含 25201480、26002268、26581806。yaw 的固定对照值仅来自 Issue。源码没有规定 update 必须直接调用 cache 或 actor，工具不会虚构这两条调用关系。

**actor 检查范围。** 短指纹出现在函数起点 +0x19。若有有效 x64 异常目录，起点必须等于对应 RUNTIME_FUNCTION 的 BeginAddress，整条指令必须落在记录内。从起点经 Capstone 顺序解码到该偏移，排除落在其他指令内部的字节。记录同一短窗口中直接读取 [rax+0x220] 的旁证。没有异常目录时只能得到弱候选。没有命中或多解时保留报告，人工核对边界、读取路径、调用者和反射结果，严禁按历史距离选最近值。[Tenryu0 的后续实测反馈](https://github.com/CreeperUX/AC8-Integrated-Mod/issues/13#issuecomment-7639540196) 说明 r2 三项功能曾正常运行，不能单独证明 actor 的语义。

### actor 多个候选时怎样复核

用同一份基准备份按前文命令重新执行 `--mode baseline`（或双击 `scan.bat` 选择 1），即可自动获得扩展诊断。旧 JSON 不包含指令及调用点，无法离线补算。全程只读，无需启动游戏或提供 EXE。

1. 在新 `report.md` 中找“F3 actor 候选对照”。核对文件 SHA256、其余六项的命中及调用关系，以及扩展检查数量。若仍有多个候选，保留“冲突”、空 RVA 及退出码 2。即使只有一项出现额外线索也不会自动放行。
2. 在 `report.json` 中查看 `current.targets.actor.diagnostics.rows`，对照每个起点的证据。对照模式的另一份结果在 `previous`。要让他人复核，只需提供这两份报告或对应的摘要及诊断字段，无需分享游戏二进制或内存转储。
3. 如需继续本机静态复核，优先记录那些有完整位置读取、相机直接调用或共同调用者的函数。查明调用者传入 RCX 的类型、被调函数如何使用此指针、结果由谁消费，必要时追踪寄存器溢出到栈、间接调用或被调辅助函数。记录有依据的函数名或反射对象名、路径和字段读写宽度。若无独立的函数身份依据，保留全部候选。

|诊断字段|如何理解|
|---|---|
|`end`、`function_size`、`shape_sha256`|x64 异常目录中的范围和前缀指令形态摘要。最多取 32 条顺序指令，忽略立即数与 RIP 相对地址。相同摘要可辅助寻找相似实现，不能证明类型或完整函数相同。|
|`linear_entry_rcx`|从函数入口顺序追踪到指纹时，RCX 能否回溯到入口参数。未知可能源于改写、调用或未建模的传递。即使可追踪也不能认定 RCX 一定是 pawn。|
|`null_branches`、`loads`|跟踪指纹读出的指针及其寄存器副本，记录判空和 MOV 类读取的地址、相对位移与宽度。LEA 可传递地址，不算读取。忽略栈中转，调用后清除 Windows x64 易失寄存器，不能解析的路径不补猜。|
|`position_bytes_on_one_path`|单条可能路径上，偏移 0x220 至 0x237 的最大字节覆盖数。分支不拼接，重复读取不累加。24 字节与相机代码复制三个 double 的宽度相符，仍不能证明数据类型或坐标语义。|
|`incoming`、`calls`、`camera_links`、`shared_callers`|E8 直接调用原始计数、从函数起点顺序解码核对的调用点、指纹后的出站调用、与 update/cache 的关联。共同调用者只比较已核对样例。调用前寄存器持有指针不等于函数一定使用该参数。未发现直接调用不能排除虚调用、尾调用或内联。|
|`stop_reasons`、`window_truncated`、`incoming.unverified`|每个候选的窗口上限为入口后 2048 字节、512 个状态。入站调用的单个解码前缀最多 8192 字节，所有目标合计最多 4 MiB。每类样例最多 24 项。缺少边界、超预算、无法顺序解码的字节命中均不计为已核对调用。|

原来的 `root_220_read` 只查函数开头 128 字节内指纹后连续的 RAX 直接读取，遇分支、调用或 RAX 改写就停止。空值不能证明没有后续访问。新诊断的 `position_span` 和 `direct_camera_edges` 仅列出值得人工复核的子集。现有相机代码仅在注册时检查 actor 指纹，运行时独立读取 pawn 和 root，因此这两个子集均不能作为强制排除条件。

## 适配与实机闭环

1. 先核对报告中的版本身份、节区、签名数量和证据。原始命中与筛选后数量不同，需要检查被排除的分支。F2 排查调用点与入口是否仍成对。F3 排查表首、邻槽和 update 的关联。工具只识别当前模式，编译器改变指令或表引用形式时可能无解。
2. 如有失败、冲突或字段位移变化，在本机复核反汇编与函数边界。可将脱敏报告交给 Codex 复查，无需上传 EXE。不要放宽掩码强求唯一命中，不要跳过现有 SHA256 和布局检查。若更新扫描规则，补充正反样本并重新运行旧基准。
3. 独立复核报告的字段清单。重点检查 `mouse_aim.cpp` 的输入上下文、`fe_runtime.h` 的 FE/state/R/P、头瞄组件的 owner、selected 和数组指针/数量，以及相机 root、位置、POV、FOV。指令中的位移不能单独证明结构体、对象所有者、数据类型或生命周期。
4. 在后续单独的适配任务中，仅对已有充分依据的项目人工更新版本身份和对应原生表项，并审查 `version.json`、安装与启动校验、原生签名及兼容性测试是否一致。对仍不确定的功能保持原有拒绝保护。扫描器没有写回或发布选项。
5. 按 [RELEASE.md](RELEASE.md) 本地重新编译并验证便携包，不使用发布模式。仅在离线单人任务中检查鼠标飞控、键盘接管和暂停恢复，核对 F2 的 HMD ready、HMD_SELECT 及实际目标切换。检查 F3 的注册、POST-UPDATE ACTIVE、视角恢复、过场、重生及 FOV。对照 `mouse-aim-status.txt` 与 `UE4SS.log` 中的拒绝原因。注册成功与实际功能正常要分别记录。
6. 将 Build ID、SHA256、扫描报告、源码提交、测试场景和实机结果分开归档。遇到问题先退出游戏并等会话清理，恢复上次已确认的配置，未经验证的组合不能标为支持。

## 常见问题

- 找不到 Python 或 Capstone 时，在同一终端运行 `python -m pip show capstone`，检查安装和执行是否使用同一解释器。
- 路径有空格时使用双引号。菜单中指定的相对路径以仓库根目录为准。归档目录建议选择本地非同步文件夹。
- 依赖文件置于 `tools/compatibility`。玩家便携包沿用现有文件白名单。不要将扫描器、测试、游戏 EXE 或本地报告加入该清单。
