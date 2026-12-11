param([ValidateSet('Disable','Enable','CheckOriginal')][string]$Action='Disable',[string]$Root=$PSScriptRoot)
$ErrorActionPreference='Stop'
foreach($module in @('Microsoft.PowerShell.Management','Microsoft.PowerShell.Utility')){Import-Module ([IO.Path]::Combine($PSHOME,'Modules',$module,($module+'.psd1'))) -ErrorAction Stop}
try {
 $Root=[IO.Path]::GetFullPath($Root)
 . (Join-Path $Root 'Install-Common.ps1')
 Assert-AC8PortableLayout $Root
 $data=Get-AC8DataRoot $Root
 $game=Resolve-AC8GameRoot ([IO.File]::ReadAllText((Join-Path $data 'game-path.txt')).Trim())
 $w64=Join-Path $game 'Game/Binaries/Win64'
 $flag=Join-Path $data 'mod-disabled.flag'
 function Assert-Closed {
  if(Get-Process AceCombat8 -ErrorAction SilentlyContinue){throw '请先正常退出游戏；不能在游戏运行时切换到原版。F8不是卸载。'}
  if(Get-Process start_protected_game -ErrorAction SilentlyContinue){throw '受保护启动程序仍在运行，请等游戏启动或退出流程结束后再切换。'}
  if(Get-Process ac8_screen_input -ErrorAction SilentlyContinue){throw '鼠标采集辅助进程尚未退出，请稍等后重试。'}
 }
 function Assert-Clean {
  foreach($name in @('dwmapi.dll','ue4ss','steam_appid.txt')){
   if(Test-Path -LiteralPath (Join-Path $w64 $name)){throw "仍有加载器文件 $name；拒绝原版启动。请先完成旧会话清理。"}
  }
 }
 $operation=Enter-AC8Operation $game
 try {
  Assert-Closed
  if($Action -eq 'Disable' -and (Test-Path -LiteralPath (Join-Path $data 'active-session.json') -PathType Leaf)){
   & (Join-Path $Root 'Launch-Offline.ps1') -CleanupOnly
   if($LASTEXITCODE -ne 0){throw '清理失败，未切换启动模式。'}
  }
  Assert-Clean
  if(Test-Path -LiteralPath $flag){if((Get-Item -LiteralPath $flag -Force).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Unexpected mode marker link.'}}
  if($Action -eq 'Disable'){
   [IO.File]::WriteAllText($flag,'disabled',[Text.Encoding]::ASCII)
   Write-Host '本项目Mod已停用，已核验本项目加载器残留。下次从Steam执行原始启动命令。'
   Write-Host '联机前请确认其他Mod也已停用；本检查不是反作弊兼容性或账号安全保证。'
  }elseif($Action -eq 'Enable'){
   if(Test-Path -LiteralPath $flag){Remove-Item -LiteralPath $flag -Force}
   Write-Host '已恢复Mod启动。仅限离线单人，禁止用于多人。'
  }else{
   if(!(Test-Path -LiteralPath $flag -PathType Leaf)){throw 'Mod尚未停用。'}
   Write-Host '本项目加载器检查通过，交还Steam原始启动命令。'
  }
 }finally{Exit-AC8Operation $operation}
}catch{Write-Error $_ -ErrorAction Continue;exit 1}
