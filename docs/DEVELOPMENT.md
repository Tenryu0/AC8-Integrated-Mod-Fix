# 构建第二赛季便携版

在 Windows x64 上安装 Visual Studio 2022 Build Tools 的 C++ x64 工具链、Windows SDK 10.0.26100.0 和 Python 3.13。社区验证使用 MSVC 14.44.35207，构建脚本会使用当前 x64 开发环境或通过 `vswhere` 定位已安装的工具链。构建和自动化测试无需安装游戏。

在本修复版源码根目录用 Windows PowerShell 5.1 执行以下命令。固定输入放在 `native/test-runtime`，生成文件放在 `dist`。

```powershell
$ErrorActionPreference = 'Stop'
$work = 'native/test-runtime/release-inputs'
$shareName = 'AC8-Integrated-v2.5.3-share'
New-Item -ItemType Directory -Path $work -Force | Out-Null
$shareZip = Join-Path $work "$shareName.zip"
$shareUrl = "https://github.com/CreeperUX/AC8-Integrated-Mod/releases/download/v2.5.3/$shareName.zip"
Invoke-WebRequest -UseBasicParsing -Uri $shareUrl -OutFile $shareZip
if ((Get-FileHash -LiteralPath $shareZip).Hash -ne '3C3C0A8F371FB90251EEBC9A7F95FD8EAA1D2B5D3F6F085A2F39E98D42D739F8') {
    throw 'Upstream ZIP hash mismatch.'
}
Expand-Archive -LiteralPath $shareZip -DestinationPath $work -Force

$redist = (Get-Content -LiteralPath 'runtime-dependencies.json' -Raw | ConvertFrom-Json).visual_cpp_redistributable
$redistFile = Join-Path $work 'VC_redist.x64.exe'
Invoke-WebRequest -UseBasicParsing -Uri $redist.url -OutFile $redistFile
if ((Get-FileHash -LiteralPath $redistFile).Hash -ne $redist.sha256) {
    throw 'Microsoft Visual C++ Redistributable hash mismatch.'
}

.\native\build.cmd
if ($LASTEXITCODE) { throw 'MouseAim build failed.' }
.\native\launcher\build.cmd
if ($LASTEXITCODE) { throw 'Launcher build failed.' }

python -X utf8 scripts/build-package.py `
    --runtime-root (Join-Path $work "$shareName/payload") `
    --vc-redist $redistFile
if ($LASTEXITCODE) { throw 'Portable package build failed.' }
```

打包器从原发布包中只读取已固定 SHA-256 的 UE4SS 和加载器文件，另外复制本次生成的 `ac8_mouse_aim_010.dll` 和启动器。`--vc-redist` 提供微软签名的 x64 运行库安装程序。运行库安装程序存放在 `redist`，离线启动脚本只部署 `payload` 内的会话文件。

输出包括 `AC8-Integrated-Mod-v2.5.3-26581806-unofficial-r1-Portable.zip` 和对应的 `.zip.sha256`。每次打包从实际文件生成 `package-info.json`、`payload-manifest.json` 和 `FILES.sha256`，运行 `Check-Package.ps1`，并回读 ZIP 验证文件内容。重复构建时使用新的 `--output` 路径，或者归档上次输出后再构建。

`.github/workflows/portable.yml` 在 `windows-2022` Runner 上调用同一套构建脚本，选用 MSVC 14.44 和 Windows SDK 10.0.26100.0。将修复版提交到有写权限的仓库后，可在 Actions 中运行工作流。构建成功后，在对应运行的 Artifacts 中下载源码 ZIP、Windows x64 DLL、便携 ZIP 和校验文件。

`native/test.cmd` 运行原生回归套件。便携安装、版本门和恢复验证位于 `tests/Test-PortableCompatibility.ps1`。游戏内人工测试清单见 [测试报告](TEST-REPORT-26581806.md)。
