[CmdletBinding()]
param(
    [string]$Version,
    [string]$Notes,
    [switch]$Publish,
    [switch]$DryRun,
    [switch]$Menu
)
$ErrorActionPreference = 'Stop'
Push-Location -LiteralPath $PSScriptRoot
try {
    if ($Menu) {
        if ($DryRun -or $Publish -or $Version -or $Notes) { throw '菜单模式不能与命令行参数混用。' }
        Write-Host '1. 本地构建和打包   2. 只读预览   3. 正式发布   0. 退出'
        switch (Read-Host '请选择模式') {
            '0' { exit 0 }
            '1' { $Publish = $false; $DryRun = $false }
            '2' { $DryRun = $true }
            '3' { $Publish = $true }
            default { throw '无效的模式' }
        }
        $Version = Read-Host '版本号（四段数字，回车使用 version.json）'
        if ($Publish) { Write-Host '将按版本自动读取 docs/RELEASE-v<版本>.md，确认前请核对全文。' }
    }
    if (!(Get-Command python -CommandType Application -ErrorAction SilentlyContinue)) {
        throw '请安装 Python 3.13 并加入 PATH。'
    }
    $options = @('-B','-X','utf8','scripts/release.py')
    if ($Version) { $options += "--version=$Version" }
    if ($Notes) { $options += "--notes=$Notes" }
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
