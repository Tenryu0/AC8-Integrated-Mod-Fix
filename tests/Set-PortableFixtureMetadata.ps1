# Script-only fixture. Production packaging always supplies a compiled native DLL.
function Set-AC8PortableFixtureMetadata([string]$Root) {
 $payload=Join-Path $Root 'payload'
 $native=Join-Path $payload 'Game/Binaries/Win64/ue4ss/Mods/AC8MouseAim/Scripts/ac8_mouse_aim_010.dll'
 [IO.File]::WriteAllText($native,'Test fixture only.')
 @{release_channel='unofficial-portable';native_sha256=(Get-FileHash -LiteralPath $native).Hash} |
  ConvertTo-Json | Set-Content -LiteralPath (Join-Path $Root 'package-info.json')
 $manifest=@(Get-ChildItem -LiteralPath $payload -File -Recurse | ForEach-Object {
  [pscustomobject]@{Path=$_.FullName.Substring($payload.Length+1);SHA256=(Get-FileHash -LiteralPath $_.FullName).Hash}
 })
 ConvertTo-Json -InputObject $manifest -Depth 5 | Set-Content -LiteralPath (Join-Path $Root 'payload-manifest.json')
 return $manifest
}
