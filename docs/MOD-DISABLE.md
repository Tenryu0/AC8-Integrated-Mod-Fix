# 快捷停用与恢复原版

1. 正常退出游戏并等待控制台清理结束。
2. 双击便携包里的 `Disable-Mod.cmd`，或点击图形界面中的 **「停用 Mod／恢复原版启动」**。脚本会检查当前游戏进程、已知会话与飞控残留，写入 `mod-disabled.flag` 停用飞控，同时**完整保留游戏目录内的共享 UE4SS 与所有第三方 MOD**。
3. **只卸载飞控（保留其他 MOD）**：清空 `Steam → AC8 → 属性 → 通用 → 启动选项`，留存需要的个人配置与日志后，直接删除便携包目录即可。
4. **恢复纯净原版（联机前必做）**：只要游戏 `Game\Binaries\Win64\` 中仍存在共享 `dwmapi.dll`，`Start-AC8-From-Steam.cmd` 中的 `CheckOriginal` 检查就会拒绝放行原版受保护启动（防止误带加载器进入多人模式）。进入多人联机前，请先停用飞控、清空 Steam 启动选项、手动移除所有第三方 MOD，再运行 `Recover-Cleanup.ps1 -UninstallSharedRuntime -Interactive`（或手动移除 `dwmapi.dll` 与 `ue4ss\`），确认无加载器残留。

要恢复飞控离线启动，请在游戏退出后使用 `Enable-Mod.cmd`（或 GUI **「恢复离线 Mod」**）。

上次会话中断时运行 `Cleanup-Offline.cmd`。会话记录丢失且仍有本工具飞控残留时，使用 `Recover-Cleanup.cmd` 确认归属并备份清理（绝不删除共享 UE4SS 或第三方 MOD）。[完整安装与卸载指南](INSTALL.md) · [恢复工具](CLEANUP.md)
