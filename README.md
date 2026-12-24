# AC8 Integrated Mod v2.6.0.1 — 社区独立维护版

**Windows x64 · 目标运行库 UE4SS 4.0.0 · ACE COMBAT 8 Steam Build 27524536**　[English](README.en.md)

> **使用限制**：本项目仅限《ACE COMBAT 8》**离线单人战役**使用，严禁用于任何在线或多人模式（AC Online / ACOL）。本项目由 Tenryu0 独立维护，与原版作者 CreeperUX 的官方发布无关。

## 目录与使用分流

- [为什么移除内置 MOD 管理器？](#为什么移除内置-mod-管理器)
- [零、我应该看哪一节？](#零我应该看哪一节)
- [一、项目概况与支持版本](#一项目概况与支持版本)
- [二、首次安装（全新环境）](#二首次安装全新环境)
- [三、安装第三方 MOD（含路径树与实例）](#三安装第三方-mod含路径树与实例)
- [四、从 v2.5.x 迁移到 v2.6.x](#四从-v25x-迁移到-v26x)
- [五、从 v2.6.0.0 更新到 v2.6.0.1（最短流程）](#五从-v2600-更新到-v2601最短流程)
- [六、停用、卸载与恢复](#六停用卸载与恢复)
- [七、游戏内操作与功能](#七游戏内操作与功能)
- [八、常见问题与排错](#八常见问题与排错)
- [九、验证状态、署名与许可](#九验证状态署名与许可)

---

# 为什么移除内置 MOD 管理器？

从 v2.6.0.0 起，飞控启动器移除了内置第三方 MOD 管理器。**玩家仍可使用兼容的第三方 MOD。** 这项调整是为了让大家更方便地安装 MOD，也让今后更新飞控启动器少几步操作。

旧版允许玩家把第三方 MOD 放在启动器自己的目录里。更换启动器时，这些文件也得一并考虑。即使只想升级飞控，玩家也可能需要找回原来的 MOD、迁移文件，再检查一次配置。

新版将飞控与第三方 MOD 分开维护。玩家可以按各个 MOD 作者的说明安装和更新。例如，更新粉刷匠或武装包时，无需为此更换飞控启动器。反过来，更新飞控时，也应当保留已经独立安装的第三方 MOD。

如果你从 v2.5.x 升级，请先确认第三方 MOD 和个人设置存放在哪里。仍放在旧启动器目录里的文件，请按下方迁移教程处理完再删除旧目录。已使用 v2.6.0.0 的玩家可以直接查看小版本更新教程。游戏更新后，个别 MOD 仍可能需要各自适配。

### 你现在需要做什么（按当前环境对照）

- **首次安装（从未装过飞控）**：只需解压新版便携包 → 运行 `Prepare-Runtime.cmd` → 打开 `AC8 Integrated.exe` 点击 **「保存设置」**（会自动在游戏目录持久安装共享 `UE4SS 4.0.0`，或直接复用你已有的兼容 UE4SS）→ 复制 Steam 启动选项即可。直接看[第二节：首次安装](#二首次安装全新环境)。
- **正在使用 v2.5.x（旧版带「附加 Mod」管理器）**：请先备份旧启动器目录里的第三方 MOD（`ue4ss-mods`）和个人设置，完成旧会话清理，再将第三方 MOD 按作者说明手动放入游戏目录 `Game\Binaries\Win64\ue4ss\Mods\`。直接看[第四节：从 v2.5.x 迁移](#四从-v25x-迁移到-v26x)。
- **已经在使用 v2.6.0.0**：无需重装或搬迁任何第三方 MOD，也不必重装游戏目录中的共享 UE4SS；只需解压 v2.6.0.1 到新文件夹、按需复制两个 `.ini`、准备新包内运行库、保存并替换 Steam 启动选项。直接看[第五节：从 v2.6.0.0 更新](#五从-v2600-更新到-v2601最短流程)。

---

## 零、我应该看哪一节？

| 你的当前情况 | 应该先看哪一节 | 是否需要搬迁第三方 MOD |
| --- | --- | --- |
| 第一次安装本飞控 | [二、首次安装](#二首次安装全新环境) | 否；装完飞控后按[第三节](#三安装第三方-mod含路径树与实例)装第三方 MOD |
| 想同时装粉刷匠、武装包等 MOD | [三、安装第三方 MOD](#三安装第三方-mod含路径树与实例) | 按各 MOD 作者说明直接放入游戏目录 |
| 之前用过 **v2.5.x**（旧启动器） | [四、从 v2.5.x 迁移](#四从-v25x-迁移到-v26x) | **是**（仅旧启动器 `ue4ss-mods\` 里的 MOD 需迁出一次） |
| 已经在使用 **v2.6.0.0** | [五、从 v2.6.0.0 更新](#五从-v2600-更新到-v2601最短流程) | **否**（游戏目录内共享 UE4SS 与第三方 MOD 原位保留） |
| 想临时停用、只删飞控或恢复纯净原版 | [六、停用、卸载与恢复](#六停用卸载与恢复) | 按场景决定，切勿直接整删 `ue4ss\` |

---

## 一、项目概况与支持版本

本整合包基于 [CreeperUX 原版 v2.5.3](https://github.com/CreeperUX/AC8-Integrated-Mod/releases/tag/v2.5.3) 进行社区独立维护，提供完整的离线鼠标飞控及可选导弹增强功能：

- **支持的游戏版本**：主适配 2026 年 12 月 24 日更新的 Steam Build **27524536**（`AceCombat8.exe` SHA-256 `B44172256587EC1C297AE4984575483CF834CE06B716F1B36A64C5805E4B1634`），同时保留对 **27079173**、**26581806**、**26002268** 与 **25201480** 的 SHA-256 与原生地址支持；未知游戏版本仍会被拒绝启动，不会绕过校验。
- **目标运行库**：正式统一为官方 **[RE-UE4SS v4.0.0](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0)**；若游戏目录内已安装官方 `UE4SS 3.0.1-1152` 或导出接口匹配的兼容共享 UE4SS，则直接复用，绝不覆盖、不降级。
- **沿用自 v2.6.0.0 的架构**：无内置第三方 MOD 管理器、持久共享 UE4SS 生命周期、唯一标准便携发布包 `AC8-Integrated-Mod-v2.6.0.1-Portable.zip`。
- **核心功能**：WAR（默认，13.8）/ PEACE（2.0）双模式鼠标飞控、F2 头盔瞄准（HMD）、F3 原生/拉远机位切换、C 自由观察、混合/原生 HUD 与 `Alt+F7` 机头准星、自定义键位、可选飞行记录，以及 12 项可独立勾选的离线导弹增强（默认全部关闭）。GUI 顶部新增 **「帮助 / FAQ」** 按钮，可随时查看第三方 MOD 存放、更新与卸载要点。

---

## 二、首次安装（全新环境）

适用于**从未安装过本飞控**的玩家。每一步均对应最终发布包 `AC8-Integrated-Mod-v2.6.0.1-Portable.zip` 的真实文件与界面按钮。

### 第 1 步：下载并解压到游戏目录之外

1. 从 [GitHub Releases](https://github.com/Tenryu0/AC8-Integrated-Mod-Fix/releases) 下载 `AC8-Integrated-Mod-v2.6.0.1-Portable.zip`（可对照同名 `.sha256` 校验完整性）。
2. 将压缩包**完整解压到游戏目录之外的新文件夹**，例如 `D:\Mods\AC8-Integrated-Mod-v2.6.0.1-Portable\`。
   - **禁止**解压在 `<游戏根目录>` 内部（启动器会自动检测并报 `PACKAGE_LOCATION` 拒绝运行）。

### 第 2 步：准备官方 UE4SS 4.0.0 运行库（必须执行一次）

便携包不内置第三方二进制文件，首次解压后必须为包内 `payload/` 补齐并校验官方 `UE4SS 4.0.0`：

- **常规联网方式**：双击包根目录下的 `Prepare-Runtime.cmd`。脚本会从 [RE-UE4SS v4.0.0 官方发布页](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0) 自动下载 `UE4SS_v4.0.0.zip`（失败自动重试 3 次），校验 SHA-256 后提取 `dwmapi.dll` 与 `ue4ss\UE4SS.dll` 到包内 `payload\`。
- **离线备用方式**：若直连 GitHub 受阻，请手动下载与包内 `runtime-dependencies.json` 哈希一致的 `UE4SS_v4.0.0.zip`，在便携包目录打开 PowerShell 执行：
  ```powershell
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Prepare-Runtime.ps1 -ArchivePath "D:\Downloads\UE4SS_v4.0.0.zip"
  ```
- **系统运行库前提**：如启动时提示缺少 `VCRUNTIME140` 或 `MSVCP140`，请安装 [Microsoft Visual C++ x64 Redistributable](https://aka.ms/vs/17/release/vc_redist.x64.exe)。普通游玩**不需要**安装 Python 或 NumPy。

> **阶段 1 完成标志（下载与准备完成）**：命令行输出 `UE4SS 运行时准备完成。可打开 AC8 Integrated.exe 检查环境并保存设置。`（或 `UE4SS 运行时已齐全，校验通过。`）。此时尚未写入游戏目录，游戏也尚未配置完成。

### 第 3 步：打开 GUI、检查环境并保存设置（必须）

1. 双击包根目录下的 `AC8 Integrated.exe`（图形界面主入口）。
2. 打开后程序会自动扫描游戏路径与 `steam.exe`：
   - 若命中多个路径，下方下拉框会出现候选项，选择目标路径即可；
   - 若未自动命中，点击右侧 **「浏览…」** 手动选择（游戏路径选根目录、`Win64` 或 `AceCombat8.exe` 均可；Steam 路径选 `steam.exe`）。
3. 左侧 **「导弹增强 · 仅限离线单人」** 默认保持 **「仅鼠标飞控」**；如需调整可点击预设或单独勾选 12 项分项。如需修改自由观察/放大/手动接管键，点击右侧 **「键位设置」**。
4. 点击左侧主按钮 **「保存设置」**。此时工具会：
   - 校验便携包完整性和游戏 Build 版本；
   - 检查游戏目录 `Game\Binaries\Win64\` 的共享 UE4SS 状态：
     - **游戏目录原本没有 UE4SS**：自动将已校验的官方 `UE4SS 4.0.0` 持久安装到 `Game\Binaries\Win64\`，并写入归属记录 `ue4ss\ac8-shared-runtime.json`；
     - **游戏目录已有兼容 UE4SS**（官方 `4.0.0`、`3.0.1-1152` 或导出校验通过的版本）：直接复用，绝不覆盖、不降级；
     - **检测到残缺、混装或不兼容的 UE4SS**：拒绝覆盖并完整保留原文件，状态卡给出原因。
   - 生成专属的 Steam 启动选项命令行并显示在右侧文本框中。

### 第 4 步：配置 Steam 启动选项（必须）

1. 点击右侧 **「复制启动选项」**，将完整一行（格式如 `"D:\Mods\AC8-Integrated-Mod-v2.6.0.1-Portable\Start-AC8-From-Steam.cmd" %command%`）复制到剪贴板。
2. 打开 Steam → 右键 **ACE COMBAT 8** → **属性** → **通用** → 粘贴到 **启动选项**（确保整行包含引号与末尾的 `%command%`）。

> **阶段 2 完成标志（安装与配置完成）**：GUI 状态卡显示 **「设置已保存」**，游戏 `Game\Binaries\Win64\` 内已存在共享 `dwmapi.dll` 与 `ue4ss\UE4SS.dll`，且 Steam 启动选项已粘贴保存。此时尚未进入游戏，不代表游戏内已加载成功。

### 第 5 步：启动游戏并确认实际加载成功

1. 在 Steam 保持运行状态下，直接从 Steam 点击 **开始游戏**（或点击 GUI 的 **「从 Steam 启动」** / 运行 `Start.cmd`）。
2. 随后会弹出标题为 `AC8 Integrated` 的控制台窗口。**游戏运行期间请保持该控制台窗口打开**，不要手动叉掉。
3. 仅进入**离线单人战役**，在游戏选项中选择**专家操纵（Expert）**与**第三人称视角**。
4. 退出游戏后，等待启动控制台自动归档日志并清理本次飞控会话文件（`AC8MouseAim`、`AC8SourceInit`、`AC8SourceInit-owner.txt`）直至自动关闭。共享 UE4SS 与所有第三方 MOD 均保留在游戏目录中。

> **阶段 3 完成标志（实际加载成功）**：游戏内进入单人任务后鼠标移动出现圆环、`F4` 可切换 WAR/PEACE、`F1` 可弹出设置面板、`F7` / `Alt+F7` 可控 HUD 与准星；退出游戏后在包内最新 `sessions\<会话时间>\UE4SS.log` 中可见 `[AC8MouseAim] Loaded.`，且存在 `runtime-copy\Mods\AC8MouseAim\Scripts\mouse-aim-status.txt`。

### 成品包入口文件与脚本对照（按实际 ZIP 核实）

| 文件 | 实际调用与用途 | 是否必须手动执行 |
| --- | --- | --- |
| `Prepare-Runtime.cmd` | 调用 `Prepare-Runtime.ps1`，下载并 SHA-256 校验官方 `UE4SS 4.0.0` 到包内 `payload\` | **必须**（每个新解压包执行一次；升级时可用 `-InstallGameRoot` 本地复用） |
| `AC8 Integrated.exe` | 原生无黑框主程序，承载 `Launcher-GUI.ps1` 图形界面（定位、检查、保存、键位、帮助/FAQ、维护） | **必须**（主要操作入口；无 GUI 环境可用 `Setup.cmd` 替代） |
| `Start-GUI.cmd` | 通过 PowerShell 命令行拉起同一个 `Launcher-GUI.ps1` | **否**（`AC8 Integrated.exe` 的备用入口） |
| `Setup.cmd` | 调用 `Run-Console.ps1 -Action Setup`（控制台安装向导，等效 GUI 保存流程） | **否**（无 GUI 环境下的替代入口） |
| `Start.cmd` | 调用 `Run-Console.ps1 -Action Start`，校验设置后唤起 Steam 启动 | **否**（配好 Steam 启动选项后可直接从 Steam 启动） |
| `Start-AC8-From-Steam.cmd` | 由 Steam 启动选项自动调用的会话桥接脚本 | **否**（切勿手动双击） |
| `Choose-Features.cmd` | 控制台选择 12 项导弹增强预设/分项 | **否**（GUI 左侧已完整集成） |
| `Disable-Mod.cmd` / `Enable-Mod.cmd` | 调用 `Mod-Mode.ps1` 临时停用 / 恢复启用飞控离线模式 | 按需执行 |
| `Cleanup-Offline.cmd` / `Recover-Cleanup.cmd` | 异常中断后的会话清理 / 历史飞控残留备份并清理 | 仅异常时使用 |
| `Analyze-Latest.cmd` | 对已开启飞行记录（`flight_recording=1`）的最近会话执行可选 Python 分析 | 可选调试工具 |

---

## 三、安装第三方 MOD（含路径树与实例）

飞控启动器**不再导入、部署、修改或删除任何第三方 MOD**。所有第三方 MOD 均按各自原作者说明直接安装到游戏目录中，与飞控共享同一套持久 UE4SS 运行库。

### 四类常见第三方 MOD 的安装规则

1. **UE4SS Lua MOD**：将 MOD 文件夹放到 `Game\Binaries\Win64\ue4ss\Mods\<Mod名>\`，该文件夹下一层应直接包含 `Scripts\main.lua` 与空文件 `enabled.txt`（或在 `ue4ss\Mods\mods.txt` 中启用）。
2. **UE4SS 原生 C++ DLL MOD**：将 MOD 文件夹放到 `Game\Binaries\Win64\ue4ss\Mods\<Mod名>\`，该文件夹下一层应直接包含 `dlls\main.dll` 与 `enabled.txt`。
3. **`IoStoreLoaderMod` 本体**（原生 DLL MOD）：将下载包内的 `ue4ss` 合并到 `Game\Binaries\Win64\`，确保最终路径为 `Game\Binaries\Win64\ue4ss\Mods\IoStoreLoaderMod\dlls\main.dll` 且同级存在 `enabled.txt`（若 `mods.txt` 里有 `IoStoreLoaderMod : 0`，需改为 `1` 或删掉该行）。**全目录只能保留一份 `IoStoreLoaderMod` 加载器本体**，不要同时留存旧版同类加载器。
4. **由 `IoStoreLoaderMod` 加载的资源包**（`.utoc` + `.ucas`、独立 `*_P.pak`，或同名 `.pak`/`.utoc`/`.ucas` 三件套）：保持同一 MOD 的配套文件在同一个文件夹内，放到以下两处之一：
   - **推荐位置 A**：`Game\Binaries\Win64\ue4ss\Mods\IoStoreLoaderMod\<Mod专属子目录>\`
   - **备选位置 B**：`Game\Content\Paks\~mods\`（如不存在则手动新建 `~mods`）
   - 加载优先级：`IoStoreLoaderMod` 内按名称 A–Z 先加载，随后 `~mods` 内按 A–Z 加载；后加载者覆盖同路径资产。日志见 `IoStoreLoaderMod\AC8IoStoreLoader.log`。

### 相对游戏根目录的真实路径树

```text
<ACE COMBAT 8>/
├── Game/
│   ├── Binaries/
│   │   └── Win64/
│   │       ├── AceCombat8.exe
│   │       ├── dwmapi.dll                                           ← 共享 UE4SS 4.0.0（飞控首次保存自动安装或复用）
│   │       └── ue4ss/
│   │           ├── UE4SS.dll                                        ← 共享 UE4SS 4.0.0
│   │           ├── UE4SS-settings.ini
│   │           ├── ac8-shared-runtime.json                          ← 仅由本工具自动安装时生成的归属记录
│   │           └── Mods/
│   │               ├── mods.txt                                     ← 飞控绝不覆盖你手写的条目
│   │               ├── shared/UEHelpers/UEHelpers.lua
│   │               ├── IoStoreLoaderMod/                            ← [实例] IoStoreLoaderMod 1.3.1 本体（原生 DLL MOD）
│   │               │   ├── enabled.txt
│   │               │   ├── dlls/main.dll
│   │               │   ├── OperationPainter/                        ← [实例 1 资源部分] Operation Painter 的 *_P.utoc/.ucas
│   │               │   ├── AC8_Su30SM_Weapon_Overhaul_Fix3_HVAA_Su35Visual/   ← [实例 2] Better Su-30SM SP Weapons 三件套
│   │               │   │   ├── AC8_Su30SM_Weapon_Overhaul_Fix3_HVAA_Su35Visual.pak
│   │               │   │   ├── AC8_Su30SM_Weapon_Overhaul_Fix3_HVAA_Su35Visual.ucas
│   │               │   │   └── AC8_Su30SM_Weapon_Overhaul_Fix3_HVAA_Su35Visual.utoc
│   │               │   └── AC8_Delta_Wing_Armament_Overhaul_Gripen_Typhoon_Rafale_RC6/  ← [实例 3] 三角翼武装重做三件套
│   │               │       ├── AC8_Delta_Wing_Armament_Overhaul_Gripen_Typhoon_Rafale_RC6.pak
│   │               │       ├── AC8_Delta_Wing_Armament_Overhaul_Gripen_Typhoon_Rafale_RC6.ucas
│   │               │       └── AC8_Delta_Wing_Armament_Overhaul_Gripen_Typhoon_Rafale_RC6.utoc
│   │               └── OperationPainter/                            ← [实例 1 脚本部分] Operation Painter（UE4SS Lua MOD）
│   │                   ├── enabled.txt
│   │                   └── Scripts/main.lua
│   └── Content/
│       └── Paks/
│           └── ~mods/                                               ← IoStoreLoaderMod 也可读取此处资源包（后加载）
```

> 飞控自身模块 `AC8MouseAim` / `AC8SourceInit` 仅在游戏启动期间临时写入 `ue4ss\Mods\`，使用各自 `enabled.txt` 启用，游戏退出后自动归档并移除，平时不会滞留在 `Mods\` 中。

### 三个典型实例核对

1. **[Operation Painter（粉刷匠行动 v0.9.14）](https://github.com/Tenryu0/OperationPainter/releases/tag/v0.9.14)**（**UE4SS Lua + IoStore 资源混合型**）
   - 前置：共享 UE4SS + `IoStoreLoaderMod 1.3.1`。
   - 安装：先删除旧版 `OperationPainter` 的两处目录（保留 `IoStoreLoaderMod` 本体），将 `OperationPainter_0.9.14_Grouped.zip` 内的两个文件夹直接解压合并进 `Game\Binaries\Win64\ue4ss\Mods\`，落地形成 `ue4ss\Mods\OperationPainter\` 与 `ue4ss\Mods\IoStoreLoaderMod\OperationPainter\`。
2. **[Better Su-30SM SP Weapons（AC8 Su-30SM Weapon Overhaul v1.0.1 / Fix3）](https://github.com/Tenryu0/AC8-Su30SM-Weapon-Overhaul/releases/tag/v1.0.1)**（**纯 IoStore 资源包**）
   - 前置：共享 UE4SS + `IoStoreLoaderMod`。
   - 安装：解压发布 ZIP 后，**只把包含同名 `.pak`、`.ucas`、`.utoc` 的专属子文件夹**（如 `AC8_Su30SM_Weapon_Overhaul_Fix3_HVAA_Su35Visual\`）放入 `Game\Binaries\Win64\ue4ss\Mods\IoStoreLoaderMod\`。
   - 注意：Su-30SM 实验版、Fix B 购买桥接包与正式主包**互斥，严禁叠装**；切换或升级前必须先将旧子文件夹彻底移出。
3. **[三角翼武装重做（Delta Wing Armament Overhaul v1.0.0 / RC6）](https://github.com/Tenryu0/AC8-Delta-Wing-Armament-Overhaul/releases/tag/v1.0.0)**（**纯 IoStore 资源包**）
   - 前置：共享 UE4SS + `IoStoreLoaderMod`（实机验收环境观察到 1.3.1）。
   - 安装：将发布 ZIP 内的唯一文件夹 `AC8_Delta_Wing_Armament_Overhaul_Gripen_Typhoon_Rafale_RC6\` 直接放入 `Game\Binaries\Win64\ue4ss\Mods\IoStoreLoaderMod\`，**切勿多套一层**，并保持三个同名 `.pak`/`.utoc`/`.ucas` 文件在一起。
   - 注意：升级前先删除旧版合包或覆盖 Gripen E / Typhoon / Rafale M 的单机候选，不要叠装。

### 如何识别常见安装错误与冲突

- **目录多套一层**：
  - 对 UE4SS Lua / DLL MOD 最致命：例如出现 `ue4ss\Mods\OperationPainter\OperationPainter\Scripts\main.lua` 或 `ue4ss\Mods\IoStoreLoaderMod\IoStoreLoaderMod\dlls\main.dll`，UE4SS 无法识别该 MOD，直接静默不加载。正确层级必须是 `<Mod目录>` 下一层立即见到 `Scripts\` 或 `dlls\` 与 `enabled.txt`。
  - 对 `IoStoreLoaderMod` 内的资源包：虽然加载器本身支持递归查找子目录，但多套一层容易让人误判版本重复，建议统一只保留一层 `<Mod专属子目录>\`。
- **重复版本残留**：
  - 同一 MOD 的新旧两个文件夹同时留在 `IoStoreLoaderMod\` 或同时存在于 `IoStoreLoaderMod\` 与 `Paks\~mods\` 时，同名文件只会加载较新的一份，但不同文件名的旧包仍会被同时挂载。
  - 排查方法：打开 `IoStoreLoaderMod\AC8IoStoreLoader.log` 核对挂载清单；想临时留底的旧版本应移出游戏目录，或放进加载器明文忽略的 `backup` / `backups` / `old` / `disabled` 文件夹内。
- **同资产冲突**：
  - 两个不同名称的 MOD（例如两个都修改 Su-30SM 或台风武器数据表/挂架蓝图的包）即使文件夹名、`.pak` 名完全不同，内部指向的游戏资产路径仍然相同，必然产生覆盖冲突（后加载者胜出，或造成挂载与逻辑错位）。
  - 本工具**不承诺所有第三方 MOD 互相兼容**；若出现异常，请先单独只保留一个目标 MOD 排查，并留意游戏本体补丁（例如 Build 27524536 更新了 `pakchunk0/10/20`）是否需要第三方 MOD 作者单独跟进适配。

---

## 四、从 v2.5.x 迁移到 v2.6.x

适用于之前使用 **v2.5.3 / v2.5.4.1 / v2.5.4.2**（旧版带「附加 Mod」管理器或内置 `ue4ss-mods\` 目录）的玩家。

### 第 1 步：先备份，再停用并清理旧版（切勿直接删旧文件夹！）

1. 正常退出游戏，等待旧版启动控制台完成清理。
2. **先备份以下三类文件到安全位置**（如 `D:\Backup\AC8-v25x\`）：
   - 旧启动器内的第三方 MOD：`<旧包目录>\ue4ss-mods\`（及其中曾放过的 `IoStoreLoaderMod`、粉刷匠、武装包等）；
   - 你的个人飞控配置：`<旧包目录>\MouseAim-Settings.ini`、`<旧包目录>\Keybindings.ini`（以及作为参考的 `features.ini`）；
   - 历史清理备份与想留档的日志：`<旧包目录>\cleanup-backups\`、`<旧包目录>\sessions\`。
3. 若旧版有未完成会话或仍存在 `active-session.json`，在旧包目录双击运行 `Cleanup-Offline.cmd`（如仍有旧版飞控残留则运行 `Recover-Cleanup.cmd`），确认游戏 `Win64\` 内不再残留旧会话文件。

### 第 2 步：全新部署 v2.6.0.1 并继承个人配置

1. 将 `AC8-Integrated-Mod-v2.6.0.1-Portable.zip` 解压到**全新的独立文件夹**（例如 `D:\Mods\AC8-Integrated-Mod-v2.6.0.1-Portable\`），不要覆盖旧目录。
2. 仅将备份好的 `MouseAim-Settings.ini` 和 `Keybindings.ini` 复制到新包根目录。
   - **不要复制**旧版的 `sessions\`、`payload\`、`active-session.json`、`ue4ss-mods\` 或旧 DLL。
3. 在新包目录双击运行 `Prepare-Runtime.cmd` 下载并校验官方 `UE4SS 4.0.0`。
4. 打开新版 `AC8 Integrated.exe`，重新勾选你需要的导弹选项（默认仅鼠标飞控），点击 **「保存设置」**（在游戏目录自动建立持久共享 `UE4SS 4.0.0`），然后点击 **「复制启动选项」** 替换掉 Steam 中指向旧目录的启动选项。

### 第 3 步：手动迁移第三方 MOD 并确认完整

1. 按[第三节](#三安装第三方-mod含路径树与实例)的路径树，将先前备份的第三方 MOD 手动放入 `<游戏根目录>\Game\Binaries\Win64\ue4ss\Mods\`（如 `IoStoreLoaderMod` 与各资源包、`OperationPainter` 等）。
2. 打开新版 `AC8 Integrated.exe` 点击 **「检查环境」**，确认状态卡显示共享 UE4SS 兼容且列出了 `检测到受保护第三方 MOD：...`。
3. 从 Steam 启动离线单人战役，实测飞控与第三方 MOD 均正常生效、退出后清理正常完成。

### 第 4 步：确认无误后再清理旧启动器目录

**以下目录在确认迁移完成前绝对不能直接删除**：
- `<旧包目录>\ue4ss-mods\`（以及旧版移出的 `ue4ss-mods-removed\`）——里面可能存着你的第三方 MOD 原件；
- `<旧包目录>\cleanup-backups\` —— 若旧版尚未完成恢复，这里保存着清理前备份；
- `<旧包目录>\MouseAim-Settings.ini` 与 `Keybindings.ini` —— 未复制过去前不要删；
- `<游戏根目录>\Game\Binaries\Win64\ue4ss\` —— 共享运行库与所有第三方 MOD 所在地，绝不要整目录删除。

确认新版一切正常、第三方 MOD 完整保留且无遗漏文件后，方可安全删除旧版 v2.5.x 启动器文件夹。

---

## 五、从 v2.6.0.0 更新到 v2.6.0.1（最短流程）

适用于**已经在使用 v2.6.0.0 正式版**的玩家。共享 UE4SS 与所有第三方 MOD 均已在游戏目录独立就位，全程只需 4 步：

1. **退出游戏**：确认游戏完全关闭，旧版控制台已完成本次会话清理。
2. **解压新版并继承配置**：
   - 将 `AC8-Integrated-Mod-v2.6.0.1-Portable.zip` 解压到**新文件夹**（例如 `D:\Mods\AC8-Integrated-Mod-v2.6.0.1-Portable\`；先保留旧的 `v2.6.0.0` 目录供回退）。
   - 如需沿用旧版手感与键位，**仅复制**旧包根目录的 `MouseAim-Settings.ini` 和 `Keybindings.ini` 到新包根目录（可选同时查看旧 `features.ini` 以便在新 GUI 重新确认导弹勾选）。
3. **准备新包内的运行库校验副本（二选一，支持零下载本地复用）**：
   - **最快方式（免重复下载）**：若游戏目录已存在官方 `UE4SS 4.0.0`，在新包目录运行：
     ```powershell
     powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Prepare-Runtime.ps1 -InstallGameRoot "<你的AC8游戏根目录>"
     ```
     脚本会直接对游戏目录内官方 `UE4SS 4.0.0` 做 SHA-256 校验并本地复用到新包 `payload\`，无需联网。
   - **常规方式**：直接双击新包内的 `Prepare-Runtime.cmd`（或用 `-ArchivePath` 指定之前下好的官方 `UE4SS_v4.0.0.zip`）。
4. **保存设置并替换 Steam 启动选项**：
   - 双击新版 `AC8 Integrated.exe`，确认路径与导弹选项后点击 **「保存设置」**（状态卡会提示直接复用游戏目录内已有的兼容共享 UE4SS，不覆盖、不降级）。
   - 点击 **「复制启动选项」**，粘贴替换 Steam → AC8 → 属性 → 通用 → 启动选项中的旧目录路径。

### 哪些操作无需重复？如何确认第三方 MOD 仍在？

- **无需重复**：不需要重装游戏目录的共享 UE4SS；不需要重新安装、搬迁或启用任何第三方 MOD（`IoStoreLoaderMod`、粉刷匠、武装包等原位不动）。
- **确认第三方 MOD 仍在**：在新版 `AC8 Integrated.exe` 点击 **「检查环境」**，状态栏会明确列出 `检测到受保护第三方 MOD：IoStoreLoaderMod、OperationPainter...`；也可打开 `<游戏根目录>\Game\Binaries\Win64\ue4ss\Mods\` 目视确认所有目录与 `mods.txt` 完整无改动。
- **区分飞控更新与游戏补丁影响**：本次 v2.6.0.1 解决的是 Steam Build `27524536` 导致的飞控 `Game build mismatch` 与原生 Build 表适配；但游戏本体 12 月 24 日补丁同时更新了 `pakchunk0/10/20`，如果更新游戏后个别第三方涂装/武装 MOD 出现异常，属于该第三方 MOD 对新游戏资源的适配问题，而非飞控启动器改动所致。

---

## 六、停用、卸载与恢复

本工具严格区分三层文件归属：**飞控自身会话文件**、**共享 UE4SS 运行库**、**第三方独立 MOD**。请按需选择对应操作，**切勿盲目删除整个 `Game\Binaries\Win64\ue4ss\` 目录**。

### 四种场景操作步骤

1. **临时停用飞控（保留共享 UE4SS 与其他 MOD）**：
   - 退出游戏并等清理完成，双击 `Disable-Mod.cmd`（或点击 GUI **「停用 Mod／恢复原版启动」**）。此操作会写入 `mod-disabled.flag`，阻止飞控会话部署，同时**完整保留共享 UE4SS 与所有第三方 MOD**。
   - **重要说明**：只要游戏目录内仍保留共享 `dwmapi.dll`，若 Steam 启动选项仍挂载 `Start-AC8-From-Steam.cmd`，桥接脚本的 `CheckOriginal` 会**主动拒绝**将其认证为纯净原版启动（防止误带加载器进入联机）。若想仅停用飞控而以离线方式继续使用其他第三方 MOD，请清空 Steam 启动选项并改用你的离线启动方式；要恢复飞控双击 `Enable-Mod.cmd` 即可。
2. **只卸载飞控、保留共享 UE4SS 与其他第三方 MOD**：
   - 确认游戏已退出且无未完成会话（如有残留先跑 `Cleanup-Offline.cmd`）。
   - 清空 Steam → AC8 → 属性 → 通用 → 启动选项。
   - 留存需要的 `MouseAim-Settings.ini` / `Keybindings.ini` / 日志后，直接删除解压出的 `AC8-Integrated-Mod-v2.6.0.1-Portable` 文件夹即可。游戏目录内的共享 UE4SS 与第三方 MOD 丝毫不受影响。
3. **完整恢复纯净原版（进入多人联机 / 原版受保护启动前必做）**：
   - 第 1 步：退出游戏，停用飞控并清空 Steam 启动选项。
   - 第 2 步：按各自作者说明手动删除 `Game\Binaries\Win64\ue4ss\Mods\` 下所有第三方 MOD（以及 `Game\Content\Paks\~mods\` 内的第三方包）。
   - 第 3 步：移除共享 UE4SS：
     - 若共享 UE4SS 是由本工具首次自动安装的（存在 `ue4ss\ac8-shared-runtime.json`），可在便携目录运行：
       ```powershell
       powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Recover-Cleanup.ps1 -UninstallSharedRuntime -Interactive
       ```
       该命令会严格检查归属台账、核对 DLL 未被外部修改、确认 `ue4ss\Mods\` 中**没有任何第三方 MOD**，随后先备份到 `cleanup-backups\` 再安全移除本工具创建的共享 UE4SS 文件；若检测到第三方 MOD 或用户自装的 UE4SS，会拒绝删除并保留原文件。
     - 若共享 UE4SS 是你手动安装的，请手动核对并移走 `Game\Binaries\Win64\dwmapi.dll` 与 `ue4ss\` 目录。
   - 第 4 步：确认 `Game\Binaries\Win64\` 下已不存在 `dwmapi.dll` 与 `ue4ss\`，随后方可从 Steam 进行原版/联机启动。
4. **异常退出或崩溃后恢复**：
   - 若游戏或控制台异常中断，再次启动提示 `OLD_SESSION` 或 `LOADER_CONFLICT`：正常关闭游戏后，在便携包内双击 `Cleanup-Offline.cmd`；若 `active-session.json` 已丢失但仍有飞控目录残留，双击 `Recover-Cleanup.cmd`（或点击 GUI **「备份并清理」**）确认归属后先备份到 `cleanup-backups\` 再清理。
   - 恢复工具**只处理飞控自有会话文件**，绝不删除共享 UE4SS 或任何第三方 MOD。

### 各类操作的文件改动与保留对照表

| 操作类型 | 会改动 / 删除的文件 | 完整保留的文件 |
| --- | --- | --- |
| **正常退出自动清理** | 归档日志后移除 `Mods\AC8MouseAim`、`Mods\AC8SourceInit`、`AC8SourceInit-owner.txt`（以及本次新建的 `steam_appid.txt`） | 共享 UE4SS、`UE4SS.log`、已有 `steam_appid.txt`（`2288340`）、`mods.txt`、全部第三方 MOD |
| **临时停用 (`Disable-Mod.cmd`)** | 便携包内写入 `mod-disabled.flag`（若有未清理会话先完成飞控会话清理） | 共享 UE4SS、`mods.txt`、全部第三方 MOD、个人配置文件 |
| **异常恢复 (`Cleanup-Offline.cmd` / `Recover-Cleanup.cmd`)** | 备份并移除飞控自有残留与 `active-session.json` | 共享 UE4SS、`mods.txt`、全部第三方 MOD、游戏存档 |
| **只卸载飞控** | 玩家清空 Steam 启动选项并删除便携包文件夹 | 共享 UE4SS、`mods.txt`、全部第三方 MOD、游戏原版文件与存档 |
| **卸载共享 UE4SS (`-UninstallSharedRuntime`)** | **仅当无第三方 MOD 且通过归属核验时**：先备份再移除本工具安装的 `dwmapi.dll`、`UE4SS.dll`、`UE4SS-settings.ini`、`LICENSE`、`UEHelpers.lua`、`mods.txt`、`UE4SS.log`、`ac8-shared-runtime.json` | 备份保存在 `cleanup-backups\`；游戏本体与存档不动（若存在任何第三方 MOD 则直接拒绝删除） |

---

## 七、游戏内操作与功能

游戏内请选用**专家操纵（Expert）**与**第三人称视角**：

| 功能 | 按键 / 入口 | 说明 |
| --- | --- | --- |
| 飞控模式切换 | `F4` | 在 **WAR**（默认，13.8）与 **PEACE**（2.0）之间切换 |
| 鼠标飞控开关 / 回中 | `F8` / `F9` | 临时开关鼠标辅助 / 准星回中（`F8` 不是卸载） |
| 头盔瞄准（HMD） | `F2` | 每次启动默认关闭；开启后圆环加四角括号，辅助选目标（武器仍需正常锁定） |
| 机位切换 / 自由观察 | `F3` / 按住 `C` | 切换原生与拉远机位；按住 `C` 自由观察（可在 GUI「键位设置」中修改） |
| HUD / 机头参考准星 | `F7` / `Alt+F7` | 开关 HUD 显示 / 开关独立机头参考准星 |
| 面板 / 热重载配置 | `F1` / `F10` | 查看游戏内面板 / 重载本次运行副本的 `MouseAim-Settings.ini` |
| 灵敏度与持久配置 | `Ctrl+PgUp/PgDn/Home` 或 `MouseAim-Settings.ini` | 游戏内临时微调；持久修改请退出游戏后编辑 `MouseAim-Settings.ini` |
| 导弹增强（12 项） | GUI 左侧预设与复选框 | 默认「仅鼠标飞控」；可选「仅比例制导」「完整强化」或任意自定义组合，保存后下次启动生效 |

更多功能细节见：[头盔瞄准](docs/HELMET-SELECTION.md) · [机位与视角](docs/CAMERA-CONTEXT.md) · [自定义键位](docs/CUSTOM-KEYBINDINGS.md) · [游戏内设置](docs/IN-GAME-SETTINGS.md) · [已知限制](docs/LIMITATIONS.md)。

---

## 八、常见问题与排错

> 你也可以直接在图形界面右上角点击 **「帮助 / FAQ」** 查看精简版常见问答。

- **提示 `RUNTIME_REQUIRED`**：请先双击 `Prepare-Runtime.cmd`（或用 `Prepare-Runtime.ps1 -ArchivePath` / `-InstallGameRoot` 准备运行库）。
- **下载 UE4SS 失败**：`Prepare-Runtime.cmd` 默认重试 3 次；若仍受网络影响，请从 [RE-UE4SS v4.0.0](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0) 手动下载 `UE4SS_v4.0.0.zip`，再用 `-ArchivePath` 指定本地压缩包。
- **提示 `LOADER_CONFLICT`**：状态卡会打印具体冲突文件名。若上次游戏异常退出，运行 `Cleanup-Offline.cmd`；若提示 `dwmapi.dll` 或 `ue4ss/UE4SS.dll` 残缺/混装，请人工核对现有 UE4SS 来源，本工具拒绝盲目覆盖。
- **提示 `GAME_BUILD` 版本不匹配**：核对 Steam 客户端是否已更新到受支持的 Build（当前支持 `27524536`、`27079173`、`26581806`、`26002268`、`25201480`）。
- **启动速度偏慢**：已作为已知待查事项记录在 [已知限制](docs/LIMITATIONS.md)，加载完成后不影响局内飞控。
- **诊断与日志反馈**：退出游戏后日志归档在包内最新 `sessions\<会话>\` 中（`UE4SS.log`、`runtime-copy\Mods\AC8MouseAim\Scripts\mouse-aim-status.txt`、`Logs\MouseAim-*.log`），错误报告在 `diagnostics\`。分享反馈前请遮去个人路径，不要上传游戏存档或整个 `sessions` 文件夹。

---

## 九、验证状态、署名与许可

- **已验证范围（Build 27524536 静态核验 + 全量自动化隔离测试）**：
  - `AceCombat8.exe`（Steam Build `27524536`，SHA-256 `B44172256587EC1C297AE4984575483CF834CE06B716F1B36A64C5805E4B1634`，PE `0x6B25F8F8` / `0x2047F000`）只读二进制核验：Yaw 核心动态指纹唯一命中、F2 头瞄与 F3 相机签名/Vtable/`K2_GetActorLocation` 函数表项逐项匹配。
  - 原生 MSVC x64 编译与原生单测、外部运行库校验、首次持久共享安装、v2.5.x 与 v2.6.0.0 两条升级路线、本地复用与重复更新、`UE4SS 3.0.1-1152` 禁降级复用、第三方 MOD 共存与哈希守恒、停用保留共享 UE4SS、卸载保护与干净卸载、失败回滚、GUI 布局与帮助弹窗全量回归。
- **待实机验证项**：
  - Build `27524536` 下的真实游戏内加载与实飞体验（WAR / PEACE、F2、F3、自由视角、HUD、12 项导弹增强、多第三方 MOD 同场加载及正常退出清理）以维护者实机验收结论为准；静态核验与隔离测试不代表实机通关。
- **安全边界**：本项目严格限于离线单人战役，不提供任何反作弊绕过指导，亦不对在线兼容性或账号安全作任何保证。

### 署名与许可

本项目基于 [CreeperUX v2.5.3](https://github.com/CreeperUX/AC8-Integrated-Mod/releases/tag/v2.5.3) 开发，由 Tenryu0 独立维护，与原作者官方发布无关。感谢 [andyraptor007](https://github.com/CreeperUX/AC8-Integrated-Mod/issues/13) 提供的 Build 26581806 兼容数据，感谢 FletcherMiya、bakasayaka 等上游与社区贡献者；OpenAI Codex 与 Antigravity 协助了代码维护、自动化测试与文档编写。

许可信息见 [MIT 许可](LICENSE)、[第三方组件与署名](THIRD_PARTY_NOTICES.md) 与 [更新日志](CHANGELOG.md)。

## 许可范围

以提交 `3005fd05d153356e31d16f031a80203f175132e4` 为界，此后由 Tenryu0 新增且独立享有版权的原创内容适用 [MIT + NO CLAUDE (MITNC-1.0)](LICENSE-MITNC)。第 2 条排除 Anthropic 等指定主体，并保留独立用户为自身目的选择工具的权利。此前版本、上游代码、第三方贡献、游戏资源及其原有授权保持不变。
