[CmdletBinding()]
param(
    [string]$Version,
    [string]$Notes,
    [string]$BuildDir,
    [switch]$Publish,
    [switch]$DryRun,
    [switch]$Menu
)
$ErrorActionPreference = 'Stop'
Push-Location -LiteralPath $PSScriptRoot
try {
    if ($Menu) {
        if ($DryRun -or $Publish -or $Version -or $Notes -or $PSBoundParameters.ContainsKey('BuildDir')) { throw '菜单模式不能与命令行参数混用。' }
        Write-Host '1. 本地构建和打包   2. 只读预览   0. 退出'
        Write-Host '3. 重新构建并正式发布   4. 发布已完成实机验收的本地构建'
        switch (Read-Host '请选择模式 (0-4)') {
            '0' { exit 0 }
            '1' { $Publish = $false; $DryRun = $false }
            '2' { $DryRun = $true }
            '3' { $Publish = $true }
            '4' {
                $Publish = $true
                $BuildDir = (Read-Host '请粘贴已验收的 dist\release-... 目录或 ZIP 路径').Trim().Trim('"')
                if (!$BuildDir) { throw '未指定验收包，已停止。' }
            }
            default { throw '无效的模式' }
        }
        if (!$BuildDir) { $Version = Read-Host '版本号（四段数字，回车使用 version.json）' }
        if ($Publish) { Write-Host '将按版本自动读取 docs/RELEASE-v<版本>.md，确认前请核对全文。' }
    }
    if ($PSBoundParameters.ContainsKey('BuildDir') -and (!$Publish -or [string]::IsNullOrWhiteSpace($BuildDir))) {
        throw '请同时指定 -Publish 和非空的 -BuildDir 验收包路径。'
    }
    if (!(Get-Command python -CommandType Application -ErrorAction SilentlyContinue)) {
        throw '请安装 Python 3.13 并加入 PATH。'
    }
    $options = @('-B','-X','utf8','scripts/release.py')
    if ($Version) { $options += "--version=$Version" }
    if ($Notes) { $options += "--notes=$Notes" }
    if ($BuildDir) {
        $resolved = (Get-Item -LiteralPath $BuildDir -ErrorAction Stop).FullName
        $options += "--build-dir=$resolved"
    }
    if ($Publish) { $options += '--publish' }
    if ($DryRun) { $options += '--dry-run' }
    & python @options
    if ($LASTEXITCODE) { throw "发布工具已停止，退出码 $LASTEXITCODE。请检查上方错误。" }
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 1
} finally {
    Pop-Location
}
