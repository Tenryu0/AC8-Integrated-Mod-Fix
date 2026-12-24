# AC8 Integrated Mod v2.6.0.1 — Installation, Third-Party Mods, Migration, Updating & Removal

[English home](../../README.en.md) · [中文](../INSTALL.md)

**AC8 Integrated Mod v2.6.0.1 · Community Maintained Edition · Windows x64 · UE4SS 4.0.0 · Steam Build 27524536**. Also recognizes Builds **27079173**, **26581806**, **26002268**, and **25201480** by SHA-256. **Offline single-player campaign only.**

## Contents (Pick Your Path First)

- [Why was the built-in MOD Manager removed?](#why-was-the-built-in-mod-manager-removed)
- [1. First-Time Installation](#1-first-time-installation)
- [2. Installing Third-Party Mods](#2-installing-third-party-mods)
- [3. Migrating from v2.5.x](#3-migrating-from-v25x)
- [4. Updating from v2.6.0.0 to v2.6.0.1](#4-updating-from-v2600-to-v2601)
- [5. Disabling, Uninstalling & Recovery](#5-disabling-uninstalling--recovery)
- [6. Controls, Features & Logs](#6-controls-features--logs)

---

# Why was the built-in MOD Manager removed?

Starting with v2.6.0.0, AC8 Integrated Mod no longer includes a third-party mod manager. **You can still use compatible third-party mods.** The change was designed to make installing mods and updating the flight control launcher easier.

In earlier releases, players who kept mods in the launcher’s own folders had to account for those files whenever they replaced the launcher. A routine update could mean locating mod folders, moving files and checking settings again.

The goal is to let you install each mod using its author’s instructions and update it independently. For example, you should be able to update a skin or weapon pack without replacing the flight control launcher. Likewise, updating the launcher should leave independently installed mods in place.

If you are upgrading from v2.5.x, check where your mods and personal settings are stored before removing the old launcher. Follow the migration guide below for anything still inside its folder. If you already use v2.6.0.0, follow the shorter update guide. Individual mods may still need updates after a game patch.

**Jump directly to your section**:
- Clean first-time install → [Section 1](#1-first-time-installation)
- Installing third-party mods → [Section 2](#2-installing-third-party-mods)
- Upgrading from v2.5.x (legacy Extra Mods manager) → [Section 3](#3-migrating-from-v25x)
- Already using v2.6.0.0 → [Section 4](#4-updating-from-v2600-to-v2601)

---

## 1. First-Time Installation

1. **Extract outside the game folder**: Exit the game and extract `AC8-Integrated-Mod-v2.6.0.1-Portable.zip` into a fresh folder **outside** `<GameRoot>` (e.g., `D:\Mods\AC8-Integrated-Mod-v2.6.0.1-Portable\`).
2. **Prepare official UE4SS 4.0.0 (Required once per extracted package)**:
   - Double-click `Prepare-Runtime.cmd` to download and SHA-256 verify official `UE4SS 4.0.0` into `payload\`.
   - Offline fallback: obtain the exact `UE4SS_v4.0.0.zip` listed in `runtime-dependencies.json` and run:
     `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Prepare-Runtime.ps1 -ArchivePath "D:\Downloads\UE4SS_v4.0.0.zip"`
   - *Milestone 1 (Prepared)*: Console confirms `UE4SS 运行时准备完成` (nothing written to the game yet).
   - If `VCRUNTIME140` / `MSVCP140` is missing, install [Microsoft VC++ x64 Redistributable](https://aka.ms/vs/17/release/vc_redist.x64.exe). Python/NumPy are not needed for normal play.
3. **Open GUI and save settings (Required)**:
   - Open `AC8 Integrated.exe` (console fallback: `Setup.cmd`; `Start-GUI.cmd` is an optional command-line wrapper for the same GUI).
   - Verify auto-detected game root and `steam.exe`, choose features (mouse flight only by default), and click **保存设置** (Save settings).
   - If UE4SS is absent from `Game\Binaries\Win64\`, official `UE4SS 4.0.0` is persistently installed with `ue4ss\ac8-shared-runtime.json`. Existing compatible UE4SS (`4.0.0`, `3.0.1-1152`, or export-verified) is reused untouched; partial or mismatched loaders are refused.
4. **Configure Steam Launch Options (Required)**:
   - Click **复制启动选项** and paste the entire line into `Steam → ACE COMBAT 8 → Properties → General → Launch Options`.
   - *Milestone 2 (Configured)*: Status shows `设置已保存`, shared UE4SS is present in `Win64\`, and the Steam Launch Option is saved.
5. **Launch and verify in-game loading**:
   - Start from Steam (or `Start.cmd` / GUI **从 Steam 启动**; never double-click `Start-AC8-From-Steam.cmd`). Keep the `AC8 Integrated` console open until post-exit cleanup finishes.
   - *Milestone 3 (Loaded in game)*: Mouse aim ring responds in offline single-player (Expert controls, third-person), `F4`/`F1`/`F7`/`Alt+F7` work, and archived `sessions\<latest>\UE4SS.log` contains `[AC8MouseAim] Loaded.` with `mouse-aim-status.txt`.

---

## 2. Installing Third-Party Mods

AC8 Integrated Mod never manages, overwrites `mods.txt`, or deletes third-party mods:

1. **UE4SS Lua mods**: `Game\Binaries\Win64\ue4ss\Mods\<ModName>\` containing `Scripts\main.lua` + `enabled.txt`.
2. **UE4SS native C++ DLL mods**: `Game\Binaries\Win64\ue4ss\Mods\<ModName>\` containing `dlls\main.dll` + `enabled.txt`.
3. **`IoStoreLoaderMod` itself**: Merge into `Game\Binaries\Win64\ue4ss\Mods\IoStoreLoaderMod\` (`dlls\main.dll` + `enabled.txt`, no `IoStoreLoaderMod : 0` in `mods.txt`). Keep only one copy of the loader.
4. **Asset packs loaded by `IoStoreLoaderMod`** (`.utoc`/`.ucas`, `*_P.pak`, or matching triplets): Place under `Game\Binaries\Win64\ue4ss\Mods\IoStoreLoaderMod\<ModFolder>\` (recommended) or `Game\Content\Paks\~mods\`. `IoStoreLoaderMod` loads first (A–Z), then `~mods` (A–Z); later wins.

```text
<ACE COMBAT 8>/Game/Binaries/Win64/
├── AceCombat8.exe
├── dwmapi.dll
└── ue4ss/
    ├── UE4SS.dll
    ├── UE4SS-settings.ini
    ├── ac8-shared-runtime.json
    └── Mods/
        ├── mods.txt
        ├── shared/UEHelpers/UEHelpers.lua
        ├── IoStoreLoaderMod/
        │   ├── enabled.txt
        │   ├── dlls/main.dll
        │   ├── OperationPainter/                                <- Operation Painter *_P.utoc/.ucas
        │   ├── AC8_Su30SM_Weapon_Overhaul_Fix3_HVAA_Su35Visual/ <- Better Su-30SM SP Weapons
        │   └── AC8_Delta_Wing_Armament_Overhaul_Gripen_Typhoon_Rafale_RC6/ <- Delta Wing Overhaul
        └── OperationPainter/                                    <- Operation Painter Lua scripts
            ├── enabled.txt
            └── Scripts/main.lua
```

- **Operation Painter (v0.9.14)**: Remove older `OperationPainter` folders first (keep `IoStoreLoaderMod`), then extract `OperationPainter_0.9.14_Grouped.zip` into `ue4ss\Mods\` so both `Mods\OperationPainter\` and `Mods\IoStoreLoaderMod\OperationPainter\` land cleanly.
- **Better Su-30SM SP Weapons (v1.0.1 / Fix3)**: Copy only the folder with matching `.pak`/`.ucas`/`.utoc` into `IoStoreLoaderMod\`. Never stack with the experimental build or Fix B purchase bridge.
- **Delta Wing Armament Overhaul (v1.0.0 / RC6)**: Place `AC8_Delta_Wing_Armament_Overhaul_Gripen_Typhoon_Rafale_RC6\` directly under `IoStoreLoaderMod\` with no extra wrapper folder; remove older Gripen/Typhoon/Rafale packs before upgrading.
- **Avoiding pitfalls**: Avoid double-nested mod folders (`Mods\Name\Name\Scripts\main.lua` fails silently); check `IoStoreLoaderMod\AC8IoStoreLoader.log` for duplicates and put backups outside or in `backup`/`old`/`disabled`; remember renaming files never prevents same-asset conflicts.

---

## 3. Migrating from v2.5.x

1. Exit the game and back up `<old-launcher>\ue4ss-mods\` (and `ue4ss-mods-removed\`), `MouseAim-Settings.ini`, `Keybindings.ini`, `features.ini`, and `cleanup-backups\`.
2. Finish any pending cleanup in the old launcher (`Cleanup-Offline.cmd` / `Recover-Cleanup.cmd`).
3. Extract v2.6.0.1 into a fresh folder, copy **only** `MouseAim-Settings.ini` and `Keybindings.ini`, run `Prepare-Runtime.cmd`, open `AC8 Integrated.exe`, click **保存设置**, and update Steam Launch Options.
4. Manually install your backed-up third-party mods into `Game\Binaries\Win64\ue4ss\Mods\` (Section 2), verify them via GUI **检查环境**, and test offline.
5. Delete the old v2.5.x folder only after confirming everything works. Never delete `<old-launcher>\ue4ss-mods\`, unbacked-up `.ini`, pending `cleanup-backups\`, or the game's shared `ue4ss\` prematurely.

---

## 4. Updating from v2.6.0.0 to v2.6.0.1

1. Exit the game and let the old console finish cleanup.
2. Extract `AC8-Integrated-Mod-v2.6.0.1-Portable.zip` into a **new folder** (keep v2.6.0.0 for rollback) and copy only `MouseAim-Settings.ini` and `Keybindings.ini` if keeping custom settings.
3. Prepare runtime in the new package:
   - **Fastest (local reuse, zero download)**: If official `UE4SS 4.0.0` is already in your game directory, run `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Prepare-Runtime.ps1 -InstallGameRoot "<GameRoot>"`.
   - Or run `Prepare-Runtime.cmd` / `-ArchivePath`.
4. Open the new `AC8 Integrated.exe`, click **保存设置** (reuses shared UE4SS untouched), and replace the Steam Launch Option.

Shared UE4SS and all third-party mods require **zero reinstallation**; click **检查环境** to verify protected third-party mods are intact. Remember that game patches (such as Build `27524536` updating `pakchunk0/10/20`) can still affect individual third-party mods independently of the flight control launcher.

---

## 5. Disabling, Uninstalling & Recovery

| Action | Steps | Changed / Removed | Preserved |
| --- | --- | --- | --- |
| **Temporarily disable** | Run `Disable-Mod.cmd` after exit (`Enable-Mod.cmd` to resume) | Writes `mod-disabled.flag` (*note*: `CheckOriginal` refuses vanilla launch while `dwmapi.dll` remains; clear Steam Launch Options if launching offline for other mods only) | Shared UE4SS, `mods.txt`, all third-party mods, personal `.ini` |
| **Uninstall flight control only** | Clear Steam Launch Option and delete the portable folder | Steam Launch Option & portable folder | Shared UE4SS, `mods.txt`, all third-party mods, game & saves |
| **Restore clean vanilla** | Disable & clear Steam Launch Option → manually remove all third-party mods → run `Recover-Cleanup.ps1 -UninstallSharedRuntime -Interactive` (or remove manual `dwmapi.dll` + `ue4ss\`) | Tool-provisioned shared UE4SS (backed up first, refused if any third-party mod exists) | Backups in `cleanup-backups\`; game & saves |
| **Crash / interrupted recovery** | Close game → run `Cleanup-Offline.cmd` or `Recover-Cleanup.cmd` (GUI **备份并清理**) | Flight-control session leftovers & `active-session.json` only | Shared UE4SS, `mods.txt`, all third-party mods, game & saves |

---

## 6. Controls, Features & Logs

- **Controls**: Select Expert controls and third-person view. `F4` WAR/PEACE, `F2` [HMD](HMD.md), `F3` [camera](CAMERA.md), hold `C` free look, `F1` panel, `F7` HUD, `Alt+F7` gun cross, `F8` toggle mouse flight, `F9` recenter, `F10` reload. See [Keys](KEYBINDINGS.md) and [Limitations](LIMITATIONS.md).
- **Logs**: Archived under `sessions\<latest>\` (`UE4SS.log`, `mouse-aim-status.txt`, `MouseAim-*.log`) and `diagnostics\`. Redact personal paths; never share savegames or full `sessions` folders.
