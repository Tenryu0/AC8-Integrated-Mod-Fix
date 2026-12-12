# AC8 便携版构建与发布

日常使用可双击仓库根目录的 `release.bat`，选择 1 本地构建、2 只读预览、3 重新构建并发布、4 发布已验收的本地构建，或 0 退出。菜单由 `release.ps1` 提供，版本号留空会使用 `version.json`。默认只在本地工作，脚本不会自动提交或推送分支。

## 首次配置

使用现有仓库。建议在 Windows x64 的短路径下工作，例如 `D:\src\AC8`。保留当前 origin 地址 `https://github.com/Tenryu0/AC8-Integrated-Mod-Fix.git`。

- 安装 Git、Windows PowerShell 5.1、.NET Framework 4.x、Microsoft VC++ x64 运行库及 Python 3.13 x64（最低 3.11，命令为 `python`）。
- 在 Visual Studio 2022 或 Build Tools 安装器中选择“使用 C++ 的桌面开发”，包含 MSVC v143 14.44 x64/x86 工具、Windows SDK 10.0.26100.0 和 vswhere。脚本通过 vcvars64 初始化环境。
- 在仓库根目录执行以下命令。若用虚拟环境，之后先激活它再调用 PowerShell 入口。双击菜单使用系统 PATH 中的 Python。

```powershell
python -m pip install -r requirements-dev.txt
python -B -X utf8 tests/test_release.py
python -B -X utf8 tests/test_release_windows.py
.\release.ps1 -DryRun
```

如本机执行策略禁止运行脚本，可在审核代码后使用 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\release.ps1 -DryRun`。该设置只影响本次进程。

仅发布时需要 GitHub CLI。执行 `gh auth login --hostname github.com` 和 `gh auth status`，确认账号可写入现有仓库、推送标签。Git 的 HTTPS 身份也需要写权限。若版本更新涉及工作流，推送该提交的账号需要工作流写权限。不要在发布说明、代码或命令中填写令牌。

## 推荐流程

社区维护版使用四段数字，可带 v 前缀，例如 2.5.4.1。每段范围 0–65534。保留三段式和带后缀的历史版本解析。Steam Build ID 单独维护。

```powershell
# 1. 仅展示计划，不下载、写文件、编译或上传
.\release.ps1 -Version 2.5.4.1 -DryRun

# 2. 同步本地版本并构建
.\release.ps1 -Version 2.5.4.1

# 3. 复查变更和输出
git status --short
git diff
```

指定新版本会修改版本文件、便携验证状态、玩家说明、中英文 README、安装与开发文档、原生飞控日志中的版本和便携测试的预期版本。启动器由 assembly-info.py 保留第四段版本号。便携工作流直接读取 version.json。游戏 Build、支持的哈希、验收状态、历史发布记录和控制器算法版本不变。构建失败后已同步的版本保留，修正问题后运行 `.\release.ps1` 即可重试。

每次开发同步撰写双语发布说明 `docs/RELEASE-v<版本>.md`，例如 [v2.5.4.1](docs/RELEASE-v2.5.4.1.md)。首行使用包含完整标签的 Markdown 一级标题，下面提供中英文正文。发布时自动定位该文件，缺失、空白或标题版本不符时停止。需要指定其他 Markdown 时可传 `-Notes`，仍需保留对应版本文件，指定的说明也必须匹配。相对路径以仓库根目录为准。自行审核、提交并推送修改，确保本地 main 与 origin/main 位于同一提交。遵守 AGENTS.md 的署名约定。

```powershell
# 4. 只读检查发布条件，需要联网
.\release.ps1 -Publish -DryRun

# 5. 重新构建、测试，显示摘要并等待确认
.\release.ps1 -Publish
```

发布前检查 origin 读写地址、分支、工作区（含未跟踪文件）、远端提交、本地及远程标签、GitHub 权限和已有 Release（含可见草稿）。发布模式要求版本已同步。终端展示标题、说明全文、提交、待上传文件和 SHA256。**等确认提示出现后，手动输入完整标签（如 `v2.5.4.1`）再按回车。** 大小写和空格都必须完全匹配。直接回车、标签不符或中断均停止发布。Windows 上直接读取当前控制台，提示出现前的排队输入会被清除。不要重定向输出或通过管道传入标签。确认后再次核对提交、说明和附件，创建本地标签、单独推送该标签，无后缀四段版创建 **GitHub 正式版**，三段或带后缀的版本沿用预发布模式。只上传 ZIP 和 .zip.sha256，随后检查远程附件摘要。不会覆盖、编辑或删除已有 Release。GitHub Actions 的 portable.yml 仅供手动构建和核验，不会因标签推送重复打包。发布操作统一由本地入口在人工确认后执行。

## 复用实机验收过的安装包

1. 完成版本修改、审核、提交和同步。在干净的 `main` 上用选项 1 按当前版本构建。记录终端输出的构建目录、源码提交和 ZIP SHA256。对该 ZIP 的解压副本做游戏内验收，保留原 ZIP 和校验文件。
2. 验收后双击 `release.bat`，选 4，粘贴同一仓库下对应的 `dist\release-...` 目录或 ZIP 路径。不会自动选最新包，也不会在验证失败时回退到重新编译。
3. 核对提交、版本、发布说明和两个附件的 SHA256，特别是 ZIP 是否与验收时记录的一致。只有维护者能判断实机验收是否通过。确认前后均验证构建记录和附件，远程及人工确认要求与选项 3 相同。

也可在 PowerShell 中指定同一目录，先替换以下示例目录名。第一条发布预览会联网做只读检查，第二条会进入正式发布确认。

```powershell
$build = '.\dist\release-xxxxxxxx'
.\release.ps1 -Publish -BuildDir $build -DryRun
.\release.ps1 -Publish -BuildDir $build
```

只有完整构建及测试成功、构建前后工作区干净且提交未变时，才会生成同目录的 `build-record.json` 和 Git 本地目录内的 `ac8-verified-builds` 记录。两份都不进入安装包或上传。复用要求两份记录一致，构建提交等于当前 HEAD 和 origin/main，包内版本、游戏 Build、运行库模式、白名单、ZIP 和校验文件的 SHA256 全部匹配。记录只能证明本机工具记录的构建和文件一致，无法替代实机验收或防范本机权限失陷。

旧工具生成的包缺少构建记录，不能补录。更新脚本后请从同步的干净提交重新构建一次并验收。若本次只是在确认时取消发布，保留新工具生成的完整记录和附件，核对并验收后可以用选项 4 继续。

## 包内容与验证

每次生成独立的 `dist/release-*/AC8-Integrated-Mod-v<版本>-Portable.zip` 和同名 `.zip.sha256`。以终端显示“构建验证通过”的目录为准。可以在该目录运行 `Get-FileHash .\*.zip -Algorithm SHA256`，对照校验文件。

- 下载 runtime-dependencies.json 指定的官方 UE4SS ZIP，核对压缩包及两个 DLL 的 SHA256。构建不需要访问玩家的游戏目录。
- 执行源码和本地化检查、native/test.cmd、DLL 加载与导入导出检查、启动器编译、PowerShell 与 Lua 集成测试。任一阶段失败即停止。
- 复用 scripts/build-package.py 的外部运行库模式，按 scripts/portable-files.txt 限定玩家文件。校验包内清单、ZIP 内容、安装部署和清理流程。增删运行文件时同步审查该清单。开发入口、发布说明工具、缓存和调试文件不随包分发。
- 保留内置 Lua、三个预设、自定义分项、附加 Mod 管理和玩家可选日志分析。仅打包 `ue4ss-mods/README.txt`，不携带任何附加 Mod。自动化入口、扫描器及内部文档不属于白名单。
- 安装步骤保持不变。解压后运行 Prepare-Runtime.cmd，再运行 AC8 Integrated.exe 或 Setup.cmd。两份上游 DLL 仍由玩家首次准备时下载。游戏内验证需要独立进行。

## 异常处理

| 现象 | 处理 |
| --- | --- |
| 缺少编译器、SDK 或 Python 模块 | 核对上述具体组件和当前 python 路径，重新打开终端。Linux 只适合预览、Python 测试和已有二进制的打包验证。 |
| 下载或哈希验证失败 | 检查 GitHub 连通性和上游版本。不要关闭 TLS 或跳过校验。 |
| 编译、测试或文件清单失败 | 从第一个错误排查，检查 native/build 和本次输出下的 checks。不要上传失败目录中的残留文件。 |
| 工作区不干净、分支不同步 | 使用 git status 和 git ls-remote origin refs/heads/main 排查。保留本地工作，先完成审核与同步。 |
| 确认无法打开控制台 | 双击 release.bat 或从普通 Windows PowerShell 窗口启动，保持控制台可见，关闭输出重定向。先运行下方独立交互测试。 |
| 无法复用、记录缺失、提交或摘要不符 | 核对所选目录、原本机仓库和提交。不要修改记录或重算校验文件来绕过检查。缺失可信记录时从干净提交重新构建并验收。 |
| 标签、草稿或 Release 冲突 | 核对 git tag、git ls-remote 和 GitHub Releases，选择未使用的新版本。 |
| 标签已创建后断网或上传校验失败 | 远端可能已有标签、草稿或公开附件。先用 gh release view 和 GitHub 页面核实实际状态。脚本不会回滚标签或强制覆盖，禁止盲目重试。 |

## Windows 本地验收清单（保持当前版本，不发布）

在仓库根目录打开 **64 位 Windows PowerShell 5.1**，以下命令在同一窗口依次执行。不要同时运行多个构建。验收全程不使用 `-Publish`，不需要启动游戏。

### 1. 环境与依赖

```powershell
$ErrorActionPreference = 'Stop'
if (![Environment]::Is64BitProcess) { throw '请打开 64 位 PowerShell' }
Get-Command git, python, powershell.exe, cmd.exe
python --version
python -m pip install -r requirements-dev.txt
if ($LASTEXITCODE) { throw '安装依赖失败' }
python -X utf8 -c "import sys,numpy,lupa,PIL; assert sys.version_info >= (3,11)"
if ($LASTEXITCODE) { throw 'Python 版本或依赖不符' }
$finder = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $finder -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs) { throw '未检测到 MSVC' }
$vc = Join-Path $vs 'VC\Auxiliary\Build\vcvars64.bat'
Get-Item $vc, "$env:SystemRoot\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
cmd.exe /d /c "call `"$vc`" 10.0.26100.0 -vcvars_ver=14.44 && where cl && where dumpbin && where rc"
if ($LASTEXITCODE) { throw 'MSVC、dumpbin 或 SDK 检查失败' }
python -B -X utf8 tests/test_release.py
if ($LASTEXITCODE) { throw '自动化工具回归测试失败' }
python -B -X utf8 tests/test_release_windows.py
if ($LASTEXITCODE) { throw 'Windows 发布交互测试失败' }
```

### 2. GitHub 只读授权检查

仅本地构建时可跳过此步。确认 origin 地址与上文一致，最后一条返回 true 表示当前 CLI 账号具备仓库推送权限。实际推送仍受分支及标签保护规则约束。

```powershell
git remote -v
git ls-remote origin refs/heads/main
gh --version
gh auth status --hostname github.com
gh api repos/Tenryu0/AC8-Integrated-Mod-Fix --jq '.permissions.push'
```

### 3. 预览与双击菜单

```powershell
$before = @(git status --porcelain -uall)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\release.ps1 -DryRun
if ($LASTEXITCODE) { throw '预览失败' }
if (Compare-Object -ReferenceObject $before -DifferenceObject @(git status --porcelain -uall)) { throw '工作区状态变化' }
```

从资源管理器双击 release.bat，应停在中文菜单。选择 2 并在版本号处回车，确认只显示预览，按任意键关闭窗口。再次双击选择 0 可退出。菜单不会自动选择发布。只有选项 3 和 4 才进入发布流程，两者均要求逐字确认完整标签。

`tests/test_release_windows.py` 在独立隐藏控制台内调用真实 BAT 和 Windows PowerShell 菜单。临时目录使用模拟包，拦截构建及所有 Git、GitHub 操作。测试预先排入空行和完整标签，确认提示仍在等待，再分别验证选项 3 需要完整输入并按回车、选项 4 拒绝错误标签。无需在实际发布入口试输正确标签。

### 4. 使用当前版本从源码重新构建

```powershell
$version = (Get-Content version.json -Raw -Encoding UTF8 | ConvertFrom-Json).version
$previous = @(Get-ChildItem dist -Directory -Filter 'release-*' -ErrorAction SilentlyContinue | ForEach-Object FullName)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\release.ps1
if ($LASTEXITCODE) { throw '构建失败，停止验收，禁止使用旧包' }
$runs = @(Get-ChildItem dist -Directory -Filter 'release-*' | Where-Object { $_.FullName -notin $previous })
if ($runs.Count -ne 1) { throw '无法唯一确定本次输出' }
$name = "AC8-Integrated-Mod-v$version-Portable"
$zip = Join-Path $runs[0].FullName "$name.zip"
Get-Item 'native\build\ac8_mouse_aim_010.dll', 'native\build\AC8 Integrated.exe', $zip
```

编译前将已有的两个生成文件移入本次输出的 previous 子目录。移走失败、编译返回非零、未生成任一文件、文件为空或 ZIP 内二进制哈希不一致均会中止。脚本不会回退到 previous。出现失败时即使已生成 ZIP，也不能将其视为验收通过。故障模拟由 tests/test_release.py 在临时目录执行，无需破坏现有源码。

### 5. 独立验证 ZIP 和解压内容

```powershell
$expected = (Get-Content -LiteralPath "$zip.sha256" -Raw).Trim()
if ($expected -ne "$((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash)  $name.zip") { throw 'ZIP 校验失败' }
$temp = Join-Path $env:TEMP ([guid]::NewGuid().ToString('N'))
Expand-Archive -LiteralPath $zip -DestinationPath $temp
$root = Join-Path $temp $name
$actual = @(Get-ChildItem -LiteralPath $root -File -Recurse -Force | ForEach-Object { $_.FullName.Substring($root.Length+1).Replace('\','/') })
if (Compare-Object (Get-Content scripts/portable-files.txt -Encoding UTF8) $actual -CaseSensitive) { throw '玩家包目录不符' }
$rows = @(Get-Content (Join-Path $root 'FILES.sha256') -Encoding UTF8)
if ($rows.Count -ne ($actual.Count-1)) { throw '清单数量错误' }
foreach ($row in $rows) {
    if ($row -notmatch '^([0-9a-f]{64})  (.+)$') { throw '清单格式错误' }
    $hash = $Matches[1]
    $file = $Matches[2]
    if ($file -notin $actual -or (Get-FileHash -LiteralPath (Join-Path $root $file)).Hash -ne $hash) { throw "文件校验失败 $file" }
}
foreach ($file in @('AC8 Integrated.exe','payload/Game/Binaries/Win64/ue4ss/Mods/AC8MouseAim/Scripts/ac8_mouse_aim_010.dll')) {
    $built = Join-Path 'native/build' (Split-Path $file -Leaf)
    if ((Get-FileHash -LiteralPath $built).Hash -ne (Get-FileHash -LiteralPath (Join-Path $root $file)).Hash) { throw "二进制不一致 $file" }
}
git status --short
Write-Host "验收通过，共 $($actual.Count) 个文件，解压位置 $root"
```

预期条目数由当前 `scripts/portable-files.txt` 决定。解压目录供复查，验证结束后可自行清理。若要检查首次安装，先完成上述原始文件校验，再在临时解压目录运行 Prepare-Runtime.cmd 和 Check-Package.ps1。准备运行库会新增两个 DLL。
