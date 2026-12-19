# AC8 Integrated Mod v2.6.0.0 — Community Maintained Edition

## 简体中文

**社区独立维护版 · Windows x64 · 目标运行库 UE4SS 4.0.0 · ACE COMBAT 8 Steam Build 27079173 · 仅限离线单人战役**

### 核心更新与修复

- **统一适配 UE4SS 4.0.0**：正式以官方 `RE-UE4SS v4.0.0` 作为唯一目标运行库（停止 3.0.1 独立版维护），升级原生桥接 `lua_bridge.h` 精确校验与只读导出/ABI 识别，并为 Lua 模块补充 `ModRef.OnUnload` 卸载清理。
- **彻底剥离第三方 MOD 管理器**：移除旧版「附加 Mod」界面与 `ue4ss-mods` 导入管理，避免干扰 `IoStoreLoaderMod`、粉刷匠行动、武装包等独立 MOD。第三方 MOD 继续按各自作者说明手动放入 `Game\Binaries\Win64\ue4ss\Mods\`。
- **精简安装与共享 UE4SS 生命周期**：取消嵌套 ZIP 与多入口版本，仅提供单一标准便携包 `AC8-Integrated-Mod-v2.6.0.0-Portable.zip`。首次「保存设置」自动检测并持久安装官方 `UE4SS 4.0.0`；若游戏目录已有兼容运行库（`4.0.0`、`3.0.1-1152` 或接口校验通过的版本）直接复用，不覆盖、不降级；兼容已有的 `steam_appid.txt`（`2288340`）；退出清理、停用与升级均保留共享 UE4SS 与第三方 MOD，并支持在无第三方 MOD 时通过 `Recover-Cleanup.ps1 -UninstallSharedRuntime` 安全卸载共享运行库。
- **完整保留成熟功能**：保留原版 CreeperUX GUI、WAR 13.8 / PEACE 2.0 鼠标飞控、F2 头瞄、F3 相机、自由视角、HUD、12 项导弹增强、自定义键位，以及 Steam Build 27079173 / 26581806 / 26002268 / 25201480 支持。

### 安装与升级步骤

- **首次安装**：
  1. 退出游戏，下载 `AC8-Integrated-Mod-v2.6.0.0-Portable.zip`（可对照 `.sha256` 校验），完整解压到游戏目录之外的新文件夹。
  2. 双击 `Prepare-Runtime.cmd` 下载并校验官方 `UE4SS 4.0.0`（离线可用 `Prepare-Runtime.ps1 -ArchivePath` 指定官方 ZIP）。
  3. 打开 `AC8 Integrated.exe`，确认路径与功能后点击 **「保存设置」**（自动安装或复用共享 UE4SS）。
  4. 点击 **「复制启动选项」** 粘贴到 Steam → AC8 → 属性 → 通用 → 启动选项，从 Steam 启动。
- **从旧版升级**：解压到全新目录，仅复制旧包的 `MouseAim-Settings.ini` 和 `Keybindings.ini`（如需保留配置），运行 `Prepare-Runtime.cmd`，打开新版 `AC8 Integrated.exe` 点击「保存设置」并替换 Steam 启动选项。共享 UE4SS 与第三方 MOD 原位保留。

### 注意事项与限制

- **仅限离线单人战役**，严禁用于在线或多人模式。
- 启动速度偏慢为已记录的待排查事项，不影响加载后的飞控功能。
- 如需恢复纯净原版/联机，请停用飞控、清空 Steam 启动选项、移除全部第三方 MOD 并独立卸载共享 UE4SS（确保 `Game\Binaries\Win64\` 无 `dwmapi.dll`）。

---

## English

**Community Maintained Edition · Windows x64 · Target Runtime UE4SS 4.0.0 · ACE COMBAT 8 Steam Build 27079173 · Offline single-player campaign only**

### Highlights & Fixes

- **Unified UE4SS 4.0.0 support**: Standardized on official `RE-UE4SS v4.0.0` as the single target runtime, upgraded native bridge verification (`lua_bridge.h`), and added `ModRef.OnUnload` cleanup hooks.
- **Removed third-party mod manager**: Stripped the legacy `ExtraMods` UI and `ue4ss-mods` staging so `IoStoreLoaderMod`, skin packs, and weapon mods are installed manually into `Game\Binaries\Win64\ue4ss\Mods\` without interference.
- **Streamlined packaging & shared UE4SS lifecycle**: Delivered as a single standard portable ZIP (`AC8-Integrated-Mod-v2.6.0.0-Portable.zip`). First-time **Save settings** provisions persistent official `UE4SS 4.0.0` when absent or reuses existing compatible UE4SS (`4.0.0`, `3.0.1-1152`, or export-verified builds) without overwriting or downgrading. Reuses pre-existing `steam_appid.txt` (`2288340`). Exit cleanup, disabling, and upgrades preserve shared UE4SS and third-party mods; explicit shared-runtime removal is available via `Recover-Cleanup.ps1 -UninstallSharedRuntime` when no third-party mods remain.
- **Mature features preserved**: Retains the CreeperUX GUI, WAR 13.8 / PEACE 2.0 mouse flight, F2 HMD, F3 camera, free look, HUD, 12 missile enhancement toggles, custom keybindings, and Steam Build 27079173 / 26581806 / 26002268 / 25201480 support.

### Installation & Upgrade

- **First-time install**: Extract `AC8-Integrated-Mod-v2.6.0.0-Portable.zip` into a fresh folder outside the game directory → run `Prepare-Runtime.cmd` once online (or `-ArchivePath` offline) → open `AC8 Integrated.exe`, confirm paths/features, click **保存设置** → paste the generated line into Steam Launch Options and launch from Steam.
- **Upgrading**: Extract into a fresh folder, copy only `MouseAim-Settings.ini` and `Keybindings.ini` if keeping old settings, run `Prepare-Runtime.cmd`, save in the new `AC8 Integrated.exe`, and replace the Steam launch option.

### Notes & Limitations

- Strictly for the **offline single-player campaign**; never use online or in multiplayer.
- Slower startup latency is tracked as a known follow-up investigation item.
- Remove all third-party mods and uninstall shared UE4SS (`dwmapi.dll`) before launching vanilla protected/online modes.

---

## 署名与许可 / Credits and Licenses

本项目由 Tenryu0 独立维护，与 CreeperUX 的官方发布无关。感谢原作者及社区贡献者。
Tenryu0 maintains this community edition independently of CreeperUX's official releases. Thanks to [CreeperUX](https://github.com/CreeperUX/AC8-Integrated-Mod/releases/tag/v2.5.3) for the original mod, [andyraptor007](https://github.com/CreeperUX/AC8-Integrated-Mod/issues/13) for Steam build compatibility data, and FletcherMiya, bakasayaka, and other contributors. OpenAI Codex and Antigravity assisted with implementation, automated testing, and documentation. MIT and third-party licenses are included in the package.
