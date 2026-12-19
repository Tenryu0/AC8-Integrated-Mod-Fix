# Portable Installation, Upgrade, Coexistence, and Removal

[English home](../../README.en.md) · [中文](../INSTALL.md)

**AC8 Integrated Mod v2.6.0.0 · Community Maintained Edition · Windows x64 · UE4SS 4.0.0 · Steam Build 27079173**. Also recognizes Builds 26581806, 26002268, and 25201480 by SHA-256. Offline single-player campaign only.

## 1. First-time installation

1. Exit the game and let any older launcher finish cleanup (run `Cleanup-Offline.cmd` in the old package if an earlier session was interrupted).
2. Extract the entire `AC8-Integrated-Mod-v2.6.0.0-Portable.zip` into a fresh folder **outside** the game directory (for example, `D:\Mods\AC8-Integrated-v2.6.0.0`).
3. Run `Prepare-Runtime.cmd` once online to download and SHA-256 verify official `UE4SS 4.0.0`.
   - Offline fallback: obtain the official `UE4SS_v4.0.0.zip` listed in `runtime-dependencies.json` and run:
     `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Prepare-Runtime.ps1 -ArchivePath "D:\Downloads\UE4SS_v4.0.0.zip"`
   - If `VCRUNTIME140` or `MSVCP140` is missing, install the [Microsoft VC++ x64 runtime](https://aka.ms/vs/17/release/vc_redist.x64.exe).
4. Open `AC8 Integrated.exe` (or `Setup.cmd`), verify the game root and `steam.exe`, choose features (mouse flight only by default), and click **保存设置** (Save settings).
   - **Shared UE4SS handling**: If UE4SS is absent from `Game\Binaries\Win64`, official `UE4SS 4.0.0` is persistently installed with an ownership ledger (`ue4ss\ac8-shared-runtime.json`). If a compatible UE4SS (`4.0.0`, `3.0.1-1152`, or export-verified newer build) is already installed, it is reused without overwriting or downgrading. Partial or incompatible runtimes are refused and left untouched.
5. Click **复制启动选项** (Copy launch option) and paste the entire line into Steam → AC8 → Properties → General → Launch Options.
6. Launch from Steam or `Start.cmd`. Select Expert controls and third-person view. Leave the console open until flight-control session cleanup finishes after exit (shared UE4SS and third-party mods remain untouched).

## 2. Upgrading from v2.5.4.2 or an earlier candidate

1. Exit the game and verify no old session remains active.
2. Extract the new ZIP into a **fresh folder** (do not overwrite the old folder). To preserve custom controls, copy only `MouseAim-Settings.ini` and `Keybindings.ini`.
3. Run `Prepare-Runtime.cmd` (if official `UE4SS 4.0.0` is already in your game directory, you may run `Prepare-Runtime.ps1 -InstallGameRoot "<GameRoot>"` to verify and reuse it locally without re-downloading).
4. Open the new `AC8 Integrated.exe`, click **保存设置**, and replace the old Steam launch option with the new line.
5. Existing shared UE4SS and third-party mods stay in place with zero migration.

## 3. File ownership & third-party mod coexistence

| Ownership | Paths | Behavior |
| --- | --- | --- |
| **Flight-control files** | `ue4ss\Mods\AC8MouseAim`, `ue4ss\Mods\AC8SourceInit`, `ue4ss\AC8SourceInit-owner.txt`, `steam_appid.txt` | Staged per session using per-mod `enabled.txt` (never overwrites existing `mods.txt`), archived and removed on exit |
| **Shared UE4SS runtime** | `dwmapi.dll`, `ue4ss\UE4SS.dll`, `UE4SS-settings.ini`, `LICENSE`, `Mods\shared\UEHelpers\UEHelpers.lua`, `Mods\mods.txt`, `ue4ss\ac8-shared-runtime.json` | Persistently provisioned when absent, reused when compatible; preserved across exit, upgrade, disable, and standard recovery |
| **Third-party mods** | `IoStoreLoaderMod`, skin/weapon packs, and any other directory under `ue4ss\Mods\` | Installed and managed manually per each author's instructions; never imported, migrated, modified, backed up, or deleted |

## 4. Controls, disabling, and removal

- **In-game controls**: `F4` switches WAR / PEACE, `F2` toggles [HMD](HMD.md), `F3` toggles [camera](CAMERA.md), hold `C` for free look, `F1` panel, `F7` HUD, `Alt+F7` gun cross, `F8` mouse toggle, `F9` recenter, `F10` reload. See [keys](KEYBINDINGS.md).
- **Disable flight control only**: Run `Disable-Mod.cmd` after exit. Shared UE4SS and third-party mods stay untouched. Re-enable with `Enable-Mod.cmd`.
- **Remove portable package**: Run cleanup if interrupted, clear the Steam launch option, and delete the extracted portable folder.
- **Optional shared UE4SS removal** (only when you no longer use any third-party UE4SS mods): Remove all third-party mods first, then run:
  `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Recover-Cleanup.ps1 -UninstallSharedRuntime -Interactive`
  It verifies our ownership ledger (`ac8-shared-runtime.json`), confirms zero third-party mods remain, backs up, and removes only our provisioned shared runtime files.
- **Vanilla / online note**: Remove shared UE4SS (`dwmapi.dll`) and all third-party mods completely before launching vanilla protected/online modes.
