# AC8 Integrated Mod v2.6.0.1 — Community Maintained Edition

**Windows x64 · Target Runtime UE4SS 4.0.0 · ACE COMBAT 8 Steam Build 27524536**　[简体中文](README.md)

> **Usage restriction**: For the *ACE COMBAT 8* **offline single-player campaign only**. Never use this package online or in multiplayer (AC Online / ACOL). Tenryu0 maintains this community edition independently of CreeperUX's official releases.

## Table of Contents

- [Why was the built-in MOD Manager removed?](#why-was-the-built-in-mod-manager-removed)
- [0. Which section should I read?](#0-which-section-should-i-read)
- [1. Overview & Supported Builds](#1-overview--supported-builds)
- [2. First-Time Installation (Clean Setup)](#2-first-time-installation-clean-setup)
- [3. Installing Third-Party Mods (Paths & Real Examples)](#3-installing-third-party-mods-paths--real-examples)
- [4. Migrating from v2.5.x to v2.6.x](#4-migrating-from-v25x-to-v26x)
- [5. Updating from v2.6.0.0 to v2.6.0.1 (Shortest Path)](#5-updating-from-v2600-to-v2601-shortest-path)
- [6. Disabling, Uninstalling & Recovery](#6-disabling-uninstalling--recovery)
- [7. In-Game Controls & Features](#7-in-game-controls--features)
- [8. Troubleshooting & FAQ](#8-troubleshooting--faq)
- [9. Verification Status, Credits & License](#9-verification-status-credits--license)

---

# Why was the built-in MOD Manager removed?

Starting with v2.6.0.0, AC8 Integrated Mod no longer includes a third-party mod manager. **You can still use compatible third-party mods.** The change was designed to make installing mods and updating the flight control launcher easier.

In earlier releases, players who kept mods in the launcher’s own folders had to account for those files whenever they replaced the launcher. A routine update could mean locating mod folders, moving files and checking settings again.

The goal is to let you install each mod using its author’s instructions and update it independently. For example, you should be able to update a skin or weapon pack without replacing the flight control launcher. Likewise, updating the launcher should leave independently installed mods in place.

If you are upgrading from v2.5.x, check where your mods and personal settings are stored before removing the old launcher. Follow the migration guide below for anything still inside its folder. If you already use v2.6.0.0, follow the shorter update guide. Individual mods may still need updates after a game patch.

### What you need to do now (by setup)

- **First-time install**: Extract the portable ZIP outside the game folder → run `Prepare-Runtime.cmd` → open `AC8 Integrated.exe` and click **保存设置** (Save settings; this persistently installs shared `UE4SS 4.0.0` or reuses a compatible existing UE4SS) → paste the generated Steam Launch Option. Go to [Section 2](#2-first-time-installation-clean-setup).
- **Upgrading from v2.5.x (with the legacy Extra Mods manager)**: Back up any third-party mods in `<old-launcher>\ue4ss-mods\` and your settings first, complete old cleanup, then install third-party mods manually under `Game\Binaries\Win64\ue4ss\Mods\`. Go to [Section 4](#4-migrating-from-v25x-to-v26x).
- **Updating from v2.6.0.0**: No need to reinstall shared UE4SS or move third-party mods. Extract v2.6.0.1 to a fresh folder, copy your two settings `.ini` files if desired, prepare the new package runtime (local reuse supported), click **保存设置**, and update the Steam Launch Option. Go to [Section 5](#5-updating-from-v2600-to-v2601-shortest-path).

---

## 0. Which section should I read?

| Your situation | Start here | Need to move third-party mods? |
| --- | --- | --- |
| Installing this mod for the first time | [2. First-Time Installation](#2-first-time-installation-clean-setup) | No; install third-party mods via [Section 3](#3-installing-third-party-mods-paths--real-examples) afterward |
| Adding skins, weapon packs, or `IoStoreLoaderMod` | [3. Installing Third-Party Mods](#3-installing-third-party-mods-paths--real-examples) | Install directly into the game directory per each author |
| Upgrading from **v2.5.x** | [4. Migrating from v2.5.x](#4-migrating-from-v25x-to-v26x) | **Yes** (one-time move out of old `ue4ss-mods\`) |
| Already on **v2.6.0.0** | [5. Updating from v2.6.0.0](#5-updating-from-v2600-to-v2601-shortest-path) | **No** (shared UE4SS and third-party mods stay untouched) |
| Disabling, removing flight control, or restoring vanilla | [6. Disabling, Uninstalling & Recovery](#6-disabling-uninstalling--recovery) | Depends on goal; never delete `ue4ss\` blindly |

---

## 1. Overview & Supported Builds

Built upon [CreeperUX v2.5.3](https://github.com/CreeperUX/AC8-Integrated-Mod/releases/tag/v2.5.3), this independently maintained edition provides offline mouse flight control and optional missile enhancements:

- **Supported game builds**: Primary target Steam Build **27524536** (December 24, 2026 update; `AceCombat8.exe` SHA-256 `B44172256587EC1C297AE4984575483CF834CE06B716F1B36A64C5805E4B1634`), with SHA-256 and native build-table support retained for **27079173**, **26581806**, **26002268**, and **25201480**. Unknown builds remain refused.
- **Target runtime**: Unified on official **[RE-UE4SS v4.0.0](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0)**; existing compatible `UE4SS 3.0.1-1152` or export-verified shared UE4SS in the game directory is reused without overwriting or downgrading.
- **Architecture carried forward since v2.6.0.0**: No built-in third-party mod manager, persistent shared UE4SS lifecycle, and a single standard portable ZIP (`AC8-Integrated-Mod-v2.6.0.1-Portable.zip`).
- **Core features**: WAR (default, 13.8) / PEACE (2.0) mouse flight, F2 HMD target selection, F3 native/far camera toggle, C free look, native/hybrid HUD with `Alt+F7` gun-cross boresight, custom keybindings, optional flight recording, 12 independently toggleable offline missile options (all off by default), and a built-in **帮助 / FAQ** button in the GUI header.

---

## 2. First-Time Installation (Clean Setup)

Every filename and button below matches the real `AC8-Integrated-Mod-v2.6.0.1-Portable.zip`.

### Step 1: Download and extract outside the game directory

1. Download `AC8-Integrated-Mod-v2.6.0.1-Portable.zip` from [GitHub Releases](https://github.com/Tenryu0/AC8-Integrated-Mod-Fix/releases) (optionally verify against the `.sha256` file).
2. Extract the entire archive into a **new folder outside** your game directory (e.g., `D:\Mods\AC8-Integrated-Mod-v2.6.0.1-Portable\`). Placing the package inside `<GameRoot>` is refused (`PACKAGE_LOCATION`).

### Step 2: Prepare official UE4SS 4.0.0 runtime (Required once per extracted package)

The portable ZIP excludes third-party binaries; you must populate and verify `payload\` once:

- **Online (recommended)**: Double-click `Prepare-Runtime.cmd`. It downloads `UE4SS_v4.0.0.zip` from [RE-UE4SS v4.0.0](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0) (with 3 retries), verifies SHA-256, and stages `dwmapi.dll` and `ue4ss\UE4SS.dll` into `payload\`.
- **Offline fallback**: Download the exact `UE4SS_v4.0.0.zip` listed in `runtime-dependencies.json` and run inside the package folder:
  ```powershell
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Prepare-Runtime.ps1 -ArchivePath "D:\Downloads\UE4SS_v4.0.0.zip"
  ```
- **System prerequisite**: If Windows reports missing `VCRUNTIME140` or `MSVCP140`, install the [Microsoft Visual C++ x64 Redistributable](https://aka.ms/vs/17/release/vc_redist.x64.exe). Python and NumPy are **not** required for normal play.

> **Milestone 1 (Runtime prepared)**: The console confirms `UE4SS 运行时准备完成` (or already verified). Nothing has been written to the game directory yet.

### Step 3: Open GUI, check environment, and save settings (Required)

1. Double-click `AC8 Integrated.exe`.
2. The launcher auto-detects the game root and `steam.exe` (pick from the dropdown if multiple installs exist, or click **浏览…** / Browse).
3. Keep the default **仅鼠标飞控** (Mouse flight only) or select missile options on the left; optionally open **键位设置** (Keybindings).
4. Click **保存设置** (Save settings):
   - Verifies package integrity and `AceCombat8.exe` build.
   - Checks `Game\Binaries\Win64\`: if UE4SS is absent, persistently installs official `UE4SS 4.0.0` with an ownership ledger (`ue4ss\ac8-shared-runtime.json`); if a compatible UE4SS (`4.0.0`, `3.0.1-1152`, or export-verified build) already exists, reuses it untouched; if partial or mismatched, refuses to overwrite.
   - Generates the Steam Launch Option string on the right.

### Step 4: Configure Steam Launch Options (Required)

1. Click **复制启动选项** (Copy launch option) to copy the full line (e.g., `"D:\Mods\AC8-Integrated-Mod-v2.6.0.1-Portable\Start-AC8-From-Steam.cmd" %command%`).
2. In Steam, open **ACE COMBAT 8 → Properties → General → Launch Options** and paste the entire line including quotes and `%command%`.

> **Milestone 2 (Installation & setup complete)**: Status shows **设置已保存**, shared `dwmapi.dll` and `ue4ss\UE4SS.dll` exist under `Game\Binaries\Win64\`, and the Steam Launch Option is saved. This does not yet confirm in-game loading.

### Step 5: Launch and verify actual in-game loading

1. With Steam running, launch from Steam (or click **从 Steam 启动** / run `Start.cmd`).
2. Keep the `AC8 Integrated` console window open while playing.
3. Enter the **offline single-player campaign** only, using **Expert** controls and **third-person view**.
4. After exiting the game, wait for the console to archive logs and clean up the flight-control session files (`AC8MouseAim`, `AC8SourceInit`, `AC8SourceInit-owner.txt`). Shared UE4SS and third-party mods stay in place.

> **Milestone 3 (Actually loaded in game)**: The mouse aim ring responds in mission, `F4` toggles WAR/PEACE, `F1` opens the panel, `F7`/`Alt+F7` toggle HUD and gun cross, and the archived `sessions\<latest>\UE4SS.log` contains `[AC8MouseAim] Loaded.` alongside `mouse-aim-status.txt`.

### Package Entry Points Reference (Verified Against Final ZIP)

| File | Actual role & invocation | Must run manually? |
| --- | --- | --- |
| `Prepare-Runtime.cmd` | Calls `Prepare-Runtime.ps1` to download & SHA-256 verify official `UE4SS 4.0.0` into `payload\` | **Yes** (once per fresh extract; upgrades can reuse locally via `-InstallGameRoot`) |
| `AC8 Integrated.exe` | Native GUI launcher hosting `Launcher-GUI.ps1` (detect, check, save, keybindings, Help/FAQ, maintenance) | **Yes** (primary entry; `Setup.cmd` is the console alternative) |
| `Start-GUI.cmd` | Launches the same `Launcher-GUI.ps1` via PowerShell | **No** (fallback for `AC8 Integrated.exe`) |
| `Setup.cmd` | Console setup wizard (`Run-Console.ps1 -Action Setup`) | **No** (headless/console alternative to GUI) |
| `Start.cmd` | Verifies settings and asks Steam to launch (`Run-Console.ps1 -Action Start`) | **No** (you can launch directly from Steam once Launch Options are set) |
| `Start-AC8-From-Steam.cmd` | Session bridge invoked automatically by Steam Launch Options | **No** (do not double-click directly) |
| `Choose-Features.cmd` | Console selector for the 12 missile options | **No** (already integrated in the GUI) |
| `Disable-Mod.cmd` / `Enable-Mod.cmd` | Temporarily disable / re-enable flight control (`Mod-Mode.ps1`) | On demand |
| `Cleanup-Offline.cmd` / `Recover-Cleanup.cmd` | Clean up after an interrupted session / recover historical flight-control leftovers | Recovery only |
| `Analyze-Latest.cmd` | Optional Python analysis when `flight_recording=1` | Optional debug tool |

---

## 3. Installing Third-Party Mods (Paths & Real Examples)

AC8 Integrated Mod **never imports, stages, modifies, or deletes third-party mods**. Install each mod manually per its author's instructions into the game directory.

### Four mod categories

1. **UE4SS Lua mods**: Place under `Game\Binaries\Win64\ue4ss\Mods\<ModName>\`, with `Scripts\main.lua` and `enabled.txt` directly inside (or enabled in `mods.txt`).
2. **UE4SS native C++ DLL mods**: Place under `Game\Binaries\Win64\ue4ss\Mods\<ModName>\`, with `dlls\main.dll` and `enabled.txt` directly inside.
3. **`IoStoreLoaderMod` itself** (native DLL mod): Merge its `ue4ss` folder into `Game\Binaries\Win64\` so `ue4ss\Mods\IoStoreLoaderMod\dlls\main.dll` and `enabled.txt` exist (remove any `IoStoreLoaderMod : 0` line in `mods.txt`). Keep **only one copy** of the loader under `ue4ss\Mods\`.
4. **Asset packs loaded by `IoStoreLoaderMod`** (`.utoc`/`.ucas`, standalone `*_P.pak`, or matching `.pak`/`.utoc`/`.ucas` triplets): Keep each mod's companion files together in either:
   - **Recommended A**: `Game\Binaries\Win64\ue4ss\Mods\IoStoreLoaderMod\<ModFolder>\`
   - **Alternative B**: `Game\Content\Paks\~mods\`
   - Load order: `IoStoreLoaderMod` loads first (A–Z), then `~mods` (A–Z); later mods win on identical assets. Check `IoStoreLoaderMod\AC8IoStoreLoader.log`.

### Directory Tree Relative to `<ACE COMBAT 8>/`

```text
<ACE COMBAT 8>/
├── Game/
│   ├── Binaries/
│   │   └── Win64/
│   │       ├── AceCombat8.exe
│   │       ├── dwmapi.dll                                           <- Shared UE4SS 4.0.0
│   │       └── ue4ss/
│   │           ├── UE4SS.dll                                        <- Shared UE4SS 4.0.0
│   │           ├── UE4SS-settings.ini
│   │           ├── ac8-shared-runtime.json                          <- Ownership ledger (only if installed by this tool)
│   │           └── Mods/
│   │               ├── mods.txt                                     <- Never overwritten by flight control
│   │               ├── shared/UEHelpers/UEHelpers.lua
│   │               ├── IoStoreLoaderMod/                            <- Native DLL mod (1.3.1)
│   │               │   ├── enabled.txt
│   │               │   ├── dlls/main.dll
│   │               │   ├── OperationPainter/                        <- [Ex. 1 assets] *_P.utoc / .ucas
│   │               │   ├── AC8_Su30SM_Weapon_Overhaul_Fix3_HVAA_Su35Visual/   <- [Ex. 2] .pak/.ucas/.utoc triplet
│   │               │   └── AC8_Delta_Wing_Armament_Overhaul_Gripen_Typhoon_Rafale_RC6/  <- [Ex. 3] .pak/.ucas/.utoc triplet
│   │               └── OperationPainter/                            <- [Ex. 1 Lua mod]
│   │                   ├── enabled.txt
│   │                   └── Scripts/main.lua
│   └── Content/
│       └── Paks/
│           └── ~mods/                                               <- Optional secondary location for asset packs
```

### Three Real-World Examples

1. **[Operation Painter (v0.9.14)](https://github.com/Tenryu0/OperationPainter/releases/tag/v0.9.14)** (*Hybrid: UE4SS Lua + IoStore assets*): Remove old `OperationPainter` folders first (keep `IoStoreLoaderMod`), then extract `OperationPainter_0.9.14_Grouped.zip` directly into `ue4ss\Mods\` so both `ue4ss\Mods\OperationPainter\` and `ue4ss\Mods\IoStoreLoaderMod\OperationPainter\` land in place.
2. **[Better Su-30SM SP Weapons / AC8 Su-30SM Weapon Overhaul (v1.0.1 / Fix3)](https://github.com/Tenryu0/AC8-Su30SM-Weapon-Overhaul/releases/tag/v1.0.1)** (*IoStore asset pack*): Copy only the folder containing the matching `.pak`, `.ucas`, and `.utoc` files (e.g., `AC8_Su30SM_Weapon_Overhaul_Fix3_HVAA_Su35Visual\`) into `ue4ss\Mods\IoStoreLoaderMod\`. Do not stack the main pack with the experimental pack or optional Fix B purchase bridge; remove the old folder before switching.
3. **[Delta Wing Armament Overhaul (v1.0.0 / RC6)](https://github.com/Tenryu0/AC8-Delta-Wing-Armament-Overhaul/releases/tag/v1.0.0)** (*IoStore asset pack*): Place `AC8_Delta_Wing_Armament_Overhaul_Gripen_Typhoon_Rafale_RC6\` directly under `ue4ss\Mods\IoStoreLoaderMod\` without extra nested folders, keeping all three matching files together. Remove older combined or single-aircraft packs for Gripen E / Typhoon / Rafale M before upgrading.

### Spotting Nesting, Duplicate, and Conflict Issues

- **Extra nested folder**: Fatal for UE4SS Lua/DLL mods (e.g., `Mods\OperationPainter\OperationPainter\Scripts\main.lua` will silently fail to load). Always verify `Scripts\` or `dlls\` and `enabled.txt` sit directly inside `<ModFolder>\`.
- **Duplicate versions**: Leaving old and new copies across `IoStoreLoaderMod\` and `Paks\~mods\` can load stale packages alongside new ones. Inspect `IoStoreLoaderMod\AC8IoStoreLoader.log`, and move backups outside the game folder (or into `IoStoreLoaderMod`'s ignored folders: `backup`, `backups`, `old`, `disabled`).
- **Same-asset conflicts**: Renaming a folder or `.pak` does **not** prevent conflicts when two mods modify the same aircraft blueprint, pylon, or weapon table. We do not guarantee universal third-party compatibility; after game patches (such as Build 27524536 updating `pakchunk0/10/20`), individual third-party mods may require updates from their own authors.

---

## 4. Migrating from v2.5.x to v2.6.x

For players moving from **v2.5.3 / v2.5.4.1 / v2.5.4.2** (which included the legacy Extra Mods manager):

1. **Back up before touching anything**: Exit the game and back up `<old-launcher>\ue4ss-mods\` (and `ue4ss-mods-removed\` if present), `MouseAim-Settings.ini`, `Keybindings.ini`, `features.ini`, and `cleanup-backups\` to a safe folder.
2. **Finish old cleanup**: If the old launcher had an interrupted session, run `Cleanup-Offline.cmd` (or `Recover-Cleanup.cmd`) inside the old folder.
3. **Set up v2.6.0.1 in a fresh folder**: Extract `AC8-Integrated-Mod-v2.6.0.1-Portable.zip` into a new folder, copy **only** `MouseAim-Settings.ini` and `Keybindings.ini` (do not copy old `sessions`, `payload`, `active-session.json`, or `ue4ss-mods`), run `Prepare-Runtime.cmd`, open `AC8 Integrated.exe`, re-select missile options if needed, click **保存设置**, and replace the Steam Launch Option.
4. **Reinstall third-party mods manually**: Place your backed-up third-party mods into `Game\Binaries\Win64\ue4ss\Mods\` following [Section 3](#3-installing-third-party-mods-paths--real-examples). Click **检查环境** in the GUI to confirm they are detected as protected third-party mods, then test offline.
5. **Delete old launcher only after verification**: Never delete `<old-launcher>\ue4ss-mods\`, unbacked-up `.ini` files, pending `cleanup-backups\`, or the game's shared `Game\Binaries\Win64\ue4ss\` before confirming your new setup is complete.

---

## 5. Updating from v2.6.0.0 to v2.6.0.1 (Shortest Path)

For players **already on v2.6.0.0**:

1. **Exit the game** and confirm the old console finished cleanup.
2. **Extract & carry over settings**: Extract `AC8-Integrated-Mod-v2.6.0.1-Portable.zip` into a **new folder** (keep your v2.6.0.0 folder for rollback). Copy only `MouseAim-Settings.ini` and `Keybindings.ini` from v2.6.0.0 into the new root folder.
3. **Prepare the new package's verified runtime copy** (pick one):
   - **Fastest (zero download, local reuse)**: If official `UE4SS 4.0.0` is already in your game directory, run inside the new package folder:
     ```powershell
     powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Prepare-Runtime.ps1 -InstallGameRoot "<Your AC8 Game Root>"
     ```
   - **Standard**: Run `Prepare-Runtime.cmd` (or `Prepare-Runtime.ps1 -ArchivePath "<path-to-UE4SS_v4.0.0.zip>"`).
4. **Save & update Steam Launch Option**: Open the new `AC8 Integrated.exe`, confirm missile toggles, click **保存设置** (reuses existing shared UE4SS untouched), and click **复制启动选项** to replace the old path in Steam.

- **What you do NOT need to redo**: Do not reinstall shared UE4SS; do not move or reinstall third-party mods.
- **How to confirm third-party mods stayed intact**: Click **检查环境** in the GUI—the status card lists `检测到受保护第三方 MOD：...`, and `Game\Binaries\Win64\ue4ss\Mods\` remains untouched.
- **Flight control update vs. game patch**: v2.6.0.1 adapts flight control to Steam Build `27524536`. Because the Dec 24 game update also changed `pakchunk0/10/20`, any issue inside an individual third-party skin or weapon mod should be checked separately with that mod's author.

---

## 6. Disabling, Uninstalling & Recovery

1. **Temporarily disable flight control (keep shared UE4SS & other mods)**: After exit, run `Disable-Mod.cmd` (or GUI **停用 Mod／恢复原版启动**). This writes `mod-disabled.flag` and leaves shared UE4SS and third-party mods untouched. *Note*: While `dwmapi.dll` remains in `Win64\`, `Start-AC8-From-Steam.cmd`'s `CheckOriginal` refuses to certify a vanilla/protected launch—clear the Steam Launch Option if launching offline for other mods only. Re-enable with `Enable-Mod.cmd`.
2. **Uninstall flight control only (keep shared UE4SS & other mods)**: Ensure no active session remains, clear the Steam Launch Option, back up any desired `.ini`/logs, and delete the `AC8-Integrated-Mod-v2.6.0.1-Portable` folder.
3. **Restore clean vanilla (required before online/protected play)**: Disable flight control and clear the Steam Launch Option → manually remove all third-party mods from `ue4ss\Mods\` (and `Paks\~mods\`) → uninstall shared UE4SS:
   - If installed by this tool (`ac8-shared-runtime.json` present), run:
     ```powershell
     powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Recover-Cleanup.ps1 -UninstallSharedRuntime -Interactive
     ```
     It checks the ownership ledger, verifies unmodified DLL hashes, confirms zero third-party mods remain, backs up to `cleanup-backups\`, and removes only our provisioned shared runtime files.
   - If you installed UE4SS manually, remove `dwmapi.dll` and `ue4ss\` manually. Verify no `dwmapi.dll` or `ue4ss\` remains in `Game\Binaries\Win64\`.
4. **Recover after an interrupted session or crash**: Close the game and run `Cleanup-Offline.cmd`; if `active-session.json` is missing and flight-control leftovers remain, run `Recover-Cleanup.cmd` (or GUI **备份并清理**). Only flight-control session files are backed up and removed; shared UE4SS and third-party mods are preserved.

| Operation | Modified / Removed | Preserved Untouched |
| --- | --- | --- |
| Normal exit cleanup | Archives logs; removes `Mods\AC8MouseAim`, `Mods\AC8SourceInit`, `AC8SourceInit-owner.txt` (and newly created `steam_appid.txt`) | Shared UE4SS, `UE4SS.log`, pre-existing `steam_appid.txt` (`2288340`), `mods.txt`, all third-party mods |
| Disable (`Disable-Mod.cmd`) | Writes `mod-disabled.flag` in portable folder | Shared UE4SS, `mods.txt`, all third-party mods, personal `.ini` |
| Recovery (`Cleanup-Offline` / `Recover-Cleanup`) | Backs up & removes flight-control leftovers and `active-session.json` | Shared UE4SS, `mods.txt`, all third-party mods, savegames |
| Uninstall flight control only | Clear Steam Launch Option; delete portable folder | Shared UE4SS, `mods.txt`, all third-party mods, game files & saves |
| Uninstall shared UE4SS (`-UninstallSharedRuntime`) | *Only if zero third-party mods & valid ledger*: backs up then removes tool-provisioned shared UE4SS files | Backup in `cleanup-backups\`; game & saves untouched (refuses if any third-party mod exists) |

---

## 7. In-Game Controls & Features

Use **Expert controls** and **third-person view**:

- `F4`: Switch **WAR** (default) / **PEACE** flight control.
- `F8` / `F9`: Toggle mouse flight assistance / recenter (`F8` does not uninstall).
- `F2`: Toggle HMD target selection (off by default each launch; weapons still lock normally).
- `F3` / Hold `C`: Toggle native vs. far camera / free look (rebindable via **键位设置**).
- `F7` / `Alt+F7`: Toggle HUD / toggle independent gun-cross boresight.
- `F1` / `F10`: Open in-game settings panel / reload `MouseAim-Settings.ini`.
- `Ctrl+Page Up / Down / Home`: Session sensitivity adjustment; edit `MouseAim-Settings.ini` while closed for persistent changes.
- **Missile options**: Mouse flight only by default; configure presets or any of 12 checkboxes in the GUI and save.

Detailed docs: [Install & Removal](docs/en/INSTALL.md) · [Keys](docs/en/KEYBINDINGS.md) · [HMD](docs/en/HMD.md) · [Camera](docs/en/CAMERA.md) · [Limitations](docs/en/LIMITATIONS.md).

---

## 8. Troubleshooting & FAQ

> Click **帮助 / FAQ** in the top-right bar of the GUI anytime for a quick summary of mod management, placement, upgrades, and uninstall boundaries.

- **`RUNTIME_REQUIRED`**: Run `Prepare-Runtime.cmd` once (or `Prepare-Runtime.ps1 -ArchivePath` / `-InstallGameRoot`).
- **Download failure**: `Prepare-Runtime.cmd` retries 3 times; manually download [UE4SS_v4.0.0.zip](https://github.com/UE4SS-RE/RE-UE4SS/releases/download/v4.0.0/UE4SS_v4.0.0.zip) and pass `-ArchivePath` if needed.
- **`LOADER_CONFLICT`**: Check the exact conflicting filename(s) reported in the status bar. Run `Cleanup-Offline.cmd` for interrupted sessions; inspect partial/mismatched UE4SS manually.
- **`GAME_BUILD` mismatch**: Verify Steam Build ID (`27524536`, `27079173`, `26581806`, `26002268`, or `25201480`).
- **Slower startup**: Tracked as a known follow-up item in [Limitations](docs/en/LIMITATIONS.md); does not affect in-flight control once loaded.
- **Logs**: Archived under `sessions\<latest>\` (`UE4SS.log`, `runtime-copy\Mods\AC8MouseAim\Scripts\mouse-aim-status.txt`, `Logs\MouseAim-*.log`) and `diagnostics\`. Redact personal paths and never upload savegames or full `sessions` folders.

---

## 9. Verification Status, Credits & License

- **Verified (Build 27524536 static analysis + full isolated automated suite)**: Read-only PE/signature verification of `AceCombat8.exe` (Steam Build `27524536`, SHA-256 `B44172256587EC1C297AE4984575483CF834CE06B716F1B36A64C5805E4B1634`, PE `0x6B25F8F8` / `0x2047F000`) confirms unique Yaw fingerprint match, F2 HMD hooks, and F3 camera vtable/update/cache/`K2_GetActorLocation` bindings. Full isolated test suite covers native builds/tests, external runtime prep, clean install, v2.5.x & v2.6.0.0 upgrade flows, repeated updates, `3.0.1-1152` reuse, third-party mod hash preservation, disable/uninstall protection, failure rollback, and GUI layout/Help dialog checks.
- **Pending live acceptance**: In-game loading and flight acceptance on Steam Build `27524536` (WAR/PEACE, F2, F3, free look, HUD, missile modes, multi-mod coexistence, and clean exit) awaits maintainer verification. Static checks and isolated fixtures do not substitute for live gameplay verification.
- **Boundary**: Strictly offline single-player campaign only. No anti-cheat bypass guidance is provided and no online/account safety guarantee is made.

### Credits & License

Based on [CreeperUX v2.5.3](https://github.com/CreeperUX/AC8-Integrated-Mod/releases/tag/v2.5.3), independently maintained by Tenryu0. Thanks to [andyraptor007](https://github.com/CreeperUX/AC8-Integrated-Mod/issues/13) for Build 26581806 compatibility data, and to FletcherMiya, bakasayaka, and other upstream/community contributors. OpenAI Codex and Antigravity assisted with implementation, automated testing, and documentation.

[MIT License](LICENSE) · [Third-Party Notices](THIRD_PARTY_NOTICES.md) · [Changelog](CHANGELOG.md)

## License scope

[MIT + NO CLAUDE (MITNC-1.0)](LICENSE-MITNC) applies to new original contributions solely owned by Tenryu0 introduced after commit `3005fd05d153356e31d16f031a80203f175132e4`. Section 2 excludes Anthropic and other defined parties while preserving independent users’ choice of tools for their own purposes. Prior versions, upstream code, third-party contributions and game assets retain their existing terms.
