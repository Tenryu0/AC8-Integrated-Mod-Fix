# 社区独立维护版安装、诊断与卸载

适用于 **AC8 Integrated Mod v2.5.4.2**。使用 Windows x64 与 Steam Build 27079173，保留 Build 26581806, 26002268 和 25201480 的识别。仅限离线单人战役。

## 安装

1. 关闭游戏，等待此前使用的 Mod 启动器完成清理。如果上一次启动异常中断，先在旧包运行 `Cleanup-Offline.cmd`。
2. 将完整便携 ZIP 解压到游戏目录外的一个新文件夹。旧包的设置如需迁移，只复制 `Keybindings.ini` 和 `MouseAim-Settings.ini` 到新包根目录，再在图形界面核对。
3. 双击 `Prepare-Runtime.cmd`，联网下载并校验固定版本的 RE-UE4SS 加载器。等待提示完成。之后正常离线游玩可复用已校验的运行库。
4. 双击 `AC8 Integrated.exe`。启动器会搜索 Steam 游戏库。找不到或发现多个安装位置时，选择实际游戏根目录和 `steam.exe`。也可运行 `Setup.cmd`，按提示输入游戏根目录、Win64 目录或 `AceCombat8.exe` 的完整路径。
5. 点击“保存设置”，把界面给出的一整行启动选项粘贴到 Steam → AC8 → 属性 → 通用 → 启动选项。移动便携目录后，重新保存并替换这一行。
6. Steam 打开时，从 Steam 游戏页或包内 `Start.cmd` 启动离线单人战役。退出游戏后等待控制台清理完成。

Windows 自带的 Windows PowerShell 5.1 用于启动器。若提示缺少 `VCRUNTIME140` 或 `MSVCP140`，从微软安装 VC++ x64 运行时。普通游玩无需 Python 或编译工具。 [微软官方下载](https://aka.ms/vs/17/release/vc_redist.x64.exe)

若首次下载失败，可从 RE-UE4SS 官方下载与包内 `runtime-dependencies.json` 一致的固定版本 ZIP，再在便携目录中运行 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Prepare-Runtime.ps1 -ArchivePath "C:\实际路径\UE4SS.zip"`。 [RE-UE4SS 官方固定版本](https://github.com/UE4SS-RE/RE-UE4SS/releases/download/experimental/UE4SS_v3.0.1-1152-ge3ba1016.zip)

Mod 会先备份存档，随后将加载器和飞控临时部署到游戏目录，退出后按会话记录清理。调试日志和存档备份保存在包内 `sessions`。便携包从自身载荷部署，文件完整性检查失败时应重新解压同一版本的完整 ZIP。

## 选择功能

退出游戏并等待清理完成。打开启动器，点击预设或勾选分项，再点击“保存设置”。也可以运行 `Choose-Features.cmd`。回车保留原选择，Q 取消。仅更改功能时沿用现有 Steam 启动选项。

| 预设 | 菜单 | `missile_mode` | 效果 |
| --- | --- | --- | --- |
| 仅鼠标飞控（默认） | 3 | `none` | 不部署导弹模块 |
| 仅比例制导 | 1 | `guidance` | 只启用原版比例制导，保留其余游戏参数和外观 |
| 完整强化 | 2 | `full` | 使用原版完整配置和 MSL 外观规则 |
| 自定义 | 4 | `custom` | 任意组合下列分项，菜单中用逗号分隔编号 |

| 启动器 | Option | INI |
| --- | --- | --- |
| 比例制导 | Guidance | `guidance` |
| 速度与加速 | Speed and acceleration | `speed` |
| 追踪与转向 | Tracking and turning | `handling` |
| 持续时间 | Lifetime | `lifetime` |
| 锁定范围与类型 | Lock range and type | `lock` |
| 选目标辅助 | Selection assist | `assist` |
| 云层影响 | Cloud effects | `cloud` |
| 直接伤害 | Direct damage | `damage` |
| 待发与齐射 | Ready count and salvo | `salvo` |
| 近炸设置 | Proximity effects | `proximity` |
| 范围效果 | Area effects | `blast` |
| MSL 外观 | MSL appearance | `visuals` |

`features.ini` 默认所有增强和附加 Mod 加载均关闭。下面的例子仅开启比例制导和 MSL 外观。每项沿用原版 v2.5.3 的固定值。只在自定义模式写入 `missile_options`，不要混用预设、重复分项或同时保留旧键 `missile_enhancement`。旧键 0 / 1 分别按仅飞控和完整强化读取。

```ini
missile_mode=custom
missile_options=guidance,visuals
extra_mods=0
```

通过[附加 Mod](EXTRA-MODS.md)导入可信 ZIP 或文件夹，确认列表后勾选“加载附加 Mod”并保存，或在菜单用 5 切换后选择模式。对应 `extra_mods=1`。取消勾选即可暂停加载全部附加 Mod，文件仍在本地。切换内置预设不会改变这个独立开关。

## 飞控与视角

游戏内选择专家操纵和第三人称。用 F4 切换 WAR / PEACE，F2 切换[头瞄](HELMET-SELECTION.md)，F3 切换[机位](CAMERA-CONTEXT.md)，按住 C 自由观察。F1 显示设置，F7 控制 HUD，Alt+F7 控制机头参考准星。F8 只切换鼠标飞控。F9 回中，F10 重读当次运行副本。

根目录 `MouseAim-Settings.ini` 保存灵敏度（默认 0.10）、机位、HUD 和飞控档位。持久修改请先退出游戏。启动器可保存[自定义键位](CUSTOM-KEYBINDINGS.md)和飞行记录开关，后者默认关，开启后约 10–15 MB/分钟。详见[游戏内设置](IN-GAME-SETTINGS.md)。

## 停用与卸载

1. 正常退出游戏并等待清理。双击 `Disable-Mod.cmd` 或使用图形界面的停用入口。等待归属检查及清理成功。
2. 在 Steam 的 AC8 启动选项中删除本包生成的整行。此后用 Steam 的“开始游戏”进入原版游戏。
3. 如需彻底删除便携工具，保留所需的设置和诊断备份后，删除解压出的便携目录。
4. 清理提示有未完成会话时，先运行 `Cleanup-Offline.cmd`。如果会话已丢失且仍有已知残留，运行 `Recover-Cleanup.cmd` 核对归属。它会先备份再清理，遇到来源未知的文件会报错并保留。 [恢复工具说明](CLEANUP.md)

如果只是临时停用，可保留 Steam 启动选项。停用状态下桥接器检查完残留后执行 Steam 提供的原版命令。再次启用请使用 `Enable-Mod.cmd`。F8 只控制当前游戏中的鼠标飞控。

## 诊断日志

进入离线任务后，先确认鼠标指向、滚转/偏航键和松键后的鼠标接管。再测试 C 自由观察、F2 头瞄选目标和 F3 切换视角。用暂停、过场、检查点重生和返回机库测试恢复。游戏退出后，在包内最新的 `sessions\<会话>\` 查看日志。

| 日志 | 游戏运行时位置 | 退出后归档 |
| --- | --- | --- |
| UE4SS 启动与加载日志 | `Game\Binaries\Win64\ue4ss\UE4SS.log` | `<会话>\UE4SS.log` |
| 飞控当前状态 | `ue4ss\Mods\AC8MouseAim\Scripts\mouse-aim-status.txt` | `<会话>\runtime-copy\Mods\AC8MouseAim\Scripts\mouse-aim-status.txt` |
| 飞控历史日志 | `ue4ss\Mods\AC8MouseAim\Logs\MouseAim-*.log` | `<会话>\runtime-copy\Mods\AC8MouseAim\Logs\MouseAim-*.log` |

| 看到的日志 | 排查方向 |
| --- | --- |
| `SOURCE_FAILED` | 导弹模块遇到数据不匹配或写入失败。改用仅飞控，保留 `UE4SS.log` 对应行，核对 Build 与附加 Mod。 |
| `[AC8MSLVisual]` | 对照外观加载日志。只有匹配规则的本机组件会替换外观。 |
| `GAME_BUILD` / `Game build mismatch` | 核对 Steam Build ID 及实际启动的 EXE 路径。可在 PowerShell 用 `Get-FileHash -Algorithm SHA256 -LiteralPath 'D:\实际路径\AceCombat8.exe'` 核对。 |
| `Payload hash verification failed` 或本地包校验失败 | 重新解压完整便携 ZIP 到新目录并更新 Steam 启动选项。 |
| `HMD ready` | F2 的原生钩子已注册。进任务验证候选目标、C 自由观察和关闭 F2 后的选择恢复。 |
| `HMD unavailable: selection signature mismatch` | F2 的入口、调用点或跳转目标不符，保留原版目标选择。保留日志里的完整后缀。 |
| `native camera post-update registered` | F3 已注册。进入可操纵状态才会尝试接管，日志中的 `POST-UPDATE ACTIVE` 表示它曾开始写入当前摄像机姿态。 |
| `native camera refused: actor fingerprint mismatch` 或 `vtable slot` | 原生相机未注册，分别优先核对 Actor 候选指纹或 Vtable 槽位。 |
| `native camera disabled: invalid live camera/aircraft data` | 原生相机拒绝当前样本并保留原生观察。记录括号内原因和出现时的任务状态。 |

`mouse-aim-status.txt` 可能只保留最新状态，启动时的拒绝原因请同时看 `MouseAim-*.log`。反馈请附版本、任务、机型、按键、复现步骤与相关日志片段，分享前遮去个人路径等信息。存档和整个 `sessions` 目录请留在本地。
