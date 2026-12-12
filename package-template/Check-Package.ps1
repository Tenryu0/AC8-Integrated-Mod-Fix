param([string]$PackageRoot=$PSScriptRoot)
. ([IO.Path]::Combine($PSScriptRoot,'PowerShell-Compat.ps1'))
$ErrorActionPreference='Stop'
Assert-AC8PortableLayout $PackageRoot
function PackageSHA256([string]$Path){return (Get-AC8FileHash -LiteralPath $Path).Hash}
foreach($name in @('Keybinding-Settings.ps1','Keybindings.schema.json','Keybindings.ini','Keybindings-GUI.ps1','Keybindings-GUI.xaml','Mod-Mode.ps1','Disable-Mod.cmd','Enable-Mod.cmd','PowerShell-Compat.ps1','validation-status.json','payload-manifest.json','package-info.json','Launch-Offline.ps1','Install-Common.ps1','Run-Console.ps1','Gui-Core.ps1','Discover-Installations.ps1','Gui-Worker.ps1','Launcher-GUI.ps1','Launcher-GUI.xaml','CreeperUX-Theme.ps1','app/AC8.ico','ui/creeperux/tokens.json','ui/creeperux/fonts/chakra-petch-600-latin.ttf','ui/creeperux/fonts/share-tech-mono-400-latin.ttf','Start-GUI.cmd','Cleanup-Core.ps1','Recover-Cleanup.ps1','Recover-Cleanup.cmd','MouseAim-Settings.ps1','MouseAim-Settings.ini','Feature-Settings.ps1','features.ini','Choose-Features.cmd','Choose-Features.ps1','ExtraMods-Settings.ps1','ExtraMods-GUI.ps1','ExtraMods-GUI.xaml','game-path.txt','steam-path.txt','tools/analyze_experiment.py','models/f15e-shadow-v2.json')){
 if(!(Test-Path -LiteralPath (Join-Path $PackageRoot $name) -PathType Leaf)){throw "Incomplete package: missing $name. Extract a complete release package."}
}
$validation=Get-Content -LiteralPath (Join-Path $PackageRoot 'validation-status.json') -Raw | ConvertFrom-Json
if($validation.deploymentAllowed -ne $true){throw 'Package is gated off by validation-status.json.'}
$info=Get-Content -LiteralPath (Join-Path $PackageRoot 'package-info.json') -Raw -Encoding UTF8 | ConvertFrom-Json
if($info.release_channel -ne 'community-portable'){throw 'Package release channel mismatch. Extract a community portable ZIP into a new folder.'}
$payload=[IO.Path]::GetFullPath((Join-Path $PackageRoot 'payload'))
$manifest=Get-Content -LiteralPath (Join-Path $PackageRoot 'payload-manifest.json') -Raw | ConvertFrom-Json
$runtime=@('Game/Binaries/Win64/dwmapi.dll','Game/Binaries/Win64/ue4ss/UE4SS.dll')
foreach($entry in $manifest){
 $path=([string]$entry.Path) -replace '\\','/'
 if($path -in $runtime -and !(Test-Path -LiteralPath (Join-Path $payload $path) -PathType Leaf)){
  $failure=New-Object InvalidOperationException('UE4SS 运行时尚未准备。请先运行 Prepare-Runtime.cmd。')
  $failure.Data['AC8Code']='RUNTIME_REQUIRED'
  $failure.Data['AC8Hint']='首次准备需要下载 UE4SS 官方 ZIP。已下载时可运行 Prepare-Runtime.ps1 -ArchivePath 指定文件。'
  throw $failure
 }
}
$actual=@(Get-ChildItem -LiteralPath $payload -File -Recurse)
if($actual.Count -ne $manifest.Count){throw 'Payload file count differs from manifest.'}
$seenPaths=@{}
foreach($item in $manifest){
 $file=[IO.Path]::GetFullPath((Join-Path $payload $item.Path))
 if(!$file.StartsWith($payload+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)){throw 'Payload path escaped package.'}
 if($seenPaths.ContainsKey($file)){throw 'Duplicate payload manifest path.'};$seenPaths[$file]=$true
 if(!(Test-Path -LiteralPath $file -PathType Leaf) -or (PackageSHA256 $file) -ne $item.SHA256){throw "Payload hash mismatch: $($item.Path)"}
}
foreach($script in 'acceptance_observer','config','installation_mode','main','msl_visual_rules','msl_visuals','patch_core','selected_spec','source_init','source_retention','source_spec'){
 $required=Join-Path $payload "Game/Binaries/Win64/ue4ss/Mods/AC8SourceInit/Scripts/$script.lua"
 if(!$seenPaths.ContainsKey($required)){throw "Missing AC8SourceInit script in payload manifest: $script.lua"}
}
$native=Join-Path $payload 'Game/Binaries/Win64/ue4ss/Mods/AC8MouseAim/Scripts/ac8_mouse_aim_010.dll'
if(!$seenPaths.ContainsKey($native) -or $info.native_sha256 -notmatch '^[0-9a-fA-F]{64}$' -or (PackageSHA256 $native) -ne $info.native_sha256){
 throw 'Native MouseAim DLL does not match package-info.json. Extract this community ZIP again.'
}
. (Join-Path $PackageRoot 'MouseAim-Settings.ps1')
. (Join-Path $PackageRoot 'Feature-Settings.ps1')
# Settings are the player's: in the shared data folder when installed, in the package when portable.
$settingsRoot=Get-AC8DataRoot $PackageRoot
$null=Read-MouseSettings (Join-Path $settingsRoot 'MouseAim-Settings.ini')
$null=Read-FeatureSettings (Join-Path $settingsRoot 'features.ini')
. (Join-Path $PSScriptRoot 'Keybinding-Settings.ps1')
$null=Read-AC8Keybindings (Join-Path $settingsRoot 'Keybindings.ini')
Write-Host 'PACKAGE CHECK passed: required files, deployment gate, payload hashes and settings. No game started.'
