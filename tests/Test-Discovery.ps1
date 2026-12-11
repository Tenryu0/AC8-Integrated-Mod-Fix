$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. (Join-Path $repo 'package-template/Discover-Installations.ps1')
$root=Join-Path $repo ('native/test-runtime/discovery-'+[guid]::NewGuid().ToString('N'))
$steam=Join-Path $root 'Steam';$exe=Join-Path $steam 'steam.exe'
New-Item -ItemType Directory -Path (Join-Path $steam 'steamapps') -Force | Out-Null
Set-Content -LiteralPath $exe -Value 'fixture'
$script:realSteamDiscovery=${function:Get-AC8SteamCandidates}
$script:testSteams=@($exe)
function Get-AC8SteamCandidates {param($Preferred) return $script:testSteams}
function New-LibraryGame([string]$Library,[string]$InstallDir='自定义 AC8'){
 $game=Join-Path $Library ('steamapps/common/'+$InstallDir)
 New-Item -ItemType Directory -Path (Join-Path $game 'Game/Binaries/Win64') -Force | Out-Null
 Set-Content -LiteralPath (Join-Path $game 'Game/Binaries/Win64/AceCombat8.exe') -Value 'fixture'
 Set-Content -LiteralPath (Join-Path $Library 'steamapps/appmanifest_2288340.acf') -Value ('"AppState" { "appid" "2288340" "installdir" "'+$InstallDir+'" }') -Encoding UTF8
 return $game
}
$count=0
function Pass($Text){$script:count++;Write-Host "PASS $Text"}
$game=New-LibraryGame $steam
$before=@(Get-ChildItem -LiteralPath $root -Recurse -File | ForEach-Object {$_.FullName+'|'+(Get-FileHash -LiteralPath $_.FullName).Hash}) -join "`n"
$result=Find-AC8Installations '' ''
if($result.GamePath -ne $game -or $result.SteamPath -ne $exe){throw 'Default library detection failed'}
Pass 'Steam default library and custom install folder'
$external=Join-Path $root '另一个盘符 游戏库'
$externalGame=New-LibraryGame $external 'AC8-custom'
$libraryFile=Join-Path $steam 'steamapps/libraryfolders.vdf'
$escaped=$external.Replace('\','\\')
Set-Content -LiteralPath $libraryFile -Value ('// comment'+"`n"+'"libraryfolders" { "1" { "path" "'+$escaped+'" "apps" { "2288340" "1" } } }') -Encoding UTF8
$result=Find-AC8Installations '' ''
if($result.GamePath -or $result.GameCandidates.Count -ne 2 -or $result.GameCandidates -notcontains $externalGame){throw 'Multiple libraries were silently selected or missed'}
Pass 'modern multi-library format, escaped paths, comments and ambiguity'
$result=Find-AC8Installations $externalGame $exe
if($result.GamePath -ne $externalGame){throw 'Manual selection overwritten'}
$result=Find-AC8Installations (Join-Path $root 'stale') $exe
if($result.GamePath -or !$result.Warnings.Count){throw 'Stale path prevented discovery'}
Pass 'valid manual paths retained and stale paths skipped'
Set-Content -LiteralPath $libraryFile -Value ('"LibraryFolders" { "1" "'+$escaped+'" }') -Encoding UTF8
$result=Find-AC8Installations '' ''
if($result.GameCandidates -notcontains $externalGame){throw 'Legacy library format failed'}
Pass 'legacy Steam library format'
$used=@(Get-PSDrive -PSProvider FileSystem | ForEach-Object Name)
$missingDrive=[string]([char[]]'ZYXWVUTSRQPONMLKJIHGFEDCBA' | Where-Object {$_ -notin $used} | Select-Object -First 1)
if(!$missingDrive){throw 'No unused drive letter available for the fixture'}
$missing=$missingDrive+':/RemovedSteamLibrary'
$absent=Join-Path $root 'removed-library'
Set-Content -LiteralPath $libraryFile -Value ('"LibraryFolders" { "1" "'+$missing+'" "2" "'+$absent.Replace('\','\\')+'" "3" "'+$escaped+'" "4" "relative-library" }') -Encoding UTF8
$result=Find-AC8Installations ($missing+'/old-game') ($missing+'/steam.exe')
if($result.GameCandidates.Count -ne 2 -or $result.GameCandidates -notcontains $externalGame -or $result.GamePath){throw 'Invalid libraries blocked valid libraries'}
foreach($ignored in $missing,$absent,'relative-library'){
 if(!(($result.Warnings -join ' ').Contains($ignored))){throw "Missing diagnostic for $ignored"}
}
Pass 'missing drive, stale library and relative path are isolated in multi-library discovery'

Set-Content -LiteralPath $libraryFile -Value '"libraryfolders" {' -Encoding UTF8
$result=Find-AC8Installations '' ''
if($result.GamePath -ne $game -or !$result.Warnings.Count){throw 'Malformed library file blocked partial discovery'}
Pass 'malformed metadata gives warning without losing valid default library'
Set-Content -LiteralPath (Join-Path $steam 'steamapps/appmanifest_2288340.acf') -Value '"AppState" { "appid" "2288340" "installdir" "..\\..\\outside" }'
$result=Find-AC8Installations '' ''
if($result.GameCandidates.Count){throw 'Escaping or nonexistent path accepted'}
Pass 'manifest path escape rejected'
$script:testSteams=@()
$result=Find-AC8Installations '' ''
if($result.GamePath -or $result.SteamPath -or $result.GameCandidates.Count){throw 'No-installation fallback failed'}
Pass 'no installation leaves manual inputs available'
$steam2=Join-Path $root 'Steam2';New-Item -ItemType Directory -Path $steam2 | Out-Null
$exe2=Join-Path $steam2 'steam.exe';Set-Content -LiteralPath $exe2 -Value 'fixture'
$script:testSteams=@($exe,$exe2)
$result=Find-AC8Installations '' ''
if($result.SteamPath -or $result.SteamCandidates.Count -ne 2){throw 'Multiple Steam clients silently selected'}
Pass 'multiple Steam clients require a choice'
$readonlyBefore=@(Get-ChildItem -LiteralPath $root -Recurse -File | ForEach-Object {$_.FullName+'|'+(Get-FileHash -LiteralPath $_.FullName).Hash}) -join "`n"
$null=Find-AC8Installations '' ''
$readonlyAfter=@(Get-ChildItem -LiteralPath $root -Recurse -File | ForEach-Object {$_.FullName+'|'+(Get-FileHash -LiteralPath $_.FullName).Hash}) -join "`n"
if($readonlyBefore -ne $readonlyAfter){throw 'Discovery modified files'}
Pass 'discovery leaves manifests and games byte-identical'
& {
 function Get-ItemProperty {
  param($LiteralPath,$ErrorAction)
  return [pscustomobject]@{SteamPath=$missing;InstallPath=$steam;SteamExe=($missing+'/steam.exe')}
 }
 function Get-Process {param($Name,$ErrorAction) return $null}
 $diagnostics=[Collections.Generic.List[string]]::new()
 $clients=@(& $script:realSteamDiscovery ($missing+'/steam.exe') $diagnostics)
 if($clients -notcontains $exe -or !(($diagnostics -join ' ').Contains($missing))){throw 'Invalid registry or saved Steam path blocked valid registry registration'}
}
Pass 'stale Steam registration and saved executable do not block another registry path'
& {
 function Test-Path {
  param($LiteralPath,$PathType,$ErrorAction)
  if($LiteralPath -eq $external){throw [UnauthorizedAccessException]::new('fixture access denied')}
  Microsoft.PowerShell.Management\Test-Path @PSBoundParameters
 }
 $script:testSteams=@($exe)
 $null=New-LibraryGame $steam
 Set-Content -LiteralPath $libraryFile -Value ('"LibraryFolders" { "1" "'+$escaped+'" }') -Encoding UTF8
 $result=Find-AC8Installations '' ''
 if($result.GamePath -ne $game -or !(($result.Warnings -join ' ').Contains('fixture access denied'))){throw 'Inaccessible library aborted discovery'}
}
Pass 'inaccessible library does not block a valid installation'
Write-Host "PASS $count discovery scenarios. No live registry or game changed."
exit 0
