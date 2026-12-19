param([string]$GameRoot,[switch]$RecoverHistorical,[switch]$CheckOnly,[switch]$Interactive,[switch]$UninstallSharedRuntime)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Cleanup-Core.ps1')
$data=Get-AC8DataRoot $PSScriptRoot
if(!$GameRoot -and (Test-Path -LiteralPath (Join-Path $data 'game-path.txt'))){$GameRoot=(Get-Content -LiteralPath (Join-Path $data 'game-path.txt') -Raw -Encoding UTF8).Trim()}
if(!$GameRoot){$GameRoot=(Read-Host 'Paste the AC8 game root from Steam > Manage > Browse local files').Trim().Trim('"')}
if(Test-Path -LiteralPath (Join-Path $PSScriptRoot 'Install-Common.ps1')){. (Join-Path $PSScriptRoot 'Install-Common.ps1');$GameRoot=Resolve-AC8GameRoot $GameRoot}

if($UninstallSharedRuntime){
 if($Interactive -and !$CheckOnly){
  Write-Host "Game root: $GameRoot"
  Write-Host '此操作将仅在确认由本工具安装且不存在任何第三方 MOD 时，备份并卸载共享 UE4SS。'
  if((Read-Host '确认卸载共享 UE4SS 请输入 UNINSTALL；直接回车取消') -cne 'UNINSTALL'){throw '已取消卸载，未修改任何文件。'}
 }
 $null=Uninstall-AC8SharedRuntime -GameRoot $GameRoot -BackupRoot (Join-Path $data 'cleanup-backups') -CheckOnly:$CheckOnly
 return
}

$operation=$null
if(!$CheckOnly){$operation=Enter-AC8Operation $GameRoot}
try {
$statePath=Join-Path $data 'active-session.json'
$state=$null
if(Test-Path -LiteralPath $statePath){$state=Get-Content -LiteralPath $statePath -Raw -Encoding UTF8 | ConvertFrom-Json}
if($Interactive -and !$CheckOnly -and !$state){
 Write-Host "Game root: $GameRoot"
 Write-Host 'Historical recovery backs up and removes recognized AC8 Integrated flight-control leftovers only.'
 Write-Host 'Shared UE4SS and third-party mods are preserved untouched.'
 if((Read-Host 'Confirm these leftovers belong to AC8 Integrated: type RECOVER') -cne 'RECOVER'){throw 'Recovery cancelled. No files changed.'}
 $RecoverHistorical=$true
}
$archive=Invoke-AC8Cleanup -GameRoot $GameRoot -BackupRoot (Join-Path $data 'cleanup-backups') -State $state -RecoverHistorical:$RecoverHistorical -CheckOnly:$CheckOnly
if($state -and !$CheckOnly){
 if(!$archive){$archive=Join-Path $data ('cleanup-backups/completed-'+[guid]::NewGuid().ToString('N'));New-Item -ItemType Directory -Path $archive -Force | Out-Null}
 Move-Item -LiteralPath $statePath -Destination (Join-Path $archive 'completed-session.json')
}

}finally{Exit-AC8Operation $operation}
