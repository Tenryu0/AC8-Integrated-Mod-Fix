# 构建第二赛季便携版

在 Windows x64 上安装 Visual Studio 2022 Build Tools 的 C++ x64 工具链、Windows SDK 10.0.26100.0 和 Python 3.13。社区验证使用 MSVC 14.44.35207，构建脚本会使用当前 x64 开发环境或通过 `vswhere` 定位已安装的工具链。构建和自动化测试无需安装游戏。

在本修复版源码根目录用 Windows PowerShell 5.1 执行以下命令。固定输入放在 `native/test-runtime`，生成文件放在 `dist`。

```powershell
$ErrorActionPreference = 'Stop'
$work = 'native/test-runtime/release-inputs'
New-Item -ItemType Directory -Path $work -Force | Out-Null
$zip = Join-Path $work 'UE4SS.zip'
$upstream = (Get-Content runtime-dependencies.json -Raw | ConvertFrom-Json).upstream_archive
Invoke-WebRequest -UseBasicParsing -Uri $upstream.url -OutFile $zip
if ((Get-FileHash -LiteralPath $zip).Hash -ne $upstream.sha256) {
    throw 'Official UE4SS archive hash mismatch.'
}
$runtime = Join-Path $work 'payload'
Expand-Archive -LiteralPath $zip -DestinationPath (Join-Path $runtime 'Game/Binaries/Win64') -Force

.\native\build.cmd
if ($LASTEXITCODE) { throw 'MouseAim build failed.' }
.\native\launcher\build.cmd
if ($LASTEXITCODE) { throw 'Launcher build failed.' }

python -X utf8 scripts/build-package.py --runtime-root $runtime --external-runtime
if ($LASTEXITCODE) { throw 'Portable package build failed.' }
```

打包器用官方固定版本的 UE4SS DLL 验证安装布局，再将本次生成的 `ac8_mouse_aim_010.dll`、启动器和运行库准备脚本写入公开 ZIP。安装时 `Prepare-Runtime.cmd` 从官方发行包获取上游二进制。程序所需的微软 VC++ x64 运行库由系统提供。 [微软官方下载](https://aka.ms/vs/17/release/vc_redist.x64.exe)

输出包括 `AC8-Integrated-Mod-v2.5.3-26581806-unofficial-r1-Portable.zip` 和对应的 `.zip.sha256`。每次打包从实际文件生成 `package-info.json`、`payload-manifest.json` 和 `FILES.sha256`，运行 `Check-Package.ps1`，并回读 ZIP 验证文件内容。重复构建时使用新的 `--output` 路径，或者归档上次输出后再构建。

`.github/workflows/portable.yml` 在 `windows-2022` Runner 上调用同一套构建脚本，选用 MSVC 14.44 和 Windows SDK 10.0.26100.0。将修复版提交到有写权限的仓库后，可在 Actions 中运行工作流。构建成功后，在对应运行的 Artifacts 中下载源码 ZIP、Windows x64 DLL、便携 ZIP 和校验文件。在 `Tenryu0/AC8-Integrated-Mod-Fix` 的 `main` 上手动启用 `publish_release` 可将通过测试的便携 ZIP 和校验文件发布为同一提交的 GitHub Pre-release。

`native/test.cmd` 运行原生回归套件。便携安装、版本门和恢复验证位于 `tests/Test-PortableCompatibility.ps1`。游戏内人工测试清单见 [测试报告](TEST-REPORT-26581806.md)。
