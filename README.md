# AC8 Integrated Mod v2.5.4.1

**社区独立维护版 · Windows x64 · Steam Build 26581806**　[English](README.en.md)

仅限《ACE COMBAT 8》离线单人战役，禁止用于在线或多人游戏。Tenryu0 独立维护本项目，与 CreeperUX 的官方发布无关。

## 快速开始

1. 从[社区发布页](https://github.com/Tenryu0/AC8-Integrated-Mod-Fix/releases)下载对应版本的 `Portable.zip`。关闭游戏并等旧会话清理完成，将完整 ZIP 解压到游戏目录外的新文件夹。
2. 首次联网运行 `Prepare-Runtime.cmd` 获取并校验 UE4SS。内置功能无需另装前置 Mod。
3. 打开 `AC8 Integrated.exe`，确认游戏与 Steam 路径，选择功能并**保存设置**。将整行启动选项粘贴到 Steam → AC8 → 属性 → 通用 → 启动选项。
4. 从 Steam 启动，推荐专家操纵与第三人称。退出游戏后等待控制台清理完毕。升级或移动便携目录后重新保存并替换启动选项。

## 功能

| 功能 | 使用方法 |
| --- | --- |
| 鼠标飞控 | 移动圆环指定方向，键盘可接管。F4 切换 WAR（默认）与 PEACE，F8 开关飞控，F9 回中 |
| 头瞄和相机 | F2 开关头瞄，按住 C 自由观察，F3 切换原生与拉远机位 |
| HUD 与设置 | F1 查看面板，F7 开关 HUD，Alt+F7 切换机头参考准星。可自定义键位、灵敏度和飞行记录 |
| 导弹增强 | 默认仅鼠标飞控。可选仅比例制导、完整强化，或独立勾选 12 项。退出游戏后更改，下次启动生效 |
| 附加 Mod | 用启动器管理 ZIP 或文件夹。加载开关默认关闭，只启用可信文件 |

[安装、配置、日志与卸载](docs/INSTALL.md) · [游戏内设置](docs/IN-GAME-SETTINGS.md) · [按键](docs/KEYBINDINGS.md) · [自定义键位](docs/CUSTOM-KEYBINDINGS.md) · [附加 Mod](docs/EXTRA-MODS.md) · [已知限制](docs/LIMITATIONS.md) · [改动记录](CHANGELOG.md)

## 维护与署名

以 [CreeperUX 原版 v2.5.3](https://github.com/CreeperUX/AC8-Integrated-Mod/releases/tag/v2.5.3) 为基础。感谢 [andyraptor007](https://github.com/CreeperUX/AC8-Integrated-Mod/issues/13) 提供 Build 26581806 兼容资料和飞控实机记录，感谢 FletcherMiya、bakasayaka 及其他贡献者。Tenryu0 主导维护与验收，OpenAI Codex 辅助开发、自动化测试及文档编写。

[MIT 许可证](LICENSE) · [第三方组件与许可](THIRD_PARTY_NOTICES.md) · [维护者构建指南](https://github.com/Tenryu0/AC8-Integrated-Mod-Fix/blob/main/RELEASE.md)
