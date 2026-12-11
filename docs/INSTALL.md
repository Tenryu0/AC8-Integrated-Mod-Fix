# 第二赛季便携版安装、诊断与卸载

适用于 **AC8 Integrated Mod v2.5.3-26581806-unofficial-r2**。使用 Windows x64 与 Steam，仅限离线单人战役。

## 安装

1. 关闭游戏，等待此前使用的 Mod 启动器完成清理。如果上一次启动异常中断，先在旧包运行 `Cleanup-Offline.cmd`。
2. 将完整便携 ZIP 解压到游戏目录外的一个新文件夹。旧包的设置如需迁移，只复制 `Keybindings.ini` 和 `MouseAim-Settings.ini` 到新包根目录，再在图形界面核对。
3. 双击 `Prepare-Runtime.cmd`，联网下载并校验固定版本的 RE-UE4SS 加载器。等待提示完成。之后正常离线游玩可复用已校验的运行库。
4. 双击 `AC8 Integrated.exe`。启动器会搜索 Steam 游戏库。找不到或发现多个安装位置时，选择实际游戏根目录和 `steam.exe`。也可运行 `Setup.cmd`，按提示输入游戏根目录、Win64 目录或 `AceCombat8.exe` 的完整路径。
5. 点击“保存设置”，把界面给出的一整行启动选项粘贴到 Steam → AC8 → 属性 → 通用 → 启动选项。移动便携目录后，重新保存并替换这一行。
6. Steam 打开时，从 Steam 游戏页或包内 `Start.cmd` 启动离线单人战役。退出游戏后等待控制台清理完成。

Windows 自带的 Windows PowerShell 5.1 用于启动器。若提示缺少 `VCRUNTIME140` 或 `MSVCP140`，可运行包内 `redist\VC_redist.x64.exe`（如有），或从微软安装 VC++ x64 运行时。普通游玩无需 Python 或编译工具。 [微软官方下载](https://aka.ms/vs/17/release/vc_redist.x64.exe)

若首次下载失败，可从 RE-UE4SS 官方下载与包内 `runtime-dependencies.json` 一致的固定版本 ZIP，再在便携目录中运行 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Prepare-Runtime.ps1 -ArchivePath "C:\实际路径\UE4SS.zip"`。 [RE-UE4SS 官方固定版本](https://github.com/UE4SS-RE/RE-UE4SS/releases/download/experimental/UE4SS_v3.0.1-1152-ge3ba1016.zip)

Mod 会先备份存档，随后将加载器和飞控临时部署到游戏目录，退出后按会话记录清理。调试日志和存档备份保存在包内 `sessions`。便携包从自身载荷部署，文件完整性检查失败时应重新解压同一版本的完整 ZIP。

## 停用与卸载

1. 正常退出游戏并等待清理。双击 `Disable-Mod.cmd` 或使用图形界面的停用入口。等待归属检查及清理成功。
2. 在 Steam 的 AC8 启动选项中删除本包生成的整行。此后用 Steam 的“开始游戏”进入原版游戏。
3. 如需彻底删除便携工具，保留所需的设置和诊断备份后，删除解压出的便携目录。
4. 清理提示有未完成会话时，先运行 `Cleanup-Offline.cmd`。如果会话已丢失且仍有已知残留，运行 `Recover-Cleanup.cmd` 核对归属。它会先备份再清理，遇到来源未知的文件会报错并保留。 [恢复工具说明](CLEANUP.md)

如果只是临时停用，可保留 Steam 启动选项。停用状态下桥接器检查完残留后执行 Steam 提供的原版命令。再次启用请使用 `Enable-Mod.cmd`。F8 只控制当前游戏中的鼠标飞控。

## 实机检查和日志

进入离线任务后，先确认鼠标指向、滚转/偏航键和松键后的鼠标接管。再测试 C 自由观察、F2 头瞄选目标和 F3 切换视角。用暂停、过场、检查点重生和返回机库测试恢复。游戏退出后，在包内最新的 `sessions\<会话>\` 查看日志。

| 日志 | 游戏运行时位置 | 退出后归档 |
| --- | --- | --- |
| UE4SS 启动与加载日志 | `Game\Binaries\Win64\ue4ss\UE4SS.log` | `<会话>\UE4SS.log` |
| 飞控当前状态 | `ue4ss\Mods\AC8MouseAim\Scripts\mouse-aim-status.txt` | `<会话>\runtime-copy\Mods\AC8MouseAim\Scripts\mouse-aim-status.txt` |
| 飞控历史日志 | `ue4ss\Mods\AC8MouseAim\Logs\MouseAim-*.log` | `<会话>\runtime-copy\Mods\AC8MouseAim\Logs\MouseAim-*.log` |

| 看到的日志 | 排查方向 |
| --- | --- |
| `GAME_BUILD` / `Game build mismatch` | 核对 Steam Build ID 及实际启动的 EXE 路径。可在 PowerShell 用 `Get-FileHash -Algorithm SHA256 -LiteralPath 'D:\实际路径\AceCombat8.exe'` 核对。 |
| `Payload hash verification failed` 或本地包校验失败 | 重新解压完整便携 ZIP 到新目录并更新 Steam 启动选项。 |
| `HMD ready` | F2 的原生钩子已注册。进任务验证候选目标、C 自由观察和关闭 F2 后的选择恢复。 |
| `HMD unavailable: selection signature mismatch` | F2 的入口、调用点或跳转目标不符，保留原版目标选择。保留日志里的完整后缀。 |
| `native camera post-update registered` | F3 已注册。进入可操纵状态才会尝试接管，日志中的 `POST-UPDATE ACTIVE` 表示它曾开始写入当前摄像机姿态。 |
| `native camera refused: actor fingerprint mismatch` 或 `vtable slot` | 原生相机未注册，分别优先核对 Actor 候选指纹或 Vtable 槽位。 |
| `native camera disabled: invalid live camera/aircraft data` | 原生相机拒绝当前样本并保留原生观察。记录括号内原因和出现时的任务状态。 |

`mouse-aim-status.txt` 可能只保留最新状态，启动时的拒绝原因请同时看 `MouseAim-*.log`。反馈请附版本、任务、机型、按键、复现步骤与相关日志片段，分享前遮去个人路径等信息。存档和整个 `sessions` 目录请留在本地。
