. (Join-Path $PSScriptRoot 'Install-Common.ps1')
. (Join-Path $PSScriptRoot 'Cleanup-Core.ps1')
. (Join-Path $PSScriptRoot 'Feature-Settings.ps1')
. (Join-Path $PSScriptRoot 'Discover-Installations.ps1')
function Get-AC8GuiSavedPath([string]$Root,[string]$Name){
 $path=Join-Path (Get-AC8DataRoot $Root) $Name
 if(Test-Path -LiteralPath $path -PathType Leaf){$text=Get-Content -LiteralPath $path -Raw -Encoding UTF8;if($null -ne $text){return $text.Trim()}}
 return ''
}
function Invoke-AC8GuiAction {
 param([ValidateSet('Discover','Check','Save','Start','Recover')][string]$Action,[string]$Root,[string]$GamePath,[string]$SteamPath,[ValidateSet('none','guidance','full','custom')][string]$MissileMode='none',
 [bool]$ConfirmRecovery=$false,[string[]]$MissileOptions=@())
 Assert-AC8PortableLayout $Root
 if($Action -eq 'Discover'){
  $found=Find-AC8Installations -GamePath $GamePath -SteamPath $SteamPath
  $result=[pscustomobject]@{Success=$true;Title='自动定位完成';Message='未能唯一确定位置。请选择下方候选，或使用浏览按钮手动选择。';GameRoot=$found.GamePath;SteamPath=$found.SteamPath;GameCandidates=@($found.GameCandidates);SteamCandidates=@($found.SteamCandidates);Option=$null}
  if($found.GamePath -and $found.SteamPath){
   try{
    $checked=Invoke-AC8GuiAction Check $Root $found.GamePath $found.SteamPath $MissileMode
    $result.Title='环境检查完成';$result.Message=$checked.Message;$result.GameRoot=$checked.GameRoot
   }catch{
    $result.Success=$false;$result.Title='定位完成，环境检查未通过'
    $result.Message=$_.Exception.Message+' '+[string]$_.Exception.Data['AC8Hint']
   }
  }
  if($found.Warnings.Count){
   $result.Message+=' '+($found.Warnings -join ' ')
   try{
    $folder=Join-Path (Get-AC8DataRoot $Root) 'diagnostics' -ErrorAction Stop
    $null=New-Item -ItemType Directory -Path $folder -Force -ErrorAction Stop
    $name='discovery-'+[guid]::NewGuid().ToString('N')+'.txt'
    $found.Warnings | Set-Content -LiteralPath (Join-Path $folder $name -ErrorAction Stop) -Encoding UTF8 -ErrorAction Stop
   }catch{}
  }
  return $result
 }
 $game=Resolve-AC8GameRoot $GamePath
 Assert-AC8PackageLocation $Root $game
 Assert-AC8NoLinks $game
 if($Action -eq 'Recover'){
  if(!$ConfirmRecovery){Stop-AC8Problem 'CONFIRM_REQUIRED' '清理尚未确认。' '请先确认这些残留属于本整合包。'}
  & (Join-Path $Root 'Recover-Cleanup.ps1') -GameRoot $game -RecoverHistorical
  return [pscustomobject]@{Success=$true;Title='清理完成';Message='已复核并清理飞控残留，共享 UE4SS 与第三方 MOD 均已保留。清理前的备份保存在 cleanup-backups；需要停用飞控时，请同时使用停用功能或清除 Steam 启动选项。';GameRoot=$game;Option=$null}
 }
 & (Join-Path $Root 'Check-Package.ps1') -PackageRoot $Root
 $exe=Join-Path $game 'Game/Binaries/Win64/AceCombat8.exe'
 if(!(Get-AC8GameBuild $exe)){
  Stop-AC8Problem 'GAME_BUILD' '游戏版本与本包适配版本不一致。' '本包适配 Build 25201480、26002268、26581806、27079173 和 27524536，请核对 Steam 游戏版本。'
 }
 $steam=$SteamPath.Trim().Trim('"')
 if(!$steam -or !(Test-Path -LiteralPath $steam -PathType Leaf) -or [IO.Path]::GetFileName($steam) -ine 'steam.exe'){
  Stop-AC8Problem 'STEAM_PATH' '请选择有效的 steam.exe。' '点击 Steam 路径右侧的选择按钮，找到 Steam 安装目录中的 steam.exe。'
 }
 $steam=[IO.Path]::GetFullPath($steam)
 $rt=Get-AC8SharedRuntimeState $game
 $residuals=@(Get-AC8Residuals $game $Root)
 $active=Test-Path -LiteralPath (Join-Path (Get-AC8DataRoot $Root) 'active-session.json')
 $running=[bool](Get-Process -Name AceCombat8 -ErrorAction SilentlyContinue)
 if($Action -eq 'Check'){
  $message='安装包与游戏版本校验通过。'
  if($running){$message+=' 游戏正在运行，请正常退出后再保存或清理。'}
  elseif($active -or $residuals.Count){$message+=' 检测到未完成会话或残留：'+($residuals -join '、')+'。请核对运行库版本及文件归属，不要清理第三方文件。'}
  else{
   $message+=' '+$rt.Message
   if($rt.ThirdPartyMods.Count){$message+=' 检测到受保护第三方 MOD：'+($rt.ThirdPartyMods -join '、')+'。'}
   $message+=' 保存设置后复制 Steam 启动选项。'
  }
  return [pscustomobject]@{Success=$true;Title='检查完成';Message=$message;GameRoot=$game;Option=$null}
 }
 if($running){Stop-AC8Problem 'GAME_RUNNING' '游戏正在运行。' '请正常退出游戏，等待清理完成后再操作。'}
 if($active -or $residuals.Count){
  $detail=if($active){'active-session.json'}else{$residuals -join '、'}
  Stop-AC8Problem 'LOADER_CONFLICT' ("存在未完成会话或加载器冲突：$detail") '请核对运行库版本与飞控目录归属，不要清理其他 MOD 的文件。'
 }
 $features=New-AC8FeatureSelection $MissileMode $MissileOptions
 if($Action -eq 'Save'){
  Assert-AC8WriteAccess (Get-AC8DataRoot $Root)
  Assert-AC8WriteAccess (Join-Path $game 'Game/Binaries/Win64')
  $sharedMsg=''
  if(Test-Path -LiteralPath (Join-Path $Root 'runtime-dependencies.json') -PathType Leaf){
   $sharedResult=Install-AC8SharedRuntime -PackageRoot $Root -GameRoot $game
   $sharedMsg=$sharedResult.Message+' '
  }
  $option=Save-AC8SetupSettings $Root $game $steam $features
  return [pscustomobject]@{Success=$true;Title='设置已保存';Message=($sharedMsg+'路径及功能已保存，下次启动生效。首次设置或移动整合包后，请复制启动选项到 Steam。');GameRoot=$game;Option=$option}
 }
 $savedGame=Get-AC8GuiSavedPath $Root 'game-path.txt';$savedSteam=Get-AC8GuiSavedPath $Root 'steam-path.txt'
 $savedFeatures=Read-FeatureSettings (Join-Path (Get-AC8DataRoot $Root) 'features.ini')
 if($savedGame -ne $game -or $savedSteam -ne $steam -or ($savedFeatures.Lines -join '|') -cne ($features.Lines -join '|')){Stop-AC8Problem 'UNSAVED' '当前选择尚未保存。' '先点击“保存设置”，再启动游戏。'}
 & (Join-Path $Root 'Launch-AC8-via-Steam.ps1')
 return [pscustomobject]@{Success=$true;Title='已发送启动请求';Message='Steam 将执行云同步并启动游戏。是否成功进入游戏，请以 Steam 和游戏窗口为准；保留启动控制台以便退出后清理飞控会话文件。';GameRoot=$game;Option=$null}
}
