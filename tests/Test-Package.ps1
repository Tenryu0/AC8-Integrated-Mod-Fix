$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
$root=Join-Path $repo ('native/test-runtime/package-'+[guid]::NewGuid().ToString('N'))
Copy-Item -LiteralPath (Join-Path $repo 'package-template') -Destination $root -Recurse
foreach($name in @('tools','models')){Copy-Item -LiteralPath (Join-Path $repo $name) -Destination $root -Recurse}
. (Join-Path $PSScriptRoot 'Set-PortableFixtureMetadata.ps1')
$manifest=@(Set-AC8PortableFixtureMetadata $root)
$payload=Join-Path $root 'payload'
& (Join-Path $root 'Check-Package.ps1') -PackageRoot $root
$metadata=Join-Path $root 'package-info.json'
$originalInfo=Get-Content -LiteralPath $metadata -Raw
@{release_channel='unofficial-portable';native_sha256=('0'*64)} | ConvertTo-Json | Set-Content -LiteralPath $metadata
$caught=$false;try{& (Join-Path $root 'Check-Package.ps1') -PackageRoot $root}catch{if($_ -notmatch 'Native MouseAim DLL'){throw};$caught=$true}
if(!$caught){throw 'Native digest mismatch was accepted'}
Set-Content -LiteralPath $metadata -Value $originalInfo
$gate=Join-Path $root 'validation-status.json';$backup=Join-Path $root 'validation-status.original'
Rename-Item -LiteralPath $gate -NewName 'validation-status.original'
$caught=$false;try{& (Join-Path $root 'Check-Package.ps1') -PackageRoot $root}catch{if($_ -notmatch 'validation-status.json'){throw};$caught=$true}
if(!$caught){throw 'Regression: missing startup gate was accepted'}
Set-Content -LiteralPath $gate -Value '{"deploymentAllowed":false}'
$caught=$false;try{& (Join-Path $root 'Check-Package.ps1') -PackageRoot $root}catch{$caught=$true}
if(!$caught){throw 'Disabled deployment gate was accepted'}
Copy-Item -LiteralPath $backup -Destination $gate -Force
$originalManifest=Get-Content -LiteralPath (Join-Path $root 'payload-manifest.json') -Raw
$duplicates=@($manifest);$duplicates[1]=$duplicates[0]
ConvertTo-Json -InputObject $duplicates -Depth 4 | Set-Content (Join-Path $root 'payload-manifest.json')
$caught=$false;try{& (Join-Path $root 'Check-Package.ps1') -PackageRoot $root}catch{if($_ -notmatch 'Duplicate payload'){throw};$caught=$true}
if(!$caught){throw 'Duplicate manifest entry accepted'}
Set-Content -LiteralPath (Join-Path $root 'payload-manifest.json') -Value $originalManifest
Add-Content -LiteralPath (Join-Path $payload 'Game/Binaries/Win64/ue4ss/Mods/mods.txt') -Value 'test tamper'
$caught=$false;try{& (Join-Path $root 'Check-Package.ps1') -PackageRoot $root}catch{$caught=$true}
if(!$caught){throw 'Tampered payload was accepted'}
Write-Host 'PASS package preflight; missing validation-status, disabled gate and changed payload all fail before installation.'
