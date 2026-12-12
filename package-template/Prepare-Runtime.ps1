param([string]$PackageRoot=$PSScriptRoot,[string]$ArchivePath='')
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Cleanup-Core.ps1')

$root=(Get-Item -LiteralPath $PackageRoot).FullName
Assert-AC8PortableLayout $root
Assert-AC8NoLinks $root
$info=Get-Content -LiteralPath (Join-Path $root 'package-info.json') -Raw -Encoding UTF8 | ConvertFrom-Json
if($info.release_channel -ne 'community-portable'){throw '请从社区独立维护版便携包运行此脚本。'}

$required=[ordered]@{
 'Game/Binaries/Win64/dwmapi.dll'='dwmapi.dll'
 'Game/Binaries/Win64/ue4ss/UE4SS.dll'='ue4ss/UE4SS.dll'
}
$dependencies=Get-Content -LiteralPath (Join-Path $root 'runtime-dependencies.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$manifest=Get-Content -LiteralPath (Join-Path $root 'payload-manifest.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$source=$dependencies.upstream_archive
if(!$source -or [string]$source.url -cnotmatch '^https://github\.com/UE4SS-RE/RE-UE4SS/releases/download/experimental/UE4SS_v[\d.]+-\d+-g[a-f0-9]+\.zip$' -or
   [string]$source.sha256 -notmatch '^[a-f0-9]{64}$' -or @($dependencies.files).Count -ne $required.Count){
 throw 'UE4SS 官方下载信息无效。请重新解压便携包。'
}

$operation=Enter-AC8Operation $root
$temporary=$null
try{
 $missing=@()
 foreach($path in $required.Keys){
  $entry=@($dependencies.files | Where-Object path -CEQ $path)
  $listed=@($manifest | Where-Object {($_.Path -replace '\\','/') -ceq $path})
  if($entry.Count -ne 1 -or $entry[0].archive_path -cne $required[$path] -or
     $entry[0].bytes -le 0 -or [string]$entry[0].sha256 -notmatch '^[a-f0-9]{64}$' -or
     $listed.Count -ne 1 -or $listed[0].SHA256 -ne $entry[0].sha256){
   throw "UE4SS 校验清单不一致。请重新解压便携包。文件 $path"
  }
  $destination=Join-Path $root ('payload/'+$path)
  Assert-AC8NoLinks (Split-Path $destination -Parent)
  if(Test-Path -LiteralPath $destination){
   Assert-AC8NoLinks $destination
   if(!(Test-Path -LiteralPath $destination -PathType Leaf) -or
      (Get-AC8FileHash -LiteralPath $destination).Hash -ne $entry[0].sha256){
    throw "已有 UE4SS 文件未通过 SHA-256 校验，已保留原文件。请重新解压到新目录，或移走异常文件后重试。文件 $path"
   }
  }else{
   $missing+=[pscustomobject]@{Path=$destination;ArchivePath=$required[$path];Bytes=$entry[0].bytes;SHA256=$entry[0].sha256}
  }
 }
 if(!$missing.Count){Write-Host 'UE4SS 运行时已齐全，校验通过。';return}

 # Extract to the package's own volume, outside payload. Only fully verified files are moved into place.
 $temporary=Join-Path $root ('.ac8-runtime-'+[guid]::NewGuid().ToString('N'))
 $null=New-Item -ItemType Directory -Path $temporary
 if(!$ArchivePath){
  $ArchivePath=Join-Path $temporary 'UE4SS.zip'
  Write-Host '正在从 UE4SS 官方 GitHub 发布页下载运行时…'
  $protocol=[Net.ServicePointManager]::SecurityProtocol
  try{
   [Net.ServicePointManager]::SecurityProtocol=$protocol -bor [Net.SecurityProtocolType]::Tls12
   Invoke-WebRequest -Uri $source.url -OutFile $ArchivePath -UseBasicParsing -TimeoutSec 120
  }finally{[Net.ServicePointManager]::SecurityProtocol=$protocol}
 }
 $ArchivePath=(Get-Item -LiteralPath $ArchivePath).FullName
 Add-Type -AssemblyName System.IO.Compression
 $stream=[IO.File]::Open($ArchivePath,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
 try{
  $sha=[Security.Cryptography.SHA256]::Create()
  try{$digest=[BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-','')}finally{$sha.Dispose()}
  if($digest -ne $source.sha256){throw 'UE4SS ZIP 的 SHA-256 校验失败。请重新下载指定的官方版本。'}
  $stream.Position=0
  $zip=[IO.Compression.ZipArchive]::new($stream,[IO.Compression.ZipArchiveMode]::Read,$true)
  try{
   $staged=@(foreach($item in $missing){
    $member=$zip.GetEntry($item.ArchivePath)
    if(!$member -or $member.Length -ne $item.Bytes){throw "UE4SS ZIP 中的文件缺失或长度不匹配。文件 $($item.ArchivePath)"}
    $file=Join-Path $temporary ([IO.Path]::GetFileName($item.Path))
    $memberStream=$member.Open()
    try{
     $fileStream=[IO.File]::Open($file,[IO.FileMode]::CreateNew)
     try{$memberStream.CopyTo($fileStream)}finally{$fileStream.Dispose()}
    }finally{$memberStream.Dispose()}
    if((Get-AC8FileHash -LiteralPath $file).Hash -ne $item.SHA256){throw "UE4SS DLL 的 SHA-256 校验失败。文件 $($item.ArchivePath)"}
    [pscustomobject]@{Source=$file;Destination=$item.Path}
   })
  }finally{$zip.Dispose()}
 }finally{$stream.Dispose()}

 foreach($item in $staged){[IO.File]::Move($item.Source,$item.Destination)}
 Write-Host 'UE4SS 运行时准备完成。可打开 AC8 Integrated.exe 检查环境。'
}finally{
 try{if($temporary -and (Test-Path -LiteralPath $temporary)){Remove-Item -LiteralPath $temporary -Recurse -Force}}
 finally{Exit-AC8Operation $operation}
}
