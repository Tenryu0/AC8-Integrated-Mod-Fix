$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '../package-template'
. (Join-Path $root 'Feature-Settings.ps1')
$temp=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N'))
$foreign=Join-Path $temp 'ue4ss-mods/Foreign/Scripts/main.lua'
$target=Join-Path $temp 'stage'
try{
 New-Item -ItemType Directory -Path (Split-Path $foreign),$target -Force | Out-Null
 [IO.File]::WriteAllText($foreign,'sentinel')
 $config=Join-Path $temp 'features.ini'
 Set-Content $config -Value @('missile_mode=none','extra_mods=1')
 $selection=Read-FeatureSettings $config
 if($selection.ExtraModsEnabled){throw 'Legacy setting re-enabled third-party mods'}
 Install-SelectedUE4SS (Join-Path $root 'payload/Game/Binaries/Win64/ue4ss') $target $selection
 if((Test-Path (Join-Path $target 'Mods/Foreign')) -or [IO.File]::ReadAllText($foreign) -ne 'sentinel'){throw 'Foreign data touched'}
 if((Get-Content (Join-Path $target 'Mods/mods.txt') -Raw).Trim() -ne 'AC8MouseAim : 1'){throw 'Unexpected module list'}
 Write-Host 'PASS legacy add-ons ignored and preserved'
}finally{Remove-Item -LiteralPath $temp -Recurse -Force}
