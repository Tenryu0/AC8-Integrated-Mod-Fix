$ErrorActionPreference='Stop'
if(Get-Process AceCombat8 -ErrorAction SilentlyContinue){throw 'Close AC8 before setup.'}
$root=$PSScriptRoot
. (Join-Path $root 'Install-Common.ps1')
. (Join-Path $root 'Cleanup-Core.ps1')
Assert-AC8PortableLayout $root
$data=Get-AC8DataRoot $root
. (Join-Path $root 'Discover-Installations.ps1')
$found=Find-AC8Installations
Write-Host 'AC8 安装向导：游戏根目录、Win64 目录和 AceCombat8.exe 路径均可。'
while($true){
 if($found.GamePath){
  $inputPath=Read-Host "按 Enter 使用自动找到的位置，或粘贴游戏路径（Q 取消）：$($found.GamePath)"
  if(!$inputPath.Trim()){$inputPath=$found.GamePath}
 }else{$inputPath=Read-Host '粘贴游戏路径（可带引号；输入 Q 取消）'}
 if($inputPath.Trim() -ieq 'Q'){Stop-AC8Problem 'CANCELLED' '已取消安装。' '准备好游戏路径后可重新运行 Setup.cmd。'}
 try{$gameRoot=Resolve-AC8GameRoot $inputPath;break}catch{
  if($_.Exception.Data['AC8Code'] -ne 'GAME_PATH'){throw}
  Write-Host $_.Exception.Message -ForegroundColor Yellow
  Write-Host $_.Exception.Data['AC8Hint']
 }
}
Write-Host "已识别游戏根目录：$gameRoot"
Assert-AC8PackageLocation $root $gameRoot
$exe=Join-Path $gameRoot 'Game/Binaries/Win64/AceCombat8.exe'
if(!(Get-AC8GameBuild $exe)){
 Stop-AC8Problem 'GAME_BUILD' '游戏版本与本包适配版本不一致。' '本包适配 Build 25201480、26002268、26581806、27079173 和 27524536。请核对 Steam 游戏版本与发布说明。'
}
& (Join-Path $root 'Check-Package.ps1') -PackageRoot $root
$sessionPath=Join-Path $data 'active-session.json'
if(Test-Path -LiteralPath $sessionPath){
 $session=Get-Content -LiteralPath $sessionPath -Raw -Encoding UTF8 | ConvertFrom-Json
 if($session.Win64 -ne (Join-Path $gameRoot 'Game/Binaries/Win64')){Stop-AC8Problem 'OLD_SESSION' '此包还记录着另一游戏路径的未完成会话。' '先运行 Cleanup-Offline.cmd 完成原路径清理，再修改安装路径。'}
 & (Join-Path $root 'Launch-Offline.ps1') -CleanupOnly
}
Repair-AC8ResidualsInteractive $root $gameRoot
Assert-AC8WriteAccess $data
Assert-AC8WriteAccess (Join-Path $gameRoot 'Game/Binaries/Win64')
$steam=$found.SteamPath
if(!$steam){$steam=(Read-Host '未自动找到 Steam，请粘贴 steam.exe 的完整路径').Trim().Trim('"')}
if(!$steam -or !(Test-Path -LiteralPath $steam -PathType Leaf) -or [IO.Path]::GetFileName($steam) -ine 'steam.exe'){Stop-AC8Problem 'STEAM_PATH' '未找到有效的 steam.exe。' '请填写 Steam 程序文件路径，不是 steamapps 游戏库目录。'}
$steam=[IO.Path]::GetFullPath($steam)
$features=& (Join-Path $root 'Choose-Features.ps1') -SelectOnly
if(Test-Path -LiteralPath (Join-Path $root 'runtime-dependencies.json') -PathType Leaf){
 $sharedResult=Install-AC8SharedRuntime -PackageRoot $root -GameRoot $gameRoot
 Write-Host $sharedResult.Message
}
$option=Save-AC8SetupSettings $root $gameRoot $steam $features
Write-Host '设置已保存。请将以下整行粘贴到 Steam → AC8 → 属性 → 通用 → 启动选项：'
Write-Host $option
Write-Host '然后从 Steam 或 Start.cmd 启动。发生云存档冲突时，请选择要保留的进度。'
Write-Host 'Steam 启动选项还需手动粘贴。普通游玩不需要 Python 或 NumPy。'
