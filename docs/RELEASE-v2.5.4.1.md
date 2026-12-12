# AC8 Integrated Mod v2.5.4.1 — Community Maintained Edition

## 简体中文

**社区独立维护版 · Windows x64 · ACE COMBAT 8 Steam Build 26581806 · 仅限离线单人战役**

### 功能与修复

- 恢复原版 v2.5.3 的仅鼠标飞控、仅比例制导、完整强化三种预设。新包默认仅启用鼠标飞控。
- 新增 12 个独立开关，可组合比例制导、速度与加速、追踪与转向、持续时间、锁定范围与类型、选目标辅助、云层影响、直接伤害、待发与齐射、近炸设置、范围效果及 MSL 外观。使用原版数值，保存后下次启动生效。
- 恢复附加 UE4SS Mod 管理，可从 ZIP 或文件夹导入、启停或移至备份。加载附加 Mod 需要另行勾选，默认关闭。
- 修正便携版保存和启动时固定为仅飞控的问题。保留 WAR / PEACE、键盘接管、自由观察、F2 头瞄、F3 相机、HUD、键位和飞行记录设置。自动定位继续跳过失效盘符。
- MOD 版本改用独立四段编号，支持的 Steam Build 单独标注。

### 安装与注意事项

1. 退出游戏并等待旧会话清理。下载附件 `AC8-Integrated-Mod-v2.5.4.1-Portable.zip`，可用同名 `.sha256` 核对。完整解压到游戏目录外的新文件夹，避免覆盖旧包。
2. 首次联网运行 `Prepare-Runtime.cmd` 获取并校验 UE4SS。无需另外安装前置 Mod。
3. 打开 `AC8 Integrated.exe` 或运行 `Setup.cmd`，核对游戏和 Steam 路径，选择功能并保存。将生成的整行启动选项粘贴到 Steam 的游戏属性。
4. 从 Steam 启动，建议使用专家操纵与第三人称。退出后等待控制台清理完成。切换功能前先退出游戏。

禁止用于在线或多人游戏。仅加载可信的附加 Mod。遇到游戏版本或文件校验错误时请核对游戏版本，重新解压完整包。停用请运行 `Disable-Mod.cmd`，卸载时移除 Steam 启动选项。

## English

**Community Maintained Edition · Windows x64 · ACE COMBAT 8 Steam Build 26581806 · Offline single-player campaign only**

### Features and fixes

- Restores the three v2.5.3 presets. A fresh installation starts with mouse flight only. Guidance only and full enhancements are optional.
- Adds 12 independent options for guidance, speed and acceleration, tracking and turning, lifetime, lock range and type, selection assist, cloud effects, direct damage, ready count and salvo, proximity effects, area effects and MSL appearance. Each uses the original game-mod values. Changes take effect on the next launch.
- Restores management of additional UE4SS mods. Import ZIPs or folders, enable or disable mods, and move removed mods to a backup. The separate loading switch defaults to off.
- Fixes the portable launcher forcing mouse-only mode during save and launch. Keeps WAR / PEACE, keyboard takeover, free look, F2 HMD, F3 camera, HUD, keybindings and flight recording. Discovery continues to skip unavailable drives.
- The mod now uses its own four-part version number. The Steam build is listed separately.

### Installation and notes

1. Exit the game and wait for cleanup. Download `AC8-Integrated-Mod-v2.5.4.1-Portable.zip` and optionally verify it against the matching `.sha256`. Extract it into a new folder outside the game directory.
2. Run `Prepare-Runtime.cmd` once online to download and verify UE4SS. The included features need no other mods.
3. Run `AC8 Integrated.exe` or `Setup.cmd`. Check both paths, select features and save. Paste the entire generated line into the game's Steam Launch Options.
4. Launch through Steam. Expert controls and a third-person view are recommended. Wait for the console to finish cleanup after exit. Close the game before changing features.

Never use this package online or in multiplayer. Only load trusted add-ons. If validation fails, check the game build and extract a fresh copy. To disable, run `Disable-Mod.cmd`. Remove the Steam launch option when uninstalling.

## 署名与许可 / Credits and licenses

本项目由 Tenryu0 独立维护，与 CreeperUX 的官方发布无关。感谢原作者及社区贡献者。
Tenryu0 maintains this community edition independently of CreeperUX's official releases. Thanks to [CreeperUX](https://github.com/CreeperUX/AC8-Integrated-Mod/releases/tag/v2.5.3) for the original mod, [andyraptor007](https://github.com/CreeperUX/AC8-Integrated-Mod/issues/13) for the Steam build compatibility data, and FletcherMiya, bakasayaka and other contributors. MIT and third-party licenses are included in the package.
