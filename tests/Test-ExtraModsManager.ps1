$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '../package-template'
foreach($name in 'ExtraMods-GUI.ps1','ExtraMods-GUI.xaml','ExtraMods-Settings.ps1','ue4ss-mods/README.txt'){
 if(Test-Path (Join-Path $root $name)){throw "Unexpected component $name"}
}
foreach($file in Get-ChildItem $root -Recurse -Include '*.ps1','*.xaml'){
 if(Select-String -LiteralPath $file.FullName -Pattern 'ExtraMods|ue4ss-mods' -Quiet){throw "Manager reference in $file"}
}
Write-Host 'PASS no management controls, imports or deployment references'
