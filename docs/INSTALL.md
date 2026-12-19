# 社区独立维护版安装、升级、共存与卸载

适用于 **AC8 Integrated Mod v2.6.0.0**（目标运行库 **UE4SS 4.0.0**）。使用 Windows x64 与 Steam Build 27079173，同时识别 Build 26581806、26002268 与 25201480。仅限离线单人战役。

## 一、首次安装

1. 关闭游戏；如果之前用过旧版启动器，等待其完成清理（异常中断时先在旧包运行 `Cleanup-Offline.cmd`）。
2. 将完整的 `AC8-Integrated-Mod-v2.6.0.0-Portable.zip` 解压到**游戏目录之外**的新文件夹（例如 `D:\Mods\AC8-Integrated-v2.6.0.0`）。
3. 双击包内 `Prepare-Runtime.cmd`，联网下载并 SHA-256 校验官方 `UE4SS 4.0.0`。
   - 若下载受阻，可手动从官方 GitHub 下载与 `runtime-dependencies.json` 一致的 `UE4SS_v4.0.0.zip`，再在包目录运行：
     `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Prepare-Runtime.ps1 -ArchivePath "D:\Downloads\UE4SS_v4.0.0.zip"`
4. 双击 `AC8 Integrated.exe`（或运行 `Setup.cmd`）：
   - 启动器会自动定位游戏目录和 `steam.exe`（未命中时点击「浏览…」手动选择）。
   - 选择所需功能（默认仅鼠标飞控），点击 **「保存设置」**。
   - **共享 UE4SS 自动处理**：游戏目录无 UE4SS 时，自动将已校验的官方 `UE4SS 4.0.0` 持久安装到 `Game\Binaries\Win64\` 并写入归属记录 `ue4ss\ac8-shared-runtime.json`；若游戏目录已有兼容版 UE4SS（如 `4.0.0`、`3.0.1-1152` 或接口校验通过的新版本），直接复用，不覆盖、不降级；遇到残缺或不兼容运行库时拒绝覆盖并保留原文件。
5. 点击 **「复制启动选项」**，粘贴整行到 Steam → AC8 → 属性 → 通用 → 启动选项。
6. Steam 打开时，从 Steam 或包内 `Start.cmd` 启动离线单人战役。退出游戏后等待控制台清理本次飞控会话文件（共享 UE4SS 与第三方 MOD 始终保留）。

> 如提示缺少 `VCRUNTIME140` 或 `MSVCP140`，请安装 [微软 VC++ x64 运行时](https://aka.ms/vs/17/release/vc_redist.x64.exe)。普通游玩无需 Python 或编译工具。

## 二、版本升级（从 v2.5.4.2 或旧候选升级）

1. 正常退出游戏并确认旧版无未完成会话（如有，先在旧包运行 `Cleanup-Offline.cmd`）。
2. 将新版 `AC8-Integrated-Mod-v2.6.0.0-Portable.zip` 解压到**全新目录**（不要覆盖旧目录）。
   - 如需迁移个人设置，仅从旧目录复制 `MouseAim-Settings.ini` 和 `Keybindings.ini` 到新目录根目录，不要复制旧的 `sessions` 或二进制文件。
3. 运行 `Prepare-Runtime.cmd`（若游戏目录已存在官方 `UE4SS 4.0.0`，也可运行 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Prepare-Runtime.ps1 -InstallGameRoot "游戏根目录"` 直接本地复用校验，无需重下）。
4. 打开新版 `AC8 Integrated.exe`，确认功能后点击 **「保存设置」**，点击 **「复制启动选项」** 替换 Steam 中原有的旧目录启动选项。
5. 游戏目录内原有的共享 UE4SS 与所有第三方 MOD 原位保留，无需重新安装或迁移。

## 三、文件归属与第三方 MOD 共存

| 归属分类 | 目录 / 文件 | 本工具的行为边界 |
| --- | --- | --- |
| **飞控自有文件** | `ue4ss\Mods\AC8MouseAim`、`ue4ss\Mods\AC8SourceInit`、`ue4ss\AC8SourceInit-owner.txt`、`steam_appid.txt` | 启动时按需写入（使用各自 `enabled.txt`，不改写现有 `mods.txt`），退出后自动归档清理 |
| **共享 UE4SS 运行库** | `dwmapi.dll`、`ue4ss\UE4SS.dll`、`UE4SS-settings.ini`、`LICENSE`、`Mods\shared\UEHelpers\UEHelpers.lua`、`Mods\mods.txt`、`ue4ss\ac8-shared-runtime.json` | 首次无运行库时持久安装，已有兼容版直接复用；飞控升级、退出、停用与常规清理均**绝不删除或覆盖** |
| **第三方独立 MOD** | `IoStoreLoaderMod`、粉刷匠行动、武装包及 `ue4ss\Mods\` 下其他任意目录 | 按原作者说明手动安装与管理；本工具**绝不导入、迁移、覆盖、备份或删除** |

## 四、选择功能

退出游戏并等待清理完成。打开 `AC8 Integrated.exe`，点击预设或勾选分项后点击「保存设置」（或运行 `Choose-Features.cmd`）。仅修改功能时无需更改 Steam 启动选项。

| 预设 | 菜单 | `missile_mode` | 效果 |
| --- | --- | --- | --- |
| 仅鼠标飞控（默认） | 3 | `none` | 不加载导弹模块 |
| 仅比例制导 | 1 | `guidance` | 仅启用原版比例制导，保留其余游戏参数和外观 |
| 完整强化 | 2 | `full` | 启用全部 12 项增强与 MSL 外观规则 |
| 自定义 | 4 | `custom` | 任意组合 12 项分项 |

`features.ini` 默认全部增强关闭；旧配置中的 `extra_mods` 项会被安全忽略。

## 五、飞控与视角

游戏内选择专家操纵和第三人称。`F4` 切换 WAR / PEACE，`F2` 切换[头瞄](HELMET-SELECTION.md)，`F3` 切换[机位](CAMERA-CONTEXT.md)，按住 `C` 自由观察。`F1` 显示设置，`F7` 控制 HUD，`Alt+F7` 控制机头参考准星，`F8` 临时开关鼠标飞控，`F9` 回中，`F10` 重读当次运行副本。详见[游戏内设置](IN-GAME-SETTINGS.md)与[自定义键位](CUSTOM-KEYBINDINGS.md)。

## 六、停用、清理与卸载

- **仅停用飞控（保留共享 UE4SS 与第三方 MOD）**：正常退出游戏后运行 `Disable-Mod.cmd`（或点界面「停用 Mod」）。此操作不删除共享 UE4SS，也不影响第三方 MOD；恢复启用运行 `Enable-Mod.cmd`。
- **异常中断清理**：若上次运行异常退出，运行 `Cleanup-Offline.cmd` 或 `Recover-Cleanup.cmd`（仅备份并清理飞控会话残留，绝不删共享 UE4SS 与第三方 MOD）。
- **完整卸载飞控便携包**：确认清理完成 → 清空 Steam 中 AC8 的启动选项 → 删除解压出的便携目录。
- **按需卸载共享 UE4SS（仅当不再使用任何第三方 MOD 时）**：
  1. 先按各自说明手动移除 `ue4ss\Mods\` 下所有第三方 MOD。
  2. 在便携目录运行：
     `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Recover-Cleanup.ps1 -UninstallSharedRuntime -Interactive`
  3. 仅当确认共享 UE4SS 由本工具安装（存在 `ac8-shared-runtime.json`）、DLL 未被外部改动且不存在任何第三方 MOD 时，才会先备份再安全移除；否则拒绝删除并保留原文件。
- **联机 / 原版受保护启动提醒**：只要游戏目录仍存在 `dwmapi.dll`，原版受保护启动检查会拒绝放行；进入多人联机前请确保共享 UE4SS 与所有第三方 MOD 均已完全移除。

## 七、诊断日志

退出游戏后日志归档在包内最新的 `sessions\<会话>\` 中（`UE4SS.log`、`runtime-copy\Mods\AC8MouseAim\Scripts\mouse-aim-status.txt` 与 `Logs\MouseAim-*.log`）。分享反馈前请遮去个人路径，不要上传存档或整个 `sessions` 目录。
