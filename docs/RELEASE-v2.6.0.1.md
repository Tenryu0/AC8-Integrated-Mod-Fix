# AC8 Integrated Mod v2.6.0.1 — Community Maintained Edition

## 简体中文

**社区独立维护版 · Windows x64 · 目标运行库 UE4SS 4.0.0 · ACE COMBAT 8 Steam Build 27524536 · 仅限离线单人战役**

### 本次更新与修复（v2.6.0.1）

- **适配 12 月 24 日游戏更新（Steam Build 27524536）**：新增 `AceCombat8.exe`（Build `27524536`，PE `0x6B25F8F8` / `0x2047F000`）的版本识别及 F2 头瞄、F3 相机原生版本表记录；修复启动时因新 Build 触发的 `Game build mismatch` 报错。保留对 Build `27079173`、`26581806`、`26002268` 与 `25201480` 的支持，继续拒绝未知游戏版本，不绕过版本校验。主飞控动态特征、WAR 13.8 / PEACE 2.0 飞控参数、HUD、自定义键位、12 项导弹增强与 UE4SS 4.0.0 桥接逻辑保持不变。
- **GUI 帮助与 FAQ 入口**：在现有界面右上角新增 **「帮助 / FAQ」** 按钮（保持原有两列与状态卡布局不变），简明回答内置管理器去向、第三方 MOD 存放位置、小版本更新与卸载影响范围。
- **重写中英文安装与维护教程**：在安装教程之前新增独立一级章节解释自 v2.6.0.0 起移除内置 MOD 管理器的原因，按最终便携包真实文件结构重写首次安装、第三方 MOD 安装（含路径树与 Operation Painter、Better Su-30SM SP Weapons、三角翼武装重做实例）、从 v2.5.x 迁移、从 v2.6.0.0 更新以及停用/卸载/恢复步骤。

### 沿用自 v2.6.0.0 的管理方式

- **无内置第三方 MOD 管理器（自 v2.6.0.0 起）**：飞控与第三方 MOD 分开维护，玩家仍可按各自作者说明将兼容的第三方 MOD（如 `IoStoreLoaderMod`、Operation Painter、武装包等）直接安装到 `Game\Binaries\Win64\ue4ss\Mods\`。
- **持久共享 UE4SS 4.0.0（自 v2.6.0.0 起）**：唯一标准便携包 `AC8-Integrated-Mod-v2.6.0.1-Portable.zip`。首次「保存设置」在游戏目录无 UE4SS 时持久安装官方 `UE4SS 4.0.0`，已有兼容版本（`4.0.0`、`3.0.1-1152` 或导出校验通过的版本）时直接复用，不覆盖、不降级；退出清理、停用与更新均保留共享 UE4SS 与所有第三方 MOD。

### 安装与更新步骤

- **首次安装**：
  1. 退出游戏，下载 `AC8-Integrated-Mod-v2.6.0.1-Portable.zip`（可对照 `.sha256` 校验），完整解压到游戏目录之外的新文件夹。
  2. 双击 `Prepare-Runtime.cmd` 下载并校验官方 `UE4SS 4.0.0`（离线可用 `Prepare-Runtime.ps1 -ArchivePath` 指定官方 ZIP）。
  3. 打开 `AC8 Integrated.exe`，确认路径与功能（默认仅鼠标飞控）后点击 **「保存设置」**。
  4. 点击 **「复制启动选项」** 粘贴到 `Steam → ACE COMBAT 8 → 属性 → 通用 → 启动选项`，之后从 Steam 启动离线单人战役。
- **从 v2.6.0.0 更新（最短流程）**：
  1. 退出游戏，将 v2.6.0.1 解压到新文件夹（保留旧目录供回退），按需仅复制旧包的 `MouseAim-Settings.ini` 和 `Keybindings.ini`。
  2. 准备新包运行库：若游戏目录已有官方 `UE4SS 4.0.0`，可直接运行 `Prepare-Runtime.ps1 -InstallGameRoot "<游戏根目录>"` 本地零下载校验复用（或运行 `Prepare-Runtime.cmd`）。
  3. 打开新版 `AC8 Integrated.exe` 点击 **「保存设置」** 并替换 Steam 启动选项。共享 UE4SS 与所有第三方 MOD 原位保留，无需重装。
- **从 v2.5.x 迁移**：先备份旧启动器内的 `ue4ss-mods\` 与个人配置，完成旧版清理后再全新部署 v2.6.0.1 并手动放回第三方 MOD；详见包内 `docs/INSTALL.md`。

### 注意事项与限制

- **仅限离线单人战役**，严禁用于任何在线或多人模式（AC Online / ACOL）。
- 本项目不承诺所有第三方 MOD 互相兼容；游戏本体更新（如 Build `27524536` 更新了 `pakchunk0/10/20`）后，个别第三方 MOD 仍可能需要各自作者跟进适配。
- 启动速度偏慢仍为已记录的待查事项，不影响加载后的飞控表现。
- 恢复纯净原版或进入联机前，请停用飞控、清空 Steam 启动选项、移除全部第三方 MOD 并独立卸载共享 UE4SS（确认 `Game\Binaries\Win64\` 无 `dwmapi.dll` 与 `ue4ss\`）。

---

## English

**Community Maintained Edition · Windows x64 · Target Runtime UE4SS 4.0.0 · ACE COMBAT 8 Steam Build 27524536 · Offline single-player campaign only**

### What Changed in v2.6.0.1

- **Steam Build 27524536 support (December 24, 2026 update)**: Added `AceCombat8.exe` (Build `27524536`, PE `0x6B25F8F8` / `0x2047F000`) build recognition and native F2 HMD / F3 camera build-table entries to resolve the `Game build mismatch` refusal on the new patch. Support for Builds `27079173`, `26581806`, `26002268`, and `25201480` is preserved and unknown builds remain refused. Flight control algorithms (WAR 13.8 / PEACE 2.0), HUD, keybindings, 12 missile options, and UE4SS 4.0.0 bridge logic are unchanged.
- **GUI Help / FAQ dialog**: Added a **帮助 / FAQ** button to the existing GUI header (preserving the existing layout) answering where the mod manager went, where third-party mods belong, whether launcher updates require reinstalling mods, and what uninstalling flight control removes.
- **Rewritten bilingual documentation**: Added top-level Chinese and English sections explaining why the built-in mod manager was removed (since v2.6.0.0) and rewrote first-time setup, third-party mod installation (with real directory trees and Operation Painter, Better Su-30SM SP Weapons, and Delta Wing Armament Overhaul examples), v2.5.x migration, v2.6.0.0 updating, and disable/uninstall/recovery guides against the actual portable package.

### Mod Management Carried Forward Since v2.6.0.0

- **No built-in third-party mod manager (since v2.6.0.0)**: Flight control and third-party mods are maintained separately. Compatible third-party mods (`IoStoreLoaderMod`, Operation Painter, weapon packs, etc.) remain supported by installing them manually under `Game\Binaries\Win64\ue4ss\Mods\`.
- **Persistent shared UE4SS 4.0.0 (since v2.6.0.0)**: Distributed as one standard portable archive (`AC8-Integrated-Mod-v2.6.0.1-Portable.zip`). First-time **保存设置** installs official `UE4SS 4.0.0` when absent or reuses existing compatible UE4SS (`4.0.0`, `3.0.1-1152`, or export-verified builds) untouched; exit cleanup, disabling, and updates preserve shared UE4SS and all third-party mods.

### Installation & Updating

- **First-time install**: Extract `AC8-Integrated-Mod-v2.6.0.1-Portable.zip` outside the game folder → run `Prepare-Runtime.cmd` once online (or `-ArchivePath` offline) → open `AC8 Integrated.exe`, confirm paths/features, click **保存设置** → paste the generated Steam Launch Option into Steam and launch offline single-player.
- **Updating from v2.6.0.0**: Extract v2.6.0.1 into a fresh folder (keep v2.6.0.0 for rollback), copy only `MouseAim-Settings.ini` and `Keybindings.ini` if keeping custom settings, run `Prepare-Runtime.ps1 -InstallGameRoot "<GameRoot>"` (local reuse without re-downloading) or `Prepare-Runtime.cmd`, then click **保存设置** in the new `AC8 Integrated.exe` and replace the Steam Launch Option. Shared UE4SS and third-party mods stay intact.
- **Migrating from v2.5.x**: Back up `<old-launcher>\ue4ss-mods\` and personal settings before cleaning up the old launcher and installing third-party mods manually; see `docs/en/INSTALL.md`.

### Notes & Limitations

- Strictly for the **offline single-player campaign**; never use online or in multiplayer.
- Universal third-party mod compatibility is not guaranteed; individual mods may need updates after game patches (Build `27524536` also updated `pakchunk0/10/20`).
- Slower startup latency remains tracked as a known follow-up item.
- Before returning to vanilla protected/online play, disable flight control, clear Steam Launch Options, remove all third-party mods, and uninstall shared UE4SS so no `dwmapi.dll` or `ue4ss\` remains in `Game\Binaries\Win64\`.

---

## 署名与许可 / Credits and Licenses

本项目由 Tenryu0 独立维护，与原版作者 CreeperUX 的官方发布无关。感谢原作者及社区贡献者。
Tenryu0 maintains this community edition independently of CreeperUX's official releases. Thanks to [CreeperUX](https://github.com/CreeperUX/AC8-Integrated-Mod/releases/tag/v2.5.3) for the original mod, [andyraptor007](https://github.com/CreeperUX/AC8-Integrated-Mod/issues/13) for Steam build compatibility data, and FletcherMiya, bakasayaka, and other upstream and community contributors. OpenAI Codex and Antigravity assisted with implementation, automated testing, and documentation. MIT and third-party licenses are included in the package (`LICENSE` and `THIRD_PARTY_NOTICES.md`).
