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
  $items=@(Get-AC8Residuals $game $Root)
  # CheckOriginal never certifies a live dwmapi.dll as vanilla; Disable allows compatible shared UE4SS to stay for other mods.
  if($Action -eq 'CheckOriginal' -and (Test-Path -LiteralPath (Join-Path $w64 'dwmapi.dll'))){$items+='dwmapi.dll'}
  foreach($name in $items){
   if(Test-Path -LiteralPath (Join-Path $w64 $name)){throw "仍有加载器或飞控文件 $name；拒绝原版启动。请先完成清理或卸载共享 UE4SS。"}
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
   $rt=Get-AC8SharedRuntimeState $game
   Write-Host '本项目飞控已停用，已核验飞控会话残留。'
   if($rt.Compatible){
    Write-Host "游戏目录中共享 $($rt.Version) 与第三方 MOD 均已完整保留，未被修改。"
    Write-Host '注意：如需进入原版受保护/联机启动，请先在移除第三方 MOD 后按需卸载共享 UE4SS（Recover-Cleanup.ps1 -UninstallSharedRuntime）。'
   }else{
    Write-Host '下次从 Steam 将执行原始启动命令。联机前请确认其他 Mod 也已停用；本检查不是反作弊兼容性或账号安全保证。'
   }
  }elseif($Action -eq 'Enable'){
   if(Test-Path -LiteralPath $flag){Remove-Item -LiteralPath $flag -Force}
   Write-Host '已恢复飞控离线启动。仅限离线单人，禁止用于多人。'
  }else{
   if(!(Test-Path -LiteralPath $flag -PathType Leaf)){throw 'Mod尚未停用。'}
   Write-Host '本项目加载器检查通过，交还Steam原始启动命令。'
  }
 }finally{Exit-AC8Operation $operation}
}catch{Write-Error $_ -ErrorAction Continue;exit 1}
