## 中文

**非官方社区兼容性修复 · Steam Build 26581806 · Windows x64 · 仅限离线单人战役。**

r2 修复自动定位遇到失效盘符时中止的问题。启动器会跳过失效 Steam 库，并将路径和原因写入 diagnostics。

本版基于 CreeperUX 的 AC8 Integrated Mod v2.5.3，增加第二赛季游戏版本识别及对应的原生兼容检查，保留 WAR 鼠标飞控、键盘接管、配置和准星。便携包使用自己的文件清单和部署路径，避免上游旧版修复或重装覆盖本次 DLL。

Windows MSVC 构建、24 项原生回归、DLL 加载检查以及安装和清理的自动化测试均已通过。**本版尚未完成游戏内实机验证**。F2 头瞄选目标和 F3 原生相机均通过自动化校验，仍需在 Build 26581806 的游戏内确认。签名或实时数据校验失败时，相关功能安全拒绝，保留原版选择或视角。F3 的 Camera Actor 地址仍为待验证候选值。

### 安装与卸载

1. 从本页 **Assets** 下载 `AC8-Integrated-Mod-v2.5.3-26581806-unofficial-r2-Portable.zip` 及对应的 `.zip.sha256`。可用 PowerShell 的 `Get-FileHash -Algorithm SHA256 -LiteralPath '<ZIP 路径>'` 核对 ZIP。
2. 完全退出游戏和旧版 Mod 会话。把 ZIP 解压到游戏目录外，运行 `Prepare-Runtime.cmd`。此步骤需联网，从 RE-UE4SS 官方发行包获取并校验固定版本的两个 DLL。
3. 打开 `AC8 Integrated.exe` 或运行 `Setup.cmd`。核对自动发现的 Steam 与游戏路径，也可手动选择。
4. 保存设置，把生成的整行内容粘贴到 Steam → AC8 → 属性 → 通用 → 启动选项。启动离线单人战役，退出后等待会话清理完成。
5. 停用时先退出游戏，再运行 `Disable-Mod.cmd`。卸载时清除 Steam 启动选项，保留需要的设置与日志，然后删除便携目录。

如果系统缺少 VC++ x64 运行库，请使用微软官方安装程序。中文详细教程、日志位置和恢复方法见压缩包内的 `docs/INSTALL.md`。 [微软 VC++ x64 运行库](https://aka.ms/vs/17/release/vc_redist.x64.exe)

## English

**Unofficial community compatibility fix for Steam Build 26581806 on Windows x64. Offline single-player campaign only.**

r2 skips unavailable drives and stale Steam libraries during discovery. Skipped paths and reasons are written to diagnostics.

Built on CreeperUX’s AC8 Integrated Mod v2.5.3, this release adds Season 2 game identification and native compatibility checks. It retains WAR mouse steering, keyboard takeover, configuration, and the reticle. The portable package verifies and deploys its own files to prevent upstream repair or reinstall operations from reverting the DLL.

The Windows MSVC build, 24 native regression suites, DLL loader check, and automated deployment and cleanup checks passed. **In-game validation of this release is pending.** F2 helmet targeting and F3 native camera behavior passed automated checks and still need a live Build 26581806 campaign test. Their guards retain stock targeting or camera behavior when signatures or live data fail validation. The F3 Camera Actor address remains a candidate.

### Installation and removal

1. Download `AC8-Integrated-Mod-v2.5.3-26581806-unofficial-r2-Portable.zip` and its `.zip.sha256` from **Assets**. Compare the recorded hash with `Get-FileHash -Algorithm SHA256 -LiteralPath '<ZIP path>'` in PowerShell.
2. Exit the game and let any previous mod session finish cleanup. Extract the ZIP outside the game directory, then run `Prepare-Runtime.cmd`. This one-time online step fetches and verifies two pinned DLLs from the official RE-UE4SS release.
3. Run `AC8 Integrated.exe` or `Setup.cmd`. Confirm the detected Steam and game paths or select them manually.
4. Save the settings. Paste the entire generated line into Steam → AC8 → Properties → General → Launch Options. Start an offline single-player campaign and let cleanup finish after quitting.
5. To disable the mod, exit the game and run `Disable-Mod.cmd`. To uninstall, clear its Steam launch options, keep any settings or logs you want, and remove the portable folder.

If your system needs the VC++ x64 runtime, use Microsoft’s official installer. The package includes a detailed Chinese guide, cleanup instructions, and diagnostic log locations. [Microsoft VC++ x64 Redistributable](https://aka.ms/vs/17/release/vc_redist.x64.exe)

## 署名与许可证 · Credits and licenses

感谢原作者 **CreeperUX**、Issue #13 社区修复者 **andyraptor007**，以及 FletcherMiya、Brian Hernandez、MinHook 和 RE-UE4SS 的作者与贡献者。保留原项目 MIT 许可证及各组件的独立许可证和署名，详见随包 `LICENSE`、`THIRD_PARTY_NOTICES.md` 和许可证目录。Share Tech Mono 使用作者发布的原版，字体及其 OFL 通知随包提供。UE4SS 的二进制由安装器从官方发行包获取，避免由本项目再分发涉及 Epic 条款的上游运行库。 [原项目 v2.5.3](https://github.com/CreeperUX/AC8-Integrated-Mod/releases/tag/v2.5.3) · [社区修复 Issue #13](https://github.com/CreeperUX/AC8-Integrated-Mod/issues/13)

Thanks to **CreeperUX**, community fix author **andyraptor007**, FletcherMiya, Brian Hernandez, and the MinHook and RE-UE4SS contributors. The archive preserves the original MIT license, component-specific licenses, and attribution notices. The package includes the author-distributed Share Tech Mono font with its OFL notice. The installer obtains the UE4SS binaries from the official distribution because part of the upstream runtime is subject to separate Epic terms. [Upstream v2.5.3](https://github.com/CreeperUX/AC8-Integrated-Mod/releases/tag/v2.5.3) · [Community fix, Issue #13](https://github.com/CreeperUX/AC8-Integrated-Mod/issues/13)
