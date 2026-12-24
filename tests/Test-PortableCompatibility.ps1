param([Parameter(Mandatory=$true)][string]$PackageRoot,[string]$RuntimeArchive)
$ErrorActionPreference='Stop'

$releaseVersion='2.6.0.1'
$gameDigests=[ordered]@{
 '25201480'='51510E2A520565DBE81FB0D569E95CD4393077ACAAA859371489B80B8128829F'
 '26002268'='3E47FD42858D1F2B81E59D7F57394A014C0EB6AAF4C02EE3DA351B6A42936BE2'
 '26581806'='388CF1CD0E9EF5C4ED3D447451C3E203DC3BF93AABB93E23948C1D5DF0AE608F'
 '27079173'='88BD981083B34E13BE817815C8F708E284FBDF2CA66E2E881DE3DF20362D51D1'
 '27524536'='B44172256587EC1C297AE4984575483CF834CE06B716F1B36A64C5805E4B1634'
}
$upstreamDllHash='5AF00958DC3BA4C5C1D670C6BE36C2A7FA0BC7F6787A646FE91A31F31ECC361A'
$dllPath='Game/Binaries/Win64/ue4ss/Mods/AC8MouseAim/Scripts/ac8_mouse_aim_010.dll'
$source=(Get-Item -LiteralPath $PackageRoot).FullName

. (Join-Path $PSScriptRoot 'Assert-Refusal.ps1')
function Get-RealDigest([string]$Path) {
 return (Microsoft.PowerShell.Utility\Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
}
function Assert-PristineGame {
 $items=@(Get-ChildItem -LiteralPath $win64 -Force)
 if($items.Count -ne 1 -or $items[0].Name -ne 'AceCombat8.exe' -or (Get-RealDigest $exe) -ne $exeDigest){
  throw 'Fixture game directory was changed or contains residual files.'
 }
 if((Get-RealDigest $save) -ne $saveDigest){throw 'Existing save was changed.'}
 if(Test-Path -LiteralPath (Join-Path $package 'active-session.json')){throw 'Session state was not retired.'}
}
function Assert-CleanSharedState {
 foreach($rel in 'steam_appid.txt','ue4ss/AC8SourceInit-owner.txt','ue4ss/Mods/AC8MouseAim','ue4ss/Mods/AC8SourceInit'){
  if(Test-Path -LiteralPath (Join-Path $win64 $rel)){throw "Flight-control session residual remained: $rel"}
 }
 if(!(Test-Path -LiteralPath (Join-Path $win64 'dwmapi.dll') -PathType Leaf) -or
    !(Test-Path -LiteralPath (Join-Path $win64 'ue4ss/UE4SS.dll') -PathType Leaf) -or
    !(Test-Path -LiteralPath (Join-Path $win64 'ue4ss/ac8-shared-runtime.json') -PathType Leaf)){
  throw 'Persistent shared UE4SS runtime was unexpectedly removed.'
 }
 if((Get-RealDigest $exe) -ne $exeDigest -or (Get-RealDigest $save) -ne $saveDigest){throw 'Executable or save was changed.'}
 if(Test-Path -LiteralPath (Join-Path $package 'active-session.json')){throw 'Session state was not retired.'}
}

# Validate the pristine distributable before preparing external runtime or adding settings.
$metadataPath=Join-Path $source 'package-info.json'
$metadata=Get-Content -LiteralPath $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
$gate=Get-Content -LiteralPath (Join-Path $source 'validation-status.json') -Raw -Encoding UTF8 | ConvertFrom-Json
if($gate.nativeControllerVersion -ne $releaseVersion -or $gate.gameBuild -ne $metadata.game_build -or
   $metadata.edition -ne 'Community Maintained Edition' -or $metadata.version -ne $releaseVersion -or $metadata.release_channel -ne 'community-portable' -or
   $metadata.game_build -ne '27524536' -or $metadata.game_sha256 -ne $gameDigests['27524536'] -or $metadata.steam_app_id -ne 2288340){
 throw 'Packaged release identity does not match the community target.'
}
foreach($build in $gameDigests.Keys){
 if($metadata.supported_game_builds.PSObject.Properties[$build].Value -ne $gameDigests[$build]){throw "Wrong digest for supported build $build."}
}
$sourceDll=Join-Path $source ('payload/'+$dllPath)
$dllDigest=Get-RealDigest $sourceDll
if($dllDigest -ne $metadata.native_sha256 -or $dllDigest -eq $upstreamDllHash){throw 'Native DLL does not match new release metadata.'}
$manifest=@(Get-Content -LiteralPath (Join-Path $source 'payload-manifest.json') -Raw -Encoding UTF8 | ConvertFrom-Json)
$dllEntry=@($manifest | Where-Object {($_.Path.Replace('\','/') -eq $dllPath) -and $_.SHA256 -eq $dllDigest})
if($dllEntry.Count -ne 1){throw 'Native digest is missing or duplicated in the payload manifest.'}
$checksumFile=Join-Path $source 'FILES.sha256'
$listed=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach($row in Get-Content -LiteralPath $checksumFile -Encoding UTF8){
 if($row -notmatch '^([a-f0-9A-F]{64})  (.+)$'){throw 'Invalid FILES.sha256 row.'}
 $digest=$Matches[1];$name=$Matches[2]
 if($name -match '(^/|^[a-zA-Z]:|(^|/)\.\.?(/|$)|\\)' -or !$listed.Add($name)){throw "Invalid or duplicate checksum path $name."}
 if((Get-RealDigest (Join-Path $source $name)) -ne $digest){throw "Checksum mismatch for $name."}
}
$allFiles=@(Get-ChildItem -LiteralPath $source -Force -File -Recurse | Where-Object FullName -ne $checksumFile)
if($listed.Count -ne $allFiles.Count){throw 'FILES.sha256 does not cover the complete pristine package.'}
foreach($name in @('ExtraMods-Settings.ps1','ExtraMods-GUI.ps1','ExtraMods-GUI.xaml','ue4ss-mods','app/Host.ps1','app/App-Core.ps1','app/Install-App.ps1','app/update-key.xml','Host.ps1','app-version.json','source','native','tests','scripts','release.ps1','release.bat','tools/compatibility','scan.bat','PORTING.md','RELEASE.md')){
 if(Test-Path -LiteralPath (Join-Path $source $name)){throw "Unexpected optional or installed-app path $name."}
}
foreach($name in 'Choose-Features.ps1','Choose-Features.cmd','payload/Game/Binaries/Win64/ue4ss/Mods/AC8SourceInit/Scripts/main.lua'){
 if(!$listed.Contains($name)){throw "Missing player feature: $name"}
}
if(@($allFiles | Where-Object {($_.Extension -ieq '.exe' -and $_.Name -ne 'AC8 Integrated.exe') -or $_.Name -in 'report.json','report.md'}).Count){throw 'Unexpected executable or report.'}

. (Join-Path $source 'Feature-Settings.ps1')
$defaults=Read-FeatureSettings (Join-Path $source 'features.ini')
if($defaults.MissileEnhancement -or $defaults.ExtraModsEnabled){throw 'Optional features were enabled by default.'}
Write-Host 'PASS complete package checksums, fresh native DLL, version metadata and portable-only contents'

$fixture=Join-Path ([IO.Path]::GetTempPath()) ('ac8-portable-test-'+[guid]::NewGuid().ToString('N'))
$package=Join-Path $fixture 'portable package'
$steamRoot=Join-Path $fixture 'Steam'
$steam=Join-Path $steamRoot 'steam.exe'
$game=Join-Path $steamRoot 'steamapps/common/Fixture AC8'
$win64=Join-Path $game 'Game/Binaries/Win64'
$exe=Join-Path $win64 'AceCombat8.exe'
$appData=Join-Path $fixture 'local-app-data'
$saveHome=Join-Path $appData 'BANDAI NAMCO Entertainment/ACE COMBAT 8/Saved/SaveGames'
$save=Join-Path $saveHome 'fixture.sav'
$savedEnvironment=@{}
foreach($key in 'LOCALAPPDATA','ProgramFiles','ProgramFiles(x86)','SteamAppId','SteamGameId','EOS_USE_ANTICHEATCLIENTNULL'){
 $savedEnvironment[$key]=[Environment]::GetEnvironmentVariable($key,'Process')
}

try {
 New-Item -ItemType Directory -Path $win64,$saveHome -Force | Out-Null
 Copy-Item -LiteralPath $source -Destination $package -Recurse
 if($metadata.external_runtime -eq $true){
  if(!$RuntimeArchive){throw 'Supply -RuntimeArchive with the official pinned UE4SS archive for this package.'}
  $runtime=Get-Content -LiteralPath (Join-Path $package 'runtime-dependencies.json') -Raw -Encoding UTF8 | ConvertFrom-Json
  $expectedRuntimePaths=@('payload/Game/Binaries/Win64/dwmapi.dll','payload/Game/Binaries/Win64/ue4ss/UE4SS.dll')
  if($runtime.files.Count -ne 2 -or (Compare-Object $expectedRuntimePaths @($runtime.files | ForEach-Object {'payload/'+$_.path}))){
   throw 'Wrong external runtime paths.'
  }
  foreach($name in $expectedRuntimePaths){
   if($listed.Contains($name) -or (Test-Path -LiteralPath (Join-Path $package $name))){throw "Bundled external runtime file $name."}
  }
  if((Get-RealDigest $RuntimeArchive) -ne $runtime.upstream_archive.sha256){throw 'Official runtime test archive hash mismatch.'}
  $prepareRuntime=Join-Path $package 'Prepare-Runtime.ps1'
  $checkPackage=Join-Path $package 'Check-Package.ps1'
  Assert-Refusal {& $checkPackage -PackageRoot $package} -Code RUNTIME_REQUIRED
  $corruptArchive=Join-Path $fixture 'corrupt-runtime.zip'
  [IO.File]::WriteAllText($corruptArchive,'Corrupt archive fixture.')
  Assert-Refusal {& $prepareRuntime -PackageRoot $package -ArchivePath $corruptArchive} 'SHA.?256|digest|hash'
  foreach($name in $expectedRuntimePaths){
   if(Test-Path -LiteralPath (Join-Path $package $name)){throw 'Rejected archive staged an external runtime file.'}
  }
  & $prepareRuntime -PackageRoot $package -ArchivePath $RuntimeArchive
  & $prepareRuntime -PackageRoot $package
  foreach($entry in $runtime.files){
   $path=Join-Path $package ('payload/'+$entry.path)
   if((Get-RealDigest $path) -ne $entry.sha256 -or (Get-Item -LiteralPath $path).Length -ne $entry.bytes){
    throw "Unverified prepared runtime file $($entry.path)."
   }
  }
  $added=@(Get-ChildItem -LiteralPath $package -Force -File -Recurse | ForEach-Object {
   $name=$_.FullName.Substring($package.Length+1).Replace('\','/')
   if($name -ne 'FILES.sha256' -and !$listed.Contains($name)){$name}
  })
  if($added.Count -ne 2 -or (Compare-Object $expectedRuntimePaths $added)){throw 'Runtime preparation wrote extra files.'}
  foreach($row in Get-Content -LiteralPath $checksumFile -Encoding UTF8){
   $digest,$name=$row -split '  ',2
   if((Get-RealDigest (Join-Path $package $name)) -ne $digest){throw "Runtime preparation modified packaged file $name."}
  }
  $preparedLoader=Join-Path $package $expectedRuntimePaths[0]
  $preparedBytes=[IO.File]::ReadAllBytes($preparedLoader)
  [IO.File]::AppendAllText($preparedLoader,'Tampered fixture bytes.')
  $tamperedRuntime=Get-RealDigest $preparedLoader
  Assert-Refusal {& $prepareRuntime -PackageRoot $package -ArchivePath $RuntimeArchive} 'SHA.?256|digest|hash'
  if((Get-RealDigest $preparedLoader) -ne $tamperedRuntime){throw 'Preparation silently replaced a changed runtime DLL.'}
  [IO.File]::WriteAllBytes($preparedLoader,$preparedBytes)
  Write-Host 'PASS official runtime required, prepared from verified archive, idempotent, tamper refusal and immutable checksums'
 }
 & (Join-Path $package 'Check-Package.ps1') -PackageRoot $package
 [IO.File]::WriteAllText($exe,'Executable fixture, never run.')
 [IO.File]::WriteAllText($steam,'Steam fixture, never run.')
 [IO.File]::WriteAllBytes($save,[byte[]](0,64,255,1,128))
 $exeDigest=Get-RealDigest $exe;$saveDigest=Get-RealDigest $save
 Set-Content -LiteralPath (Join-Path $steamRoot 'steamapps/appmanifest_2288340.acf') -Encoding ASCII -Value '"AppState" { "appid" "2288340" "installdir" "Fixture AC8" "buildid" "27524536" }'
 $env:LOCALAPPDATA=$appData
 $env:ProgramFiles=$fixture
 ${env:ProgramFiles(x86)}=$fixture

 # The fixture mocks only the executable's digest and OS/platform access.
 # Hashes of the portable files, settings, deployed files and saves use real bytes.
 $fixtureState=[pscustomobject]@{GameDigest='';NetworkAttempts=0;LaunchAttempts=0;InterruptLaunch=$false}
 function Get-AC8FileHash {param([string]$LiteralPath)
  if($LiteralPath -eq $exe){return [pscustomobject]@{Hash=$fixtureState.GameDigest}}
  Microsoft.PowerShell.Utility\Get-FileHash -LiteralPath $LiteralPath -Algorithm SHA256
 }
 function Get-Process {param($Name,$ErrorAction)
  if($Name -eq 'steam'){return [pscustomobject]@{Path=$steam;Id=123}}
 }
 function Get-ItemProperty {throw 'Fixture must not read the host registry.'}
 function Start-Process {throw 'Unexpected process start was blocked.'}
 function Invoke-WebRequest {$fixtureState.NetworkAttempts++;throw 'Fixture must not contact an update service.'}
 function Invoke-RestMethod {$fixtureState.NetworkAttempts++;throw 'Fixture must not contact an update service.'}
 . (Join-Path $package 'Gui-Core.ps1')
 function Read-Host {param($Prompt) if($Prompt -like '选择模式*'){return ''};return ('"'+$exe+'"')}
 foreach($build in $gameDigests.Keys){
  $fixtureState.GameDigest=$gameDigests[$build]
  if((Get-AC8GameBuild $exe) -ne $build){throw "Supported build $build was rejected."}
 }
 $fixtureState.GameDigest='0'*64
 if($null -ne (Get-AC8GameBuild $exe) -or $null -ne (Get-AC8GameBuild (Join-Path $win64 'missing.exe'))){throw 'Unknown or missing executable was accepted.'}
 Assert-Refusal {Invoke-AC8GuiAction -Action Check -Root $package -GamePath $game -SteamPath $steam} -Code GAME_BUILD
 Assert-Refusal {& (Join-Path $package 'Setup.ps1')} -Code GAME_BUILD
 $fixtureState.GameDigest=$gameDigests['27524536']
 $discovered=Find-AC8Installations -GamePath '' -SteamPath ''
 if($discovered.GamePath -ne $game -or $discovered.SteamPath -ne $steam){throw 'Steam did not discover the fixture AppID and installation directory.'}
 & (Join-Path $package 'Setup.ps1')
 $gameSetting=Join-Path $package 'game-path.txt'
 $steamSetting=Join-Path $package 'steam-path.txt'
 $optionSetting=Join-Path $package 'Steam-Launch-Option.txt'
 if((Get-Content -LiteralPath $gameSetting -Raw).Trim() -ne $game -or
    (Get-Content -LiteralPath $steamSetting -Raw).Trim() -ne $steam -or
    (Get-Content -LiteralPath $optionSetting -Raw).Trim() -ne ('"'+(Join-Path $package 'Start-AC8-From-Steam.cmd')+'" %command%')){
  throw 'Setup did not persist the portable Steam bridge and normalized game/Steam paths.'
 }
 & (Join-Path $package 'Launch-Offline.ps1') -CheckOnly
 $fixtureState.GameDigest='0'*64
 Assert-Refusal {& (Join-Path $package 'Launch-Offline.ps1') -CheckOnly} 'build mismatch'
 $fixtureState.GameDigest=$gameDigests['27524536']
 Assert-CleanSharedState
 Write-Host 'PASS all executable digests, unknown game refusal, Steam discovery, persistent shared UE4SS setup and read-only preflight'

 # An old installed-app cache and opt-in switch must not become update/repair sources.
 $legacyCache=Join-Path $package 'data/update-cache/2.5.3'
 New-Item -ItemType Directory -Path $legacyCache -Force | Out-Null
 $cacheDll=Join-Path $legacyCache 'ac8_mouse_aim_010.dll'
 [IO.File]::WriteAllText($cacheDll,'Legacy cache fixture, never deploy.')
 $cacheDigest=Get-RealDigest $cacheDll
 Set-Content -LiteralPath (Join-Path $package 'app-settings.json') -Value '{"auto_update_check":true}' -Encoding ASCII
 foreach($action in 'UpdateCheck','UpdateAuto','Repair'){
  Assert-Refusal {Invoke-AC8GuiAction -Action $action -Root $package -GamePath $game -SteamPath $steam} -GuiActionValidation
 }
 $localMetadata=Join-Path $package 'package-info.json'
 $initialMetadata=[IO.File]::ReadAllBytes($localMetadata)
 $metadata.release_channel='release'
 $metadata | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $localMetadata -Encoding UTF8
 Assert-Refusal {& (Join-Path $package 'Check-Package.ps1') -PackageRoot $package} 'channel|unofficial|portable'
 [IO.File]::WriteAllBytes($localMetadata,$initialMetadata)
 $appMarker=Join-Path $package 'app-version.json'
 Set-Content -LiteralPath $appMarker -Value '{"schema":1,"version":"2.5.3"}' -Encoding ASCII
 Assert-Refusal {& (Join-Path $package 'Check-Package.ps1') -PackageRoot $package} -Code APP_LAYOUT
 Remove-Item -LiteralPath $appMarker
 $localDll=Join-Path $package ('payload/'+$dllPath)
 [IO.File]::WriteAllText($localDll,'Stale or damaged native DLL fixture.')
 $tamperedDigest=Get-RealDigest $localDll
 Assert-Refusal {& (Join-Path $package 'Launch-Offline.ps1') -CheckOnly} 'hash|digest|native'
 if((Get-RealDigest $localDll) -ne $tamperedDigest -or (Get-RealDigest $cacheDll) -ne $cacheDigest -or $fixtureState.NetworkAttempts){
  throw 'Modified package triggered update, repair or cache replacement.'
 }
 Assert-CleanSharedState
 Copy-Item -LiteralPath $sourceDll -Destination $localDll -Force
 Write-Host 'PASS upstream channel, update actions and changed DLL refused without cache heal or network access'

 # Exercise the actual staging and cleanup entry point without starting Steam or the game.
 $mouseOptions=Join-Path $package 'MouseAim-Settings.ini'
 $keys=Join-Path $package 'Keybindings.ini'
 . (Join-Path $package 'MouseAim-Settings.ps1')
 Set-MouseSettingValue $mouseOptions 'sensitivity' '0.16'
 (Get-Content -LiteralPath $keys -Raw -Encoding UTF8).Replace('yaw_left=Q','yaw_left=Z') | Set-Content -LiteralPath $keys -Encoding ASCII
 $featureFile=Join-Path $package 'features.ini'
 $sourceSpec='payload/Game/Binaries/Win64/ue4ss/Mods/AC8SourceInit/Scripts/source_spec.lua'
 $localSpec=Join-Path $package $sourceSpec
 Add-Content -LiteralPath $localSpec -Value '-- changed fixture'
 Assert-Refusal {& (Join-Path $package 'Launch-Offline.ps1') -CheckOnly} 'hash'
 Copy-Item -LiteralPath (Join-Path $source $sourceSpec) -Destination $localSpec -Force
 Assert-CleanSharedState
 $legacyMods=Join-Path $package 'ue4ss-mods/OldExtraMod/Scripts'
 New-Item -ItemType Directory -Path $legacyMods -Force | Out-Null
 [IO.File]::WriteAllText((Join-Path $legacyMods 'main.lua'),'-- Old add-on fixture.')
 function Start-Process {param($FilePath,$WorkingDirectory,$WindowStyle,[switch]$PassThru)
  if($FilePath -ne $exe -or $WorkingDirectory -ne $win64 -or !$PassThru){throw 'Unexpected process start was blocked.'}
  $fixtureState.LaunchAttempts++
  $installedRoot=Join-Path $win64 'ue4ss'
  $mouseMod=Join-Path $installedRoot 'Mods/AC8MouseAim'
  if((Get-RealDigest (Join-Path $mouseMod 'Scripts/ac8_mouse_aim_010.dll')) -ne $dllDigest){throw 'Staged mod is not the verified new DLL.'}
  $modFolders=@(Get-ChildItem -LiteralPath (Join-Path $installedRoot 'Mods') -Directory | Where-Object Name -ne 'shared')
  if($case.Persistent){
   foreach($file in $foreign.Keys){
    if((Get-RealDigest $file) -ne $foreign[$file]){throw "Foreign file changed at launch: $file"}
   }
   if(!(Test-Path (Join-Path $mouseMod 'enabled.txt'))){throw 'Missing UE4SS enable flag'}
   [IO.File]::WriteAllText((Join-Path $installedRoot 'Mods/OperationPainter/live.txt'),'runtime data')
  }
  $actualNames=@($modFolders | ForEach-Object {$_.Name})
  if(Compare-Object $case.Mods $actualNames){throw "Unexpected staged modules: $actualNames"}
  if($case.Mode -ne 'none'){
   $modePath=Join-Path $installedRoot 'Mods/AC8SourceInit/Scripts/installation_mode.lua'
   if((Get-Content -LiteralPath $modePath -Raw).Trim() -cne "return '$($case.Selection)'"){throw 'Wrong staged feature selection'}
   if((Get-RealDigest (Join-Path $installedRoot 'Mods/AC8SourceInit/Scripts/source_spec.lua')) -ne (Get-RealDigest $localSpec)){throw 'Source spec changed'}
  }
  $config=Get-Content -LiteralPath (Join-Path $mouseMod 'config.ini') -Raw
  if($config -notmatch '(?m)^sensitivity=0\.16\r?$' -or $config -notmatch '(?m)^yaw_left=90\r?$' -or $config -notmatch '(?m)^control_mode=3\r?$'){
   throw 'Legacy mouse settings, custom yaw and WAR defaults were not applied.'
  }
  $log=Join-Path $installedRoot 'UE4SS.log'
  Set-Content -LiteralPath $log -Value '[AC8MouseAim] Loaded. fixture only' -Encoding ASCII
  if($case.Mode -ne 'none'){Add-Content -LiteralPath $log -Value "[AC8SourceInit] SOURCE_APPLIED mode=$($case.Mode) reason=fixture verified=$($case.Fields)" -Encoding ASCII}
  if($case.Mode -in 'full','custom'){Add-Content -LiteralPath $log -Value '[AC8MSLVisual] epoch=1 READY models=fixture' -Encoding ASCII}
  Set-Content -LiteralPath (Join-Path $mouseMod 'Scripts/mouse-aim-status.txt') -Value 'fixture only' -Encoding ASCII
  if($fixtureState.InterruptLaunch){throw 'FIXTURE_START_INTERRUPTED'}
  $process=[pscustomobject]@{Id=456;HasExited=$false}
  return $process | Add-Member -MemberType ScriptMethod -Name WaitForExit -Value {$this.HasExited=$true} -PassThru
 }
 $cases=@(
  @{Mode='none';Mods=@('AC8MouseAim')},
  @{Mode='guidance';Selection='guidance';Fields=32;Mods=@('AC8MouseAim','AC8SourceInit')},
  @{Mode='full';Selection='full';Fields=375;Mods=@('AC8MouseAim','AC8SourceInit')},
  @{Mode='custom';Selection='custom:guidance,visuals';Fields=32;Mods=@('AC8MouseAim','AC8SourceInit')}
 )
 foreach($case in $cases){
  $settings=@("missile_mode=$($case.Mode)")
  if($case.Mode -eq 'custom'){$settings+=@('missile_options=guidance,visuals','extra_mods=1')}
  Set-Content -LiteralPath $featureFile -Value $settings -Encoding ASCII
  & (Join-Path $package 'Launch-Offline.ps1')
  Assert-CleanSharedState
 }
 $fixtureState.InterruptLaunch=$true
 Assert-Refusal {& (Join-Path $package 'Launch-Offline.ps1')} 'FIXTURE_START_INTERRUPTED'
 Assert-CleanSharedState
 if($fixtureState.LaunchAttempts -ne ($cases.Count+1) -or $fixtureState.NetworkAttempts){throw 'Unexpected launch or network attempt.'}
 $sessions=Join-Path $package 'sessions'
 if(@(Get-ChildItem -LiteralPath $sessions -Filter 'UE4SS.log' -File -Recurse).Count -lt 1 -or
    @(Get-ChildItem -LiteralPath $sessions -Filter 'mouse-aim-status.txt' -File -Recurse).Count -lt 1){throw 'Session logs were not archived.'}
 Write-Host 'PASS actual staging, settings applied, optional mods gated, normal and interrupted cleanup, logs and saves'

 $modeScript=Join-Path $package 'Mod-Mode.ps1'
 $flag=Join-Path $package 'mod-disabled.flag'
 $global:LASTEXITCODE=0
 & $modeScript -Action Disable -Root $package
 if($LASTEXITCODE -or !(Test-Path -LiteralPath $flag -PathType Leaf)){throw 'Disable entry did not write the portable mode marker.'}
 Assert-CleanSharedState
 Assert-Refusal {& (Join-Path $package 'Launch-Offline.ps1')} 'Mod disabled|停用'
 # With persistent shared dwmapi.dll present, CheckOriginal must refuse certifying vanilla launch.
 & $modeScript -Action CheckOriginal -Root $package
 if(!$LASTEXITCODE){throw 'CheckOriginal must refuse while shared dwmapi.dll is present.'}
 $global:LASTEXITCODE=0
 & $modeScript -Action Enable -Root $package
 if($LASTEXITCODE -or (Test-Path -LiteralPath $flag)){throw 'Enable entry did not clear the mode marker.'}
 Assert-CleanSharedState
 Write-Host 'PASS disable blocks Mod deployment, preserves shared UE4SS, refuses vanilla certification while dwmapi.dll exists, and enables again'
 # Two user-managed mods, a shared dependency and a hand-edited list coexisting with persistent shared UE4SS.
 $ue=Join-Path $win64 'ue4ss'
 $foreign=@{}
 foreach($rel in 'Mods/OperationPainter/Scripts/main.lua','Mods/IoStoreLoaderMod/dlls/main.dll','Mods/shared/UEHelpers/UEHelpers.lua','Mods/mods.txt','UE4SS-settings.ini'){
  $file=Join-Path $ue $rel
  [void][IO.Directory]::CreateDirectory((Split-Path $file -Parent))
  [IO.File]::WriteAllText($file,"; keep comment`r`nOperationPainter : 1`r`nIoStoreLoaderMod : 1`r`n")
  $foreign[$file]=Get-RealDigest $file
 }
 foreach($rel in 'dwmapi.dll','ue4ss/UE4SS.dll'){
  $foreign[(Join-Path $win64 $rel)]=Get-RealDigest (Join-Path $win64 $rel)
 }
 $case=@{Mode='none';Persistent=$true;Mods=@('AC8MouseAim','OperationPainter','IoStoreLoaderMod')}
 Set-Content $featureFile 'missile_mode=none' -Encoding ASCII
 $fixtureState.InterruptLaunch=$false
 & (Join-Path $package 'Launch-Offline.ps1')
 $fixtureState.InterruptLaunch=$true
 Assert-Refusal {& (Join-Path $package 'Launch-Offline.ps1')} 'FIXTURE_START_INTERRUPTED'
 foreach($file in $foreign.Keys){
  if((Get-RealDigest $file) -ne $foreign[$file]){throw "Changed after cleanup: $file"}
 }
 if([IO.File]::ReadAllText((Join-Path $ue 'Mods/OperationPainter/live.txt')) -ne 'runtime data'){throw 'New file lost'}
 foreach($rel in 'Mods/AC8MouseAim','Mods/AC8SourceInit','AC8SourceInit-owner.txt'){
  if(Test-Path (Join-Path $ue $rel)){throw "Session residual $rel"}
 }
 if(Get-ChildItem (Join-Path $package 'cleanup-backups') -Recurse -Directory | Where-Object Name -in 'OperationPainter','IoStoreLoaderMod'){throw 'Foreign data in backup'}
 # Shared runtime uninstall must refuse while third-party mods exist.
 Assert-Refusal {& (Join-Path $package 'Recover-Cleanup.ps1') -GameRoot $game -UninstallSharedRuntime} '第三方 MOD'
 # Remove third-party mods manually, then verify clean shared-runtime uninstall restores pristine Win64 & vanilla CheckOriginal passes.
 Remove-Item -LiteralPath (Join-Path $ue 'Mods/OperationPainter'),(Join-Path $ue 'Mods/IoStoreLoaderMod') -Recurse -Force
 & (Join-Path $package 'Recover-Cleanup.ps1') -GameRoot $game -UninstallSharedRuntime
 Assert-PristineGame
 & $modeScript -Action Disable -Root $package
 & $modeScript -Action CheckOriginal -Root $package
 if($LASTEXITCODE){throw 'Clean disabled session without shared UE4SS was refused for original launch.'}
 & $modeScript -Action Enable -Root $package
 # Re-install via Setup, then verify tampered UE4SS.dll is refused.
 & (Join-Path $package 'Setup.ps1')
 Add-Content -LiteralPath (Join-Path $ue 'UE4SS.dll') -Value 'wrong runtime'
 Assert-Refusal {& (Join-Path $package 'Launch-Offline.ps1') -CheckOnly} 'UE4SS.dll|冲突'
 Write-Host 'PASS manual mods, shared helper, mods.txt, persistent UE4SS coexistence, uninstall protection, clean uninstall and mismatch refusal'
} finally {
 foreach($key in $savedEnvironment.Keys){[Environment]::SetEnvironmentVariable($key,$savedEnvironment[$key],'Process')}
 if(Test-Path -LiteralPath $fixture){Remove-Item -LiteralPath $fixture -Recurse -Force}
}
