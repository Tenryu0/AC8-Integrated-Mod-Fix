# Build 26581806 兼容性测试报告

版本 **AC8 Integrated Mod v2.5.3-26581806-unofficial-r1**。基线为 CreeperUX v2.5.3 提交 `7ca2409082f4d2136dc1005d04ab8342bf2f7d95`。测试使用独立的临时目录、虚拟游戏目录和存档样本，未启动实际游戏。

## 版本依据

| 字段 | Issue #13 的实测值 |
| --- | --- |
| Steam App ID / Build ID | `2288340` / `26581806` |
| 路径 / 大小 | `Game/Binaries/Win64/AceCombat8.exe` / `551534192` 字节 |
| PE TimeDateStamp / SizeOfImage / ImageBase | `0x6AF3D2BA` / `0x215F4000` / `0x140000000` |
| SHA-256 | `388CF1CD0E9EF5C4ED3D447451C3E203DC3BF93AABB93E23948C1D5DF0AE608F` |

GitHub 上的公开记录分别交叉确认了 App ID 和 2026 年 12 月 1 日的 Steam Build。开发环境未取得该游戏 EXE，PE 字段、长度和完整哈希引自 Issue #13 正文。已读正文，附件独立下载未通过当前网络策略。两组旧版身份与原 v2.5.3 源码一致。 [Issue #13](https://github.com/CreeperUX/AC8-Integrated-Mod/issues/13) · [App ID 记录](https://github.com/ValveSoftware/Proton/issues/10198) · [Build 记录](https://github.com/RivaTesu/ac8-save-editor/issues/6)

## 编译与静态检查

- 源码审计、资源生成一致性、中文链接、本地化、PowerShell 语法和工作流语法通过。
- 本地 LLVM-MinGW 试验编译生成 AMD64 PE32+ C++ DLL。验证 22 个原生导出和固定版本 UE4SS 的 6 个导入。Wine 加载探针能加载 DLL 并解析导出，探针不执行 UE4SS 的游戏初始化。
- 本地交叉编译器未能在故意触发无效读取的探针中保留所需的 Windows SEH 行为。交叉 DLL 仅用于测试工具链和打包流程。正式构建工作流使用 Windows x64 MSVC。
- Windows Actions 的 `checks/` 会记录当前产物的 SHA-256、导入表、导出表和原生回归结果。ZIP 内 `package-info.json`、`payload-manifest.json`、`FILES.sha256` 和 `docs/SOURCE-SNAPSHOT.json` 由打包器从实际产物计算。

## 自动化测试

| 环节 | 结果 |
| --- | --- |
| 游戏识别 | 通过临时目录测试三组支持的 EXE 哈希，以及未知或缺失 EXE 拒绝。真实 EXE 哈希和 Steam 进程由夹具模拟。 |
| Steam 与设置 | Steam 库自动发现 9 个场景、安装提示与错误处理 13 个场景、GUI 后端 12 个场景通过。WAR 默认、旧模式迁移、灵敏度和自定义键位的复用由夹具验证。 |
| 部署与恢复 | 23 个清理场景通过，覆盖正常退出、中断、目录归属、停用与原版恢复入口、日志归档和存档字节比对。未启动实际 Steam 或游戏。 |
| 便携隔离与清单 | 打包和解包测试覆盖 150 条原生源码摘要、27 条载荷摘要及 ZIP 全文件校验。旧缓存不回滚，改动后的 DLL 被拒绝。 |
| 飞控、头瞄与视角 | 24 个 Windows x64 交叉编译原生套件在 Wine 通过，覆盖头瞄、视角和过场恢复。7 个 Python/Lua 脚本通过。核心签名和默认设置文件与 v2.5.3 相同。 |

Windows WPF 界面、直接 `.cmd` 调用、原工具链编译和加载冒烟结果以 Windows Actions 实际运行记录为准。

## 仍需进入离线单人战役验证

1. WAR 鼠标指向、滚转/偏航、键盘接管和松键恢复。对照原键位与灵敏度，测试 F4、F8、C、自定义按键和准星。
2. F2 在第二赛季任务中的注册、选择和关闭后恢复。对照 `pawn+0x1AE8`、`component+0x750/0x870/0x878` 的反射样本和实际候选数组。
3. F3 的注册与切换，以及按住 C、过场、重生、暂停或退回机库后的原生视角恢复。相机 Actor `0x3FCD550` 是待验证的候选地址。安装时先校验它的 7 字节指纹和 Vtable 槽 241，运行时要求实时数据合理。沿用的结构偏移 `pawn+0x1A0`、`root+0x220`、`manager+0x14A0/0x14D0` 待实机确认。
4. 分别在 F2 拒绝、F3 拒绝的情况下复测鼠标主飞控。检查 `mouse-aim-status.txt`、`MouseAim-*.log` 和 `UE4SS.log`。 [日志位置与报错说明](INSTALL.md)

Issue #13 的作者在该 Build 实测恢复了鼠标主飞控。该记录适用于其社区构建。本修复版的实机表现仍待验证。
