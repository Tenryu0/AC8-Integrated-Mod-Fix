# AC8 Integrated Mod v2.6.0.0 — Community Maintained Edition

**Windows x64 · Target Runtime UE4SS 4.0.0 · ACE COMBAT 8 Steam Build 27079173**　[简体中文](README.md)

> **Usage restriction**: For the *ACE COMBAT 8* **offline single-player campaign only**. Never use this package online or in multiplayer (AC Online / ACOL). Tenryu0 maintains this community edition independently of CreeperUX's official releases.

---

## 1. Overview

Built upon [CreeperUX v2.5.3](https://github.com/CreeperUX/AC8-Integrated-Mod/releases/tag/v2.5.3), this community edition provides mouse flight control and optional offline missile enhancements:

- **Core features**: WAR (default) / PEACE mouse flight control, F2 helmet-mounted display (HMD) targeting, F3 native/far camera toggle, C free look, native/hybrid HUD with toggleable gun-cross boresight, custom keybindings, optional flight recording, and 12 independently toggleable offline missile enhancement groups (all off by default).
- **Supported game builds**: Primary target Steam Build **27079173**, with SHA-256 recognition retained for **26581806**, **26002268**, and **25201480**.
- **Target runtime**: Unified on official **[RE-UE4SS v4.0.0](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0)** (while reusing any compatible existing `UE4SS 3.0.1-1152` or export-verified UE4SS already installed in the game directory without overwriting or downgrading).
- **Key v2.6.0.0 changes**:
  - Removed the built-in third-party mod manager (`ExtraMods` UI and `ue4ss-mods` staging).
  - Introduced persistent **shared UE4SS** lifecycle management: flight control manages only its own modules (`AC8MouseAim`, `AC8SourceInit`) and never interferes with `IoStoreLoaderMod`, skin packs, or weapon mods.
  - Unified into one single standard portable package (`AC8-Integrated-Mod-v2.6.0.0-Portable.zip`) with no nested ZIP wrappers.

---

## 2. First-Time Installation

1. **Download & extract**: Download `AC8-Integrated-Mod-v2.6.0.0-Portable.zip` from [GitHub Releases](https://github.com/Tenryu0/AC8-Integrated-Mod-Fix/releases) (optionally verify with the matching `.sha256`) and extract it completely into a **new folder outside the game directory** (e.g., `D:\Mods\AC8-Integrated-Mod-v2.6.0.0`).
2. **Prepare official UE4SS runtime (Required)**: Run `Prepare-Runtime.cmd` once online to download and SHA-256 verify official `UE4SS 4.0.0` (with automatic retry).
   - *Offline fallback*: Download the exact `UE4SS_v4.0.0.zip` listed in `runtime-dependencies.json` and run:
     `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Prepare-Runtime.ps1 -ArchivePath "D:\Downloads\UE4SS_v4.0.0.zip"`
   - If `VCRUNTIME140` or `MSVCP140` is missing, install the [Microsoft Visual C++ x64 Redistributable](https://aka.ms/vs/17/release/vc_redist.x64.exe). Python/NumPy are not required for normal play.
3. **Open GUI & save settings (Required)**: Launch `AC8 Integrated.exe`.
   - The launcher auto-detects the game root and `steam.exe` (use **浏览…** / Browse to correct if needed).
   - Choose features (mouse flight only by default) and optionally configure **键位设置** (Keybindings).
   - Click **保存设置** (Save settings): if UE4SS is absent from `Game\Binaries\Win64`, official `UE4SS 4.0.0` is persistently installed with an ownership ledger (`ue4ss\ac8-shared-runtime.json`); if a compatible UE4SS already exists, it is reused untouched.
4. **Configure Steam & launch (Required)**: Click **复制启动选项** (Copy launch option) and paste the entire line into `Steam → ACE COMBAT 8 → Properties → General → Launch Options`. Launch from Steam (or click **从 Steam 启动**). After exiting the game, wait for the console to finish cleaning up flight-control session files.

### Scripts & Tools Reference

| File | Purpose | Required? |
| --- | --- | --- |
| `Prepare-Runtime.cmd` | Downloads & SHA-256 verifies official `UE4SS 4.0.0` | **Required** (once after extract) |
| `AC8 Integrated.exe` | Main GUI (auto-detect, check, save, copy Steam option, maintenance) | **Required** (primary entry) |
| `Setup.cmd` | Console setup wizard (headless fallback) | Optional fallback |
| `Start.cmd` | Verifies Steam launch option and starts via Steam | Optional (or launch from Steam directly) |
| `Choose-Features.cmd` | Console missile-feature selector | Optional (built into GUI) |
| `Disable-Mod.cmd` / `Enable-Mod.cmd` | Temporarily disable / re-enable flight control | On demand |
| `Cleanup-Offline.cmd` / `Recover-Cleanup.cmd` | Clean up after interrupted session / historical leftovers | Recovery only |
| `Start-GUI.cmd` | Launches GUI via console command | Optional fallback |
| `Analyze-Latest.cmd` | Optional Python analysis for recorded flight sessions | Optional debug tool |

---

## 3. Third-Party Mod Installation & Coexistence

Starting with v2.6.0.0, **this tool no longer imports, stages, or manages third-party mods**.

- **Install directory**: Install `IoStoreLoaderMod`, skin mods (e.g., Operation Painter), and weapon mods manually per each author's instructions into:
  `<GameRoot>\Game\Binaries\Win64\ue4ss\Mods\`
- **Shared dependency**: After your first **保存设置**, a persistent shared UE4SS runtime (`dwmapi.dll`, `ue4ss\UE4SS.dll`, `UE4SS-settings.ini`, `Mods\shared\UEHelpers\UEHelpers.lua`, `Mods\mods.txt`) is already in place for third-party mods to share.
- **Coexistence guarantees**:
  - Flight control uses only its reserved folders (`AC8MouseAim`, `AC8SourceInit`) with per-mod `enabled.txt` flags and **never overwrites your `mods.txt`**.
  - Launch, exit cleanup, upgrades, disabling, and recovery **never overwrite, migrate, back up, or delete third-party mod files**.
  - A pre-existing `steam_appid.txt` containing `2288340` is reused and preserved on exit.

---

## 4. Upgrading from v2.5.4.2 or Earlier Candidates

1. Exit the game and let the old launcher finish cleanup (run `Cleanup-Offline.cmd` in the old folder if interrupted).
2. Extract `AC8-Integrated-Mod-v2.6.0.0-Portable.zip` into a **fresh folder** (do not overwrite the old folder).
3. **Preserve settings**: Copy only `MouseAim-Settings.ini` and `Keybindings.ini` from the old root folder to the new root folder.
4. Run `Prepare-Runtime.cmd` (if official `UE4SS 4.0.0` is already in your game folder, you can run `Prepare-Runtime.ps1 -InstallGameRoot "<GameRoot>"` to verify and reuse it locally without downloading).
5. Open the new `AC8 Integrated.exe`, click **保存设置**, and replace the old Steam launch option with the new line.
6. Existing shared UE4SS and third-party mods remain untouched in place.

---

## 5. Disabling & Returning to Vanilla

- **Disable flight control only (keeps shared UE4SS & third-party mods)**: After exiting the game, click **停用 Mod／恢复原版启动** or run `Disable-Mod.cmd`. Shared UE4SS and third-party mods are not modified. Re-enable with `Enable-Mod.cmd`.
- **Return to clean vanilla (required before online/protected play)**: Clear the Steam launch option, remove all third-party mods, and uninstall the shared UE4SS runtime (Section 6) so no `dwmapi.dll` or `ue4ss\` remains in `Game\Binaries\Win64\`. `CheckOriginal` refuses to certify vanilla launch while `dwmapi.dll` is present.

---

## 6. Complete Uninstallation

| Ownership | Files / Folders | Removal |
| --- | --- | --- |
| **Portable package** | Extracted `AC8-Integrated-Mod-v2.6.0.0-Portable` folder | Clear Steam launch option, keep any desired logs/configs, then delete the folder |
| **Flight-control leftovers** | `ue4ss\Mods\AC8MouseAim`, `ue4ss\Mods\AC8SourceInit`, `ue4ss\AC8SourceInit-owner.txt` | Cleaned automatically on exit; use `Recover-Cleanup.cmd` if interrupted (never touches shared UE4SS or third-party mods) |
| **Shared UE4SS runtime** | `dwmapi.dll`, `ue4ss\UE4SS.dll`, `UE4SS-settings.ini`, `Mods\shared\UEHelpers\`, `ue4ss\ac8-shared-runtime.json` | **Keep** if other mods still use UE4SS; otherwise run the explicit command below |
| **Third-party mods** | `IoStoreLoaderMod`, skin/weapon packs, etc. | Remove manually per each author's instructions |

**Explicit shared UE4SS uninstall** (remove all third-party mods first):
```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Recover-Cleanup.ps1 -UninstallSharedRuntime -Interactive
```
It verifies our ownership ledger (`ac8-shared-runtime.json`), confirms unmodified DLL hashes and zero third-party mods in `ue4ss\Mods\`, backs up, and removes only our provisioned shared runtime files.

---

## 7. In-Game Controls & Features

Use **Expert controls** and **third-person view** in game:

- `F4`: Switch **WAR** (default) / **PEACE** flight control.
- `F8` / `F9`: Toggle mouse flight assistance / recenter (`F8` does not uninstall).
- `F2`: Toggle HMD targeting (off by default each launch; weapons still lock normally).
- `F3` / Hold `C`: Toggle native vs. far camera / free look (rebindable via **键位设置**).
- `F7` / `Alt+F7`: Toggle HUD / toggle independent gun-cross boresight.
- `F1` / `F10`: Open in-game settings panel / reload `MouseAim-Settings.ini`.
- `Ctrl+Page Up / Down / Home`: Adjust or reset sensitivity for the current session; edit `MouseAim-Settings.ini` while closed for persistent changes.
- **Missile options**: Mouse flight only by default; select presets or any of 12 individual checkboxes in the GUI and save.

Detailed guides: [Installation & Removal](docs/en/INSTALL.md) · [Keys](docs/en/KEYBINDINGS.md) · [HMD](docs/en/HMD.md) · [Camera](docs/en/CAMERA.md) · [Limitations](docs/en/LIMITATIONS.md).

---

## 8. Troubleshooting

- **`RUNTIME_REQUIRED`**: Run `Prepare-Runtime.cmd` once (or `Prepare-Runtime.ps1 -ArchivePath` with official `UE4SS_v4.0.0.zip`).
- **Download failure**: `Prepare-Runtime.cmd` retries 3 times; if GitHub is unreachable, download [UE4SS_v4.0.0.zip](https://github.com/UE4SS-RE/RE-UE4SS/releases/download/v4.0.0/UE4SS_v4.0.0.zip) manually and use `-ArchivePath`.
- **`LOADER_CONFLICT`**: The status bar lists the exact conflicting filename(s). Run `Cleanup-Offline.cmd` for interrupted sessions; inspect partial/mismatched UE4SS manually (the tool refuses to overwrite unknown loaders).
- **`GAME_BUILD` mismatch**: Verify the Steam Build ID and `AceCombat8.exe` path.
- **Slower startup**: Slower startup latency is a known follow-up investigation item and does not affect in-flight control once loaded.
- **Logs**: Archived after exit under `sessions\<latest>\` (`UE4SS.log`, `runtime-copy\Mods\AC8MouseAim\Scripts\mouse-aim-status.txt`, `Logs\MouseAim-*.log`). Redact personal paths and never upload savegames or full `sessions` folders.

---

## 9. Security & Compatibility Status

- **Verified**: Full isolated automated test suite (external runtime verification, first-time persistent shared install, offline upgrade reuse, `UE4SS 3.0.1-1152` reuse without overwrite/downgrade, 4,095 missile combinations, third-party mod coexistence, disable preserving shared UE4SS, uninstall protection & clean shared uninstall, partial/mixed/tampered DLL refusal, GUI & cleanup regressions). Supported Steam builds: `27079173`, `26581806`, `26002268`, `25201480`.
- **Pending live coverage**: Extended live-game multi-mod load-order acceptance under `UE4SS 4.0.0` (with `IoStoreLoaderMod`, skin packs, and weapon mods together) and root-cause investigation of startup latency remain open for live community feedback.
- **Boundary**: Strictly for offline single-player campaign use. No anti-cheat bypass guidance is provided, and no guarantee of online compatibility or account safety is made.

---

## Credits & License

Based on [CreeperUX v2.5.3](https://github.com/CreeperUX/AC8-Integrated-Mod/releases/tag/v2.5.3). Thanks to [andyraptor007](https://github.com/CreeperUX/AC8-Integrated-Mod/issues/13) for Build 26581806 compatibility data, and to FletcherMiya, bakasayaka, and other contributors. Maintained by Tenryu0, with development, automated testing, and documentation assistance from OpenAI Codex and Antigravity.

[MIT License](LICENSE) · [Third-Party Notices](THIRD_PARTY_NOTICES.md) · [Changelog](CHANGELOG.md)

## License scope

[MIT + NO CLAUDE (MITNC-1.0)](LICENSE-MITNC) applies to new original contributions solely owned by Tenryu0 introduced after commit `3005fd05d153356e31d16f031a80203f175132e4`. Section 2 excludes Anthropic and other defined parties while preserving independent users’ choice of tools for their own purposes. Prior versions, upstream code, third-party contributions and game assets retain their existing terms.
