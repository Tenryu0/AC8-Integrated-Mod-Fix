# Portable installation and settings

[English home](../../README.en.md) · [中文](../INSTALL.md)

**AC8 Integrated Mod v2.5.4.2 · Community Maintained Edition · Windows x64 · Steam Build 27079173**. The launcher also recognizes builds 26581806, 26002268 and 25201480 by SHA256. Offline single-player only.

## Install or upgrade

1. Exit the game. Let the old launcher finish cleanup. Extract the entire portable ZIP into a fresh folder outside the game directory. To migrate controls, copy only `MouseAim-Settings.ini` and `Keybindings.ini`. Keep the old sessions and binaries separate.
2. Run `Prepare-Runtime.cmd` once online. It verifies the pinned official UE4SS archive and DLLs. If the download fails, obtain the archive listed in `runtime-dependencies.json` and run `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Prepare-Runtime.ps1 -ArchivePath "D:\Downloads\UE4SS.zip"`. If VCRUNTIME140 or MSVCP140 is missing, install the [Microsoft VC++ x64 runtime](https://aka.ms/vs/17/release/vc_redist.x64.exe). No manual installation of another mod is required.
3. Run `AC8 Integrated.exe` (or `Setup.cmd`). The Chinese launcher detects Steam libraries and skips missing drives. Use **浏览** (Browse) to correct the game location and `steam.exe`. Click **检查环境** (Check), select features and click **保存设置** (Save).
4. Click **复制启动选项** (Copy launch option). Paste the entire line into Steam → AC8 → Properties → General → Launch Options. Repeat after moving the folder or upgrading.
5. Start through Steam or `Start.cmd`. Select Expert controls and third-person view. Leave the console open for cleanup after exit.

## Feature selection

Close the game and wait for cleanup before making changes. Choose a preset or individual boxes and save. The console alternative is `Choose-Features.cmd`. Enter keeps the current selection, Q cancels. The next launch uses the saved settings.

| Launcher | Menu | `missile_mode` | Effect |
| --- | --- | --- | --- |
| 仅鼠标飞控 | 3 | `none` | Default. Omits the missile module entirely |
| 仅比例制导 | 1 | `guidance` | Only the upstream guidance option |
| 完整强化 | 2 | `full` | Full upstream settings and MSL visuals |
| 自定义 | 4 | `custom` | Select any combination below, using comma-separated numbers in the console |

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

For example, to enable guidance and MSL appearance only, use these lines in `features.ini`. Each option retains the upstream v2.5.3 values. Only custom mode accepts `missile_options`. Avoid duplicate entries. The legacy `missile_enhancement` values 0 and 1 select none and full respectively.

```ini
missile_mode=custom
missile_options=guidance,visuals
extra_mods=0
```

**附加 Mod** manages extra UE4SS mods from ZIPs or folders. Enable **加载附加 Mod** separately and save (menu 5 toggles `extra_mods`, then choose a preset or press Enter). Check every folder in `ue4ss-mods` before enabling this switch. Only use trusted mods compatible with the pinned UE4SS build. Disabled folders start with an underscore. Replaced and removed copies go to `ue4ss-mods-removed`. Do not install a second loader.

## Controls, troubleshooting and removal

- F1 shows the settings panel. F2 toggles [HMD](HMD.md), F3 changes [camera](CAMERA.md), F4 switches WAR / PEACE. Hold C for free look. F7 controls the HUD, Alt+F7 the reference cross, F8 mouse assistance and F9 recentering. F10 reloads the current session copy.
- Change sensitivity (default 0.10) for this session with Ctrl+Page Up / Down, or restore it with Ctrl+Home. Edit `MouseAim-Settings.ini` while the game is closed for persistent settings. Use **键位设置** to edit bindings and **保存飞行记录** for optional flight recording (off by default, about 10–15 MB per minute). See [keys](KEYBINDINGS.md).
- If the game build is rejected, check the selected executable. For a payload hash mismatch, extract a fresh complete ZIP and prepare the runtime again. For `SOURCE_FAILED`, select mouse flight only and check `UE4SS.log` in the latest session. Do not share entire sessions, saves or personal paths.
- After exit use `Disable-Mod.cmd` to return to normal Steam launch or `Enable-Mod.cmd` to restore offline mod mode. Remove the Steam launch option before deleting the package. If cleanup was interrupted, use `Cleanup-Offline.cmd` first. See [recovery](CLEANUP.md) and [limitations](LIMITATIONS.md).
