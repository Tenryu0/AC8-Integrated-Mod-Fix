# AC8 Integrated Mod v2.6.0.1 · Build 27524536 适配与隔离核验记录

状态标注：**静态核验通过 · 原生编译与二进制 ABI 验证通过 · 全量自动化与最终 ZIP 端到端隔离通过 · 维护者实机验收通过**

## 一、Steam Build 27524536 静态复核（2026-12-24）

- **Steam 清单（`I:\SteamLibrary\steamapps\appmanifest_2288340.acf`）**：`appid = 2288340`，`buildid = 27524536`，`TargetBuildID = 27524536`，`LastUpdated = 1798090489`（北京时间 `2026-12-24 13:24`）。
- **可执行文件（`Game\Binaries\Win64\AceCombat8.exe`）**：
  - 文件大小：`533,229,168` 字节（较 Build `27079173` 的 `553,301,616` 字节减少约 20 MB，节表变化位于 `.rodata` 节；`.text1` 与 `.data2` 起始 RVA 与代码布局保持一致）。
  - SHA-256：`B44172256587EC1C297AE4984575483CF834CE06B716F1B36A64C5805E4B1634`
  - PE `ImageBase = 0x140000000`，`TimeDateStamp = 0x6B25F8F8`，`SizeOfImage = 0x2047F000`。
- **同日更新的其他游戏文件（只读检查）**：`EasyAntiCheat\Certificates\base.bin`、`pakchunk0-Windows.{pak,sig,ucas,utoc}`、`pakchunk10-Windows.{ucas,utoc}`、`pakchunk20-Windows.{ucas,utoc}`。
- **原生地址与签名核验（只读二进制扫描）**：
  - **主飞控 Yaw 核心指纹（2,323 字节）**：唯一命中 `0x4D29700`，继续动态定位，无需硬编码。
  - **F2 头瞄（`helmet_selection.h`）**：`SelectTarget` 21 字节入口唯一命中 `0x7287250`（函数体 `+0x400` 内保留 `0x750`、`0x870` 偏移）；玩家释放调用点唯一命中 `0x7D65E9C`，其 `rel32` 计算目标精确等于 `0x7287250`。
  - **F3 原生相机（`native_camera.h`）**：经 `vtable[235] == cache` 与 `vtable[241] == update` 双重约束唯一匹配 `vtable = 0xC9DE080`、`update = 0x70B4480`、`cache = 0x48ED0F0`；通过 `.data2` 中 `FNameNativeFuncPtr @ 0xBBEFC20` 解析 `"K2_GetActorLocation"` 直接确认 `actor = 0x3FC9EA0`（`+0x19` 读取 `RootComponent +0x1A0`，随后读取 `FVector +0x220`，零向量回退目标 `0xDC6C318` / `0xDC6C328` 与 27079173 一致）。
  - **Lua `/Script/` 反射符号**：`AC8MouseAim` 与 `AC8SourceInit` 引用的 UE 类名与方法名字符串在 `AceCombat8.exe` 中均存在（字符串存在不代表实机反射行为已验证）。

## 二、最终构建产物（独立输出目录，未改动 v2.6.0.0 正式包）

- 维护分支与工作树：`dev/v2.6.0.1-build-27524536`（`K:\Antigravity_Work\AC8-v2601-Worktree`，基于 `v2.6.0.0` @ `3005fd0`）
- 最终便携包：`K:\Antigravity_Work\AC8-v2601-Dist\AC8-Integrated-Mod-v2.6.0.1-Portable.zip`（`672,449` 字节，SHA-256 `43264DCC39028331EC64BAC817FD44E0335B430588D0C67D0C31ACDE533CA6FC`）
- 校验文件：`K:\Antigravity_Work\AC8-v2601-Dist\AC8-Integrated-Mod-v2.6.0.1-Portable.zip.sha256`
- 原生 DLL `ac8_mouse_aim_010.dll` SHA-256：`32528C92DA600885856F9F7F385B87B7B7EABA811B6858BCF995E2C0CFA11DC0`
- 原生启动器 `AC8 Integrated.exe` SHA-256：`E17204D254DEF386759B92772655CC45B44B8ED9D1243A2740A9BC8900630AE7`

## 三、自动化与只读验证结果

- **静态与二进制检查**：`package-template/*.ps1` 全量 PowerShell AST 语法通过、`generate-hud-theme.py --check` 通过、`Test-NativeBinary.ps1`（AMD64 PE32+、22 Lua 导出、官方 `UE4SS 4.0.0` ABI、VC++ 导入、`LoadLibrary` 冒烟）通过。
- **原生 C++ 测试**：`native\test.cmd` **24/24 PASS**（含 `helmet_tests`、`camera_context_tests` 新增 Build `27524536` 断言）。
- **Python 回归测试**：**16/16 PASS**（含 `test_release.py` 21/21、`test_release_windows.py` 1/1、`test_compatibility_*.py` 39/39、`test_feature_groups.py` 4,095 组合、全部 Lua 模块与导弹模式回归）。
- **PowerShell 回归测试**：**19/19 PASS**（含 `Test-PortableCompatibility.ps1`、`Test-GUI.ps1` 含 `HelpFaq` 弹窗、`Test-GuiLayout.ps1` 16 种无裁剪布局、`Test-InstallUX.ps1`、`Test-Cleanup.ps1`、`Test-Launcher.ps1` 等）。
- **最终 ZIP 全场景教程端到端验证（`Verify-v2601-Tutorial-E2E.ps1`）**：**9/9 PASS**（覆盖干净首次安装、v2.5.x 迁移与配置继承、v2.6.0.0→v2.6.0.1 及重复更新零下载本地复用、12 个第三方 MOD 文件与自定义 `mods.txt` / `UE4SS-settings.ini` SHA-256 零变动、已有 `UE4SS 3.0.1-1152` 禁覆盖复用与卸载保护、残缺/混装拒载、失败原子回滚、停用保留共享运行库、有第三方 MOD 拒绝卸载、移除后干净恢复纯净原版）。
- **真机目录纯只读核验（零写入）**：`LIVE_BUILD=27524536 | RT_STATUS=Compatible | RT_VER=UE4SS4.0.0 | CONFLICTS=0 | MODS=IoStoreLoaderMod,OperationPainter`。

## 四、维护者实机验收结论

2026-12-24，维护者 Tenryu0 确认 `AC8-Integrated-Mod-v2.6.0.1-Portable.zip`（SHA-256 `43264DCC39028331EC64BAC817FD44E0335B430588D0C67D0C31ACDE533CA6FC`）在 Steam Build `27524536` 下实机验收通过并授权发布 `v2.6.0.1`。
