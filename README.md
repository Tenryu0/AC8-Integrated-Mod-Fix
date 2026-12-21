# AC8 Integrated Mod v2.6.0.0 — 社区独立维护版

**Windows x64 · 目标运行库 UE4SS 4.0.0 · ACE COMBAT 8 Steam Build 27079173**　[English](README.en.md)

> **使用限制**：本项目仅限《ACE COMBAT 8》**离线单人战役**使用，严禁用于任何在线或多人模式（AC Online / ACOL）。本项目由 Tenryu0 独立维护，与原版作者 CreeperUX 的官方发布无关。

---

## 一、项目介绍

本整合包基于 [CreeperUX 原版 v2.5.3](https://github.com/CreeperUX/AC8-Integrated-Mod/releases/tag/v2.5.3) 进行社区维护与升级，提供完整的鼠标飞控及可选导弹增强功能：

- **核心功能**：WAR（默认）/ PEACE 双模式鼠标飞控、F2 头盔瞄准（HMD）、F3 原生/拉远机位切换、C 自由观察、混合/原生 HUD 与可开关机头准星、自定义键位、可选飞行诊断记录，以及 12 项可独立勾选的离线导弹增强（默认关闭）。
- **支持的游戏版本**：主适配 Steam Build **27079173**，同时按 SHA-256 兼容识别 **26581806**、**26002268** 和 **25201480**。
- **目标运行库**：正式统一为官方 **[RE-UE4SS v4.0.0](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0)**（同时兼容复用用户游戏目录中已安装的官方 `UE4SS 3.0.1-1152` 或导出接口匹配的兼容版本，不覆盖、不降级）。
- **v2.6.0.0 核心架构变更**：
  - 彻底剥离第三方 MOD 管理器（不再内置「附加 Mod」界面与 `ue4ss-mods` 导入逻辑）。
  - 改为**持久共享 UE4SS** 机制：飞控只负责自身模块（`AC8MouseAim`、`AC8SourceInit`），不再干扰 `IoStoreLoaderMod`、粉刷匠行动、武装包等第三方独立 MOD。
  - 取消双版本并行与嵌套 ZIP，仅提供唯一一套标准便携发布包 `AC8-Integrated-Mod-v2.6.0.0-Portable.zip`。

---

## 二、首次安装（唯一标准流程）

1. **下载并解压**：从 [GitHub Releases](https://github.com/Tenryu0/AC8-Integrated-Mod-Fix/releases) 下载 `AC8-Integrated-Mod-v2.6.0.0-Portable.zip`（可对照同名 `.sha256` 校验），**完整解压到游戏目录之外的新文件夹**（例如 `D:\Mods\AC8-Integrated-v2.6.0.0`）。
2. **准备官方 UE4SS 运行库（必须）**：双击包内 `Prepare-Runtime.cmd`，自动从官方 GitHub 下载并 SHA-256 校验 `UE4SS 4.0.0`（带失败自动重试）。
   - *离线备用*：若网络受阻，可手动下载 `runtime-dependencies.json` 中指定的 `UE4SS_v4.0.0.zip`，在包目录执行：
     `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Prepare-Runtime.ps1 -ArchivePath "D:\Downloads\UE4SS_v4.0.0.zip"`
   - 若提示缺少 `VCRUNTIME140` / `MSVCP140`，请安装 [Microsoft Visual C++ x64 Redistributable](https://aka.ms/vs/17/release/vc_redist.x64.exe)。普通游玩不需要 Python 或 NumPy。
3. **打开 GUI 并保存设置（必须）**：双击 `AC8 Integrated.exe`。
   - 启动器会自动定位游戏目录与 `steam.exe`；若未自动命中或存在多个库，点击「浏览…」手动选择。
   - 左侧可保持默认「仅鼠标飞控」，或按需勾选导弹增强分项；需要改键点击「键位设置」。
   - 点击 **「保存设置」**：工具会自动检查游戏 `Game\Binaries\Win64\` 目录——若尚未安装 UE4SS，则自动持久安装官方 `UE4SS 4.0.0` 并写入归属记录 `ue4ss\ac8-shared-runtime.json`；若已存在兼容版本，直接复用，不覆盖、不降级。
4. **配置 Steam 启动选项并启动（必须）**：点击 **「复制启动选项」**，粘贴整行到 `Steam → ACE COMBAT 8 → 属性 → 通用 → 启动选项`。随后从 Steam（或点击界面「从 Steam 启动」）启动游戏。退出游戏后请等待启动控制台自动清理本次飞控会话文件。

### 包内入口与备用工具对照

| 文件 | 用途 | 是否必须执行 |
| --- | --- | --- |
| `Prepare-Runtime.cmd` | 下载并校验官方 `UE4SS 4.0.0` 至便携包载荷 | **必须**（首次解压后执行一次） |
| `AC8 Integrated.exe` | 图形界面主入口（定位、检查、保存、复制启动选项、维护） | **必须**（主要操作入口） |
| `Setup.cmd` | 控制台版安装向导（无 GUI 环境下的替代入口） | 备用 |
| `Start.cmd` | 校验 Steam 启动选项并唤起 Steam 启动 | 备用（也可直接从 Steam 点开始） |
| `Choose-Features.cmd` | 控制台版导弹功能选择 | 备用（GUI 内已集成） |
| `Disable-Mod.cmd` / `Enable-Mod.cmd` | 临时停用 / 恢复启用飞控离线模式 | 按需使用 |
| `Cleanup-Offline.cmd` / `Recover-Cleanup.cmd` | 异常中断后的会话清理 / 历史残留恢复 | 仅异常时备用 |
| `Start-GUI.cmd` | 命令行方式拉起 GUI | 备用（通常直接双击 EXE） |
| `Analyze-Latest.cmd` | 对已开启飞行记录的最近会话做可选 Python 数据分析 | 可选调试工具 |

---

## 三、第三方 MOD 安装与共存

从 v2.6.0.0 起，**飞控不再负责导入、管理或加载任何第三方 MOD**。

- **安装目录**：所有第三方 UE4SS MOD（包括 `IoStoreLoaderMod`、粉刷匠行动、各类机体涂装与武装包等）请按各自作者的说明，直接手动安装到：
  `<游戏根目录>\Game\Binaries\Win64\ue4ss\Mods\`
- **公共前置依赖**：首次通过本工具「保存设置」后，游戏目录内已具备持久的共享 UE4SS 运行库（`dwmapi.dll`、`ue4ss\UE4SS.dll`、`UE4SS-settings.ini`、`Mods\shared\UEHelpers\UEHelpers.lua` 与 `Mods\mods.txt`），第三方 MOD 可直接共用。
- **共存保护机制**：
  - 飞控仅使用自身保留目录 `AC8MouseAim`、`AC8SourceInit`（通过各自 `enabled.txt` 启用），**绝不改写你手写的 `mods.txt`**。
  - 飞控启动、退出清理、版本升级、停用或恢复时，**绝不覆盖、迁移、备份或删除任何第三方 MOD 目录及其运行期生成的文件**。
  - 若游戏目录中原本已存在内容为 `2288340` 的 `steam_appid.txt`，飞控会直接复用并在退出后保留。

---

## 四、从旧版（v2.5.4.2 或旧候选）升级

1. 正常退出游戏并等待旧版启动器完成会话清理（若旧版曾异常中断，先在旧包目录运行 `Cleanup-Offline.cmd`）。
2. 将 `AC8-Integrated-Mod-v2.6.0.0-Portable.zip` 解压到**全新目录**（切勿直接覆盖旧目录）。
3. **保留个人设置**：如希望沿用旧版手感与键位，**仅复制旧目录根目录下的 `MouseAim-Settings.ini` 和 `Keybindings.ini`** 到新目录根目录（不要复制旧的 `sessions`、`payload` 或 `active-session.json`）。
4. 运行新目录的 `Prepare-Runtime.cmd`（若游戏目录已有官方 `UE4SS 4.0.0`，也可运行 `Prepare-Runtime.ps1 -InstallGameRoot "<游戏根目录>"` 本地校验复用，无需重复联网下载）。
5. 打开新版 `AC8 Integrated.exe`，确认路径与导弹选项后点击 **「保存设置」**，再点击 **「复制启动选项」** 替换 Steam 属性中的旧目录路径。
6. 原先手动安装在游戏目录内的共享 UE4SS 与所有第三方 MOD 均原位保留，无需重装或迁移。

---

## 五、停用与恢复原版

- **仅临时停用飞控（保留共享 UE4SS 与第三方 MOD）**：
  1. 正常退出游戏并等待清理完成。
  2. 点击 GUI「停用 Mod／恢复原版启动」或双击 `Disable-Mod.cmd`。
  3. 停用后不会删除共享 UE4SS 或影响第三方 MOD；再次启用飞控双击 `Enable-Mod.cmd` 即可。
- **恢复纯净原版状态（联机/原版受保护启动前必做）**：
  1. 先按上述步骤停用飞控，并清空 Steam → AC8 → 属性 → 启动选项。
  2. 移除所有第三方 MOD 后，按第六节独立卸载共享 UE4SS（确保 `Game\Binaries\Win64\` 下不存在 `dwmapi.dll` 与 `ue4ss\`）。
  - *注*：只要游戏目录内仍存在 `dwmapi.dll`，`Mod-Mode.ps1 -Action CheckOriginal` 会拒绝将其认证为纯净原版启动，请勿携带任何加载器进入在线模式。

---

## 六、完整卸载（明确归属边界）

| 归属分类 | 文件 / 目录 | 卸载方式 |
| --- | --- | --- |
| **飞控便携包** | 解压出的 `AC8-Integrated-Mod-v2.6.0.0-Portable` 整个文件夹 | 清空 Steam 启动选项后，留存所需配置/日志，直接删除该文件夹 |
| **飞控会话残留** | `ue4ss\Mods\AC8MouseAim`、`ue4ss\Mods\AC8SourceInit`、`ue4ss\AC8SourceInit-owner.txt` | 正常退出时自动清理；异常残留时运行 `Recover-Cleanup.cmd`（绝不触碰共享 UE4SS 与第三方 MOD） |
| **共享 UE4SS 运行库** | `dwmapi.dll`、`ue4ss\UE4SS.dll`、`UE4SS-settings.ini`、`Mods\shared\UEHelpers\`、`ue4ss\ac8-shared-runtime.json` | 若仍有第三方 MOD 使用，**应保留**；若确认不再使用任何第三方 MOD，执行下方独立卸载命令 |
| **第三方 MOD** | `IoStoreLoaderMod`、粉刷匠行动、武装包等 | 按各自原作者说明手动删除 |

**独立卸载共享 UE4SS 命令**（需先手动移除全部第三方 MOD）：
```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Recover-Cleanup.ps1 -UninstallSharedRuntime -Interactive
```
该命令仅在确认存在本工具归属台账（`ac8-shared-runtime.json`）、运行库 DLL 未被外部修改、且 `ue4ss\Mods\` 下无任何第三方 MOD 时，才会先备份再安全移除；否则拒绝删除并完整保留原文件。

---

## 七、功能使用说明

游戏内请选用**专家操纵（Expert）**与**第三人称视角**：

| 功能 | 按键 / 入口 | 说明 |
| --- | --- | --- |
| 飞控模式切换 | `F4` | 在 **WAR**（默认，精确还原 AC8 转动规律）与 **PEACE** 之间切换 |
| 鼠标飞控开关 / 回中 | `F8` / `F9` | 临时开关鼠标辅助 / 准星回中（`F8` 不是卸载） |
| 头盔瞄准（HMD） | `F2` | 每次启动默认关闭；开启后圆环加四角括号，辅助选目标（武器仍需正常锁定） |
| 机位切换 / 自由观察 | `F3` / 按住 `C` | 切换原生与拉远机位；按住 `C` 自由观察（可在键位设置中修改） |
| HUD / 机头参考准星 | `F7` / `Alt+F7` | 开关 HUD 显示 / 开关独立机头参考准星 |
| 面板 / 热重载配置 | `F1` / `F10` | 查看游戏内面板 / 重载本次运行的 `MouseAim-Settings.ini` |
| 灵敏度与持久配置 | `Ctrl+PgUp/PgDn/Home` 或 `MouseAim-Settings.ini` | 游戏内临时微调灵敏度；持久修改请退出游戏后编辑 `MouseAim-Settings.ini` |
| 导弹增强（12 项） | GUI 左侧预设与复选框 | 默认「仅鼠标飞控」；可选「仅比例制导」「完整强化」或任意自定义组合，保存后下次启动生效 |
| 自定义键位 | GUI「键位设置」 | 自定义自由观察、缩放与手动接管键，保存在 `Keybindings.ini` |

更多细节见：[安装与卸载](docs/INSTALL.md) · [游戏内设置](docs/IN-GAME-SETTINGS.md) · [按键参考](docs/KEYBINDINGS.md) · [自定义键位](docs/CUSTOM-KEYBINDINGS.md) · [头瞄说明](docs/HELMET-SELECTION.md) · [相机说明](docs/CAMERA-CONTEXT.md) · [已知限制](docs/LIMITATIONS.md)。

---

## 八、常见问题（FAQ）

1. **提示 `RUNTIME_REQUIRED`（运行库未准备）**：尚未运行 `Prepare-Runtime.cmd`。先双击运行一次，或用 `-ArchivePath` 指定手动下载的官方 `UE4SS_v4.0.0.zip`。
2. **下载官方 UE4SS 失败**：`Prepare-Runtime.cmd` 内置 3 次重试；若网络仍无法直连 GitHub，请用浏览器下载 [UE4SS_v4.0.0.zip](https://github.com/UE4SS-RE/RE-UE4SS/releases/download/v4.0.0/UE4SS_v4.0.0.zip) 并通过 `-ArchivePath` 离线校验安装。
3. **提示 `LOADER_CONFLICT` / 运行库冲突**：GUI 状态栏会列出具体冲突文件名。常见原因包括：上次运行异常中断（运行 `Cleanup-Offline.cmd`）、游戏目录存在残缺/混装的 `dwmapi.dll` 与 `UE4SS.dll`（本工具拒绝覆盖以保护环境，请先人工核对）。
4. **提示 `GAME_BUILD`（游戏版本不匹配）**：游戏已更新至未适配的 Steam Build，或选错了路径。请核对 `AceCombat8.exe` 的 SHA-256 与本版支持列表。
5. **自动定位未找到游戏路径**：点击「浏览…」手动选择游戏根目录、`Win64` 目录或 `AceCombat8.exe` 均可，工具会自动归一化为游戏根目录。
6. **启动耗时偏慢**：当前版本从启动到进入游戏阶段耗时可能偏慢，属于已记录的待排查事项，不影响飞控功能正常加载。
7. **启动异常与日志收集**：正常退出后日志归档在便携包 `sessions\<最新会话>\` 中（含 `UE4SS.log`、`runtime-copy\Mods\AC8MouseAim\Scripts\mouse-aim-status.txt` 与 `Logs\MouseAim-*.log`）。反馈问题时请按 `验收反馈模板.txt` 附上关键日志片段，**切勿上传存档或包含个人路径的整个 `sessions` 文件夹**。

---

## 九、安全与兼容性说明

- **已验证项**：
  - 全套隔离自动化验证通过（外部运行库校验、首次持久共享安装、版本升级离线复用、`UE4SS 3.0.1-1152` 兼容复用禁覆盖/禁降级、4,095 种导弹功能组合、第三方 MOD 共存保护、停用保留共享运行库、有第三方 MOD 时拒绝卸载共享运行库、移除第三方后干净卸载、残缺/混装/篡改 DLL 拒载、15 项 GUI 与 22 项清理回归测试）。
  - 支持的 `AceCombat8.exe` Build：`27079173`、`26581806`、`26002268`、`25201480`。
- **尚未完成完整实机验证项（如实说明）**：
  - `UE4SS 4.0.0` 下全部真实第三方 MOD（`IoStoreLoaderMod`、粉刷匠行动、武装包）组合加载顺序、长时间实飞及检查点恢复的完整实机验收仍需维护者与社区实机反馈补充。
  - 启动速度偏慢的根因尚未定位，已列为后续独立排查项。
- **合规边界**：本项目仅面向离线单人战役，不提供任何反作弊绕过指引，也不对在线模式的兼容性或账号安全作任何保证。

---

## 维护、署名与许可

以 [CreeperUX 原版 v2.5.3](https://github.com/CreeperUX/AC8-Integrated-Mod/releases/tag/v2.5.3) 为基础。感谢 [andyraptor007](https://github.com/CreeperUX/AC8-Integrated-Mod/issues/13) 提供 Build 26581806 兼容资料与实机记录，感谢 FletcherMiya、bakasayaka 及社区贡献者。Tenryu0 主导维护与验收，OpenAI Codex 与 Antigravity 辅助开发、自动化测试与文档整理。

[MIT 许可证](LICENSE) · [第三方组件与许可](THIRD_PARTY_NOTICES.md) · [改动记录](CHANGELOG.md)

## 许可范围

以提交 `3005fd05d153356e31d16f031a80203f175132e4` 为界，此后由 Tenryu0 新增且独立享有版权的原创内容适用 [MIT + NO CLAUDE (MITNC-1.0)](LICENSE-MITNC)。第 2 条排除 Anthropic 等指定主体，并保留独立用户为自身目的选择工具的权利。此前版本、上游代码、第三方贡献、游戏资源及其原有授权保持不变。
