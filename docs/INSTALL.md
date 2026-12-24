# AC8 Integrated Mod v2.6.0.1 安装、第三方 MOD、迁移、更新与卸载指南

适用于 **AC8 Integrated Mod v2.6.0.1**（目标运行库 **UE4SS 4.0.0**）。主适配 Windows x64 与 Steam Build **27524536**，同时兼容识别 Build **27079173**、**26581806**、**26002268** 与 **25201480**。**仅限离线单人战役**。[English](en/INSTALL.md)

## 目录（先选对你的章节）

- [为什么移除内置 MOD 管理器？](#为什么移除内置-mod-管理器)
- [一、首次安装（全新环境）](#一首次安装全新环境)
- [二、安装第三方 MOD（分类、路径树、实例与排冲突）](#二安装第三方-mod分类路径树实例与排冲突)
- [三、从 v2.5.x 迁移到 v2.6.x](#三从-v25x-迁移到-v26x)
- [四、从 v2.6.0.0 更新到 v2.6.0.1](#四从-v2600-更新到-v2601)
- [五、停用、卸载与恢复](#五停用卸载与恢复)
- [六、功能、键位与诊断日志](#六功能键位与诊断日志)

---

# 为什么移除内置 MOD 管理器？

从 v2.6.0.0 起，飞控启动器移除了内置第三方 MOD 管理器。**玩家仍可使用兼容的第三方 MOD。** 这项调整是为了让大家更方便地安装 MOD，也让今后更新飞控启动器少几步操作。

旧版允许玩家把第三方 MOD 放在启动器自己的目录里。更换启动器时，这些文件也得一并考虑。即使只想升级飞控，玩家也可能需要找回原来的 MOD、迁移文件，再检查一次配置。

新版将飞控与第三方 MOD 分开维护。玩家可以按各个 MOD 作者的说明安装和更新。例如，更新粉刷匠或武装包时，无需为此更换飞控启动器。反过来，更新飞控时，也应当保留已经独立安装的第三方 MOD。

如果你从 v2.5.x 升级，请先确认第三方 MOD 和个人设置存放在哪里。仍放在旧启动器目录里的文件，请按下方迁移教程处理完再删除旧目录。已使用 v2.6.0.0 的玩家可以直接查看小版本更新教程。游戏更新后，个别 MOD 仍可能需要各自适配。

**按当前情况直接跳转到对应章节**：
- 全新安装 → [第一节](#一首次安装全新环境)
- 想装第三方 MOD → [第二节](#二安装第三方-mod分类路径树实例与排冲突)
- 从 v2.5.x（旧版带「附加 Mod」）升级 → [第三节](#三从-v25x-迁移到-v26x)
- 已在用 v2.6.0.0，升级到 v2.6.0.1 → [第四节](#四从-v2600-更新到-v2601)

---

## 一、首次安装（全新环境）

1. **解压到游戏目录之外**：退出游戏，将 `AC8-Integrated-Mod-v2.6.0.1-Portable.zip` 完整解压到游戏目录之外的新文件夹（例如 `D:\Mods\AC8-Integrated-Mod-v2.6.0.1-Portable\`）。不要解压在游戏目录内部。
2. **准备官方 UE4SS 4.0.0（必须执行一次）**：
   - 双击 `Prepare-Runtime.cmd` 自动下载并 SHA-256 校验官方 `UE4SS 4.0.0` 到包内 `payload\`。
   - 若网络受限，可手动下载与 `runtime-dependencies.json` 哈希一致的 `UE4SS_v4.0.0.zip`，再执行：
     `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Prepare-Runtime.ps1 -ArchivePath "D:\Downloads\UE4SS_v4.0.0.zip"`
   - *完成标志（准备完成）*：命令行提示 `UE4SS 运行时准备完成`（此时尚未改动游戏目录）。
   - 如提示缺少 `VCRUNTIME140` / `MSVCP140`，请安装 [微软 VC++ x64 运行时](https://aka.ms/vs/17/release/vc_redist.x64.exe)。普通游玩不需要 Python 或 NumPy。
3. **打开 GUI 并保存设置（必须）**：
   - 双击 `AC8 Integrated.exe`（无 GUI 时可用备用入口 `Setup.cmd`；`Start-GUI.cmd` 仅为命令行拉起同一 GUI 的备用脚本）。
   - 核对自动定位的游戏目录与 `steam.exe`（多候选时从下拉框选择或点「浏览…」）。
   - 选择导弹选项（默认「仅鼠标飞控」），点击 **「保存设置」**。
   - 若游戏目录尚未安装 UE4SS，自动持久安装官方 `UE4SS 4.0.0` 并写入 `ue4ss\ac8-shared-runtime.json`；若已存在兼容版（`4.0.0`、`3.0.1-1152` 或导出校验通过的版本），直接复用，不覆盖、不降级；残缺或混装时拒绝覆盖并保留原文件。
4. **粘贴 Steam 启动选项（必须）**：
   - 点击 **「复制启动选项」**，粘贴整行到 `Steam → ACE COMBAT 8 → 属性 → 通用 → 启动选项`。
   - *完成标志（安装配置完成）*：状态卡显示 `设置已保存`，游戏 `Win64\` 已就位共享 UE4SS，且 Steam 启动选项已保存。
5. **启动并确认实际加载成功**：
   - Steam 运行状态下，从 Steam（或 `Start.cmd` / GUI「从 Steam 启动」）启动游戏；**不要手动双击 `Start-AC8-From-Steam.cmd`**。
   - 游戏运行期间保持 `AC8 Integrated` 控制台打开；仅进入离线单人战役，选用**专家操纵**与**第三人称视角**。
   - *完成标志（实际加载成功）*：任务内圆环与 `F4`/`F1`/`F7`/`Alt+F7` 正常生效，退出清理后最新 `sessions\<会话>\UE4SS.log` 含 `[AC8MouseAim] Loaded.` 且归档了 `mouse-aim-status.txt`。

---

## 二、安装第三方 MOD（分类、路径树、实例与排冲突）

本工具绝不接管、导入、改写 `mods.txt` 或删除第三方 MOD。四类 MOD 的标准放法如下：

1. **UE4SS Lua MOD**：`<游戏根目录>\Game\Binaries\Win64\ue4ss\Mods\<Mod名>\`（内含 `Scripts\main.lua` 与 `enabled.txt`）。
2. **UE4SS 原生 DLL MOD**：`<游戏根目录>\Game\Binaries\Win64\ue4ss\Mods\<Mod名>\`（内含 `dlls\main.dll` 与 `enabled.txt`）。
3. **`IoStoreLoaderMod` 本体**：合并到 `Game\Binaries\Win64\ue4ss\Mods\IoStoreLoaderMod\`（确认存在 `dlls\main.dll` 与 `enabled.txt`，且 `mods.txt` 中没有 `IoStoreLoaderMod : 0`；全目录只保留一份加载器本体）。
4. **由 `IoStoreLoaderMod` 加载的资源包**（`.utoc`/`.ucas`、`*_P.pak` 或同名三件套）：放入 `Game\Binaries\Win64\ue4ss\Mods\IoStoreLoaderMod\<Mod子目录>\`（推荐）或 `Game\Content\Paks\~mods\`。`IoStoreLoaderMod` 内 A–Z 先加载，`~mods` 内 A–Z 后加载，后加载者覆盖同资产。

### 标准路径树（相对 `<ACE COMBAT 8>\`）

```text
Game/Binaries/Win64/
├── AceCombat8.exe
├── dwmapi.dll                                                   ← 共享 UE4SS 4.0.0
└── ue4ss/
    ├── UE4SS.dll
    ├── UE4SS-settings.ini
    ├── ac8-shared-runtime.json                                  ← 本工具自动安装时生成
    └── Mods/
        ├── mods.txt                                             ← 飞控不改写
        ├── shared/UEHelpers/UEHelpers.lua
        ├── IoStoreLoaderMod/
        │   ├── enabled.txt
        │   ├── dlls/main.dll
        │   ├── OperationPainter/                                ← Operation Painter 的 *_P.utoc/.ucas
        │   ├── AC8_Su30SM_Weapon_Overhaul_Fix3_HVAA_Su35Visual/ ← Better Su-30SM SP Weapons 三件套
        │   └── AC8_Delta_Wing_Armament_Overhaul_Gripen_Typhoon_Rafale_RC6/ ← 三角翼武装重做三件套
        └── OperationPainter/                                    ← Operation Painter Lua 脚本
            ├── enabled.txt
            └── Scripts/main.lua
```

### 三个典型实例核对

- **Operation Painter（粉刷匠行动 v0.9.14）**：混合型（Lua + IoStore）。升级先删旧版两处 `OperationPainter` 目录（保留 `IoStoreLoaderMod` 本体），再将 `OperationPainter_0.9.14_Grouped.zip` 内的两个文件夹直接解压合并进 `ue4ss\Mods\`。
- **Better Su-30SM SP Weapons（AC8 Su-30SM Weapon Overhaul v1.0.1 / Fix3）**：纯 IoStore 资源包。只将含同名 `.pak`、`.ucas`、`.utoc` 的子文件夹放入 `IoStoreLoaderMod\`；切勿与实验版或 Fix B 购买桥接包叠装。
- **三角翼武装重做（Delta Wing Armament Overhaul v1.0.0 / RC6）**：纯 IoStore 资源包。将 `AC8_Delta_Wing_Armament_Overhaul_Gripen_Typhoon_Rafale_RC6\` 直接放入 `IoStoreLoaderMod\`，勿多套一层，升级前删旧版或单机候选。

### 常见错误与冲突识别

- **目录多套一层**：如 `Mods\OperationPainter\OperationPainter\Scripts\main.lua` 会导致 UE4SS 静默不加载；必须保证 `<Mod目录>` 下一层即见 `Scripts\` 或 `dlls\` 与 `enabled.txt`。
- **重复版本残留**：同时保留旧包与新包（或同时放在 `IoStoreLoaderMod\` 与 `Paks\~mods\`）会导致旧包继续被挂载。核对 `IoStoreLoaderMod\AC8IoStoreLoader.log`，旧备份请移出游戏目录或放入 `backup`/`backups`/`old`/`disabled`。
- **同资产冲突**：两个修改同一架飞机蓝图、挂架或武器表的 MOD 即使改名也会发生内部资产覆盖冲突。不承诺所有第三方 MOD 兼容；游戏更新（如 Build 27524536 更新 `pakchunk0/10/20`）后，个别第三方 MOD 需等待各自作者适配。

---

## 三、从 v2.5.x 迁移到 v2.6.x

1. **先备份**：退出游戏，将旧包内的 `ue4ss-mods\`（及 `ue4ss-mods-removed\`）、`MouseAim-Settings.ini`、`Keybindings.ini`、`features.ini` 和 `cleanup-backups\` 备份到安全目录。
2. **清理旧版会话**：若旧版存在未完成会话，在旧包目录运行 `Cleanup-Offline.cmd`（或 `Recover-Cleanup.cmd`）。
3. **全新目录部署 v2.6.0.1**：解压新版到新文件夹，仅复制 `MouseAim-Settings.ini` 与 `Keybindings.ini`（不要复制旧 `sessions`、`payload`、`active-session.json`、`ue4ss-mods`）；运行 `Prepare-Runtime.cmd`；打开新版 `AC8 Integrated.exe` 重选导弹项后点 **「保存设置」**，再复制新启动选项替换 Steam 旧设置。
4. **手动放回第三方 MOD 并核验**：按第二节将备份的第三方 MOD 放入 `Game\Binaries\Win64\ue4ss\Mods\`；在 GUI 点 **「检查环境」** 确认列出受保护第三方 MOD；进游戏实测无误。
5. **再删除旧启动器**：确认迁移成功前，**绝对不要直接删除**旧 `ue4ss-mods\`、未备份的 `.ini`、未结案的 `cleanup-backups\` 以及游戏目录里的 `Game\Binaries\Win64\ue4ss\`。

---

## 四、从 v2.6.0.0 更新到 v2.6.0.1

1. 退出游戏，确认旧版控制台完成清理。
2. 将 `AC8-Integrated-Mod-v2.6.0.1-Portable.zip` 解压到**新目录**（保留 v2.6.0.0 目录供回退），仅复制旧包根目录的 `MouseAim-Settings.ini` 和 `Keybindings.ini` 到新包根目录。
3. 准备新包运行库：
   - 若游戏目录已有官方 `UE4SS 4.0.0`，直接在新包目录运行 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Prepare-Runtime.ps1 -InstallGameRoot "<游戏根目录>"` 零下载本地校验复用；
   - 或双击 `Prepare-Runtime.cmd` / 用 `-ArchivePath` 指定本地官方 ZIP。
4. 打开新版 `AC8 Integrated.exe`，核对导弹选项后点 **「保存设置」**（直接复用已有共享 UE4SS），点击 **「复制启动选项」** 替换 Steam 旧路径。

- **无需重复**：不必重装共享 UE4SS，不必重装或搬迁任何第三方 MOD。
- **如何确认第三方 MOD 仍在**：GUI 点 **「检查环境」** 可直接看到 `检测到受保护第三方 MOD：...`，游戏目录内所有第三方 MOD 原样保留。
- **注意区分问题归属**：本次飞控更新适配了 Steam Build `27524536`；游戏本体补丁更新的资源文件（`pakchunk0/10/20`）若引起第三方 MOD 异常，请单独核对该 MOD 的适配状态。

---

## 五、停用、卸载与恢复

| 场景 | 操作步骤 | 改动 / 删除的内容 | 保留的内容 |
| --- | --- | --- | --- |
| **临时停用飞控** | 退出游戏后运行 `Disable-Mod.cmd`（恢复用 `Enable-Mod.cmd`） | 便携包内写入 `mod-disabled.flag`（注：保留 `dwmapi.dll` 时，Steam 桥接 `CheckOriginal` 会拒绝原版认证；若只玩其他离线 MOD 请清空 Steam 启动选项） | 共享 UE4SS、`mods.txt`、所有第三方 MOD、个人 `.ini` |
| **只卸载飞控（保留其他 MOD）** | 确认清理完成 → 清空 Steam 启动选项 → 删除便携包文件夹 | Steam 启动选项、飞控便携包 | 共享 UE4SS、`mods.txt`、所有第三方 MOD、游戏与存档 |
| **恢复纯净原版（联机前必做）** | 停用并清空 Steam 启动选项 → 手动删除所有第三方 MOD → 运行 `Recover-Cleanup.ps1 -UninstallSharedRuntime -Interactive`（或手动移除 `dwmapi.dll` 与 `ue4ss\`） | 经归属核验且无第三方 MOD 时备份并移除本工具安装的共享 UE4SS；确认 `Win64\` 无 `dwmapi.dll` 与 `ue4ss\` | 备份在 `cleanup-backups\`；游戏本体与存档不动 |
| **异常退出后恢复** | 关闭游戏后运行 `Cleanup-Offline.cmd` 或 `Recover-Cleanup.cmd`（GUI「备份并清理」） | 仅备份并清理飞控自有会话残留与 `active-session.json` | 共享 UE4SS、`mods.txt`、所有第三方 MOD、游戏与存档 |

---

## 六、功能、键位与诊断日志

- **导弹增强选择**：在 GUI 左侧选择预设（仅鼠标飞控 / 仅比例制导 / 完整强化）或 12 项自由勾选后点「保存设置」（命令行可用 `Choose-Features.cmd`），仅改功能无需重贴 Steam 启动选项。旧配置中的 `extra_mods` 会被安全忽略。
- **游戏内控制**：选择专家操纵和第三人称。`F4` 切换 WAR / PEACE，`F2` [头瞄](HELMET-SELECTION.md)，`F3` [机位](CAMERA-CONTEXT.md)，按住 `C` 自由观察，`F1` 面板，`F7` HUD，`Alt+F7` 机头参考准星，`F8` 开关鼠标飞控，`F9` 回中，`F10` 重载当次副本。详见[游戏内设置](IN-GAME-SETTINGS.md)与[自定义键位](CUSTOM-KEYBINDINGS.md)。
- **诊断日志**：归档在包内最新 `sessions\<会话>\`（`UE4SS.log`、`runtime-copy\Mods\AC8MouseAim\Scripts\mouse-aim-status.txt`、`Logs\MouseAim-*.log`），错误报告在 `diagnostics\`。分享前请遮去个人路径，勿上传存档或整包 `sessions`。
