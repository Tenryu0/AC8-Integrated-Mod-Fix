param([string]$PackageRoot=$PSScriptRoot,[string]$ArchivePath='',[string]$InspectWin64='',[string]$InstallGameRoot='')
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Install-Common.ps1')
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
if(!$source -or [string]$source.url -cnotmatch '^https://github\.com/UE4SS-RE/RE-UE4SS/releases/download/(?:experimental|v[\d.]+(?:-[A-Za-z0-9._-]+)?)/UE4SS_v[\d.]+(?:-[A-Za-z0-9._-]+)?\.zip$' -or
   [string]$source.sha256 -notmatch '^[a-fA-F0-9]{64}$' -or @($dependencies.files).Count -ne $required.Count){
 throw 'UE4SS 官方下载信息无效。请重新解压便携包。'
}
if($info.runtime_version -and $dependencies.version -cne $info.runtime_version){
 throw '运行库版本与包内记录不一致。'
}
Write-Host ("目标运行库 "+$dependencies.version)

if($InspectWin64){
 if(!(Test-Path -LiteralPath $InspectWin64 -PathType Container)){throw 'Win64 目录不存在。'}
 Assert-AC8NoLinks $InspectWin64
 $gameDir=Split-Path (Split-Path (Split-Path ([IO.Path]::GetFullPath($InspectWin64)) -Parent) -Parent) -Parent
 $rt=Get-AC8SharedRuntimeState $gameDir
 if($rt.Status -eq 'Absent'){Write-Output 'Missing';return}
 if($rt.Compatible){Write-Output $rt.Version;return}
 throw ('UE4SS_PAIR_REJECTED '+$rt.Message)
}

$operation=Enter-AC8Operation $root
$temporary=$null
try{
 $missing=@()
 foreach($path in $required.Keys){
  $entry=@($dependencies.files | Where-Object path -CEQ $path)
  $listed=@($manifest | Where-Object {($_.Path -replace '\\','/') -ceq $path})
  if($entry.Count -ne 1 -or $entry[0].archive_path -cne $required[$path] -or
     $entry[0].bytes -le 0 -or [string]$entry[0].sha256 -notmatch '^[a-fA-F0-9]{64}$' -or
     $listed.Count -ne 1 -or $listed[0].SHA256 -ine $entry[0].sha256){
   throw "UE4SS 校验清单不一致。请重新解压便携包。文件 $path"
  }
  $destination=Join-Path $root ('payload/'+$path)
  Assert-AC8NoLinks (Split-Path $destination -Parent)
  if(Test-Path -LiteralPath $destination){
   Assert-AC8NoLinks $destination
   if(!(Test-Path -LiteralPath $destination -PathType Leaf) -or
      (Get-AC8FileHash -LiteralPath $destination).Hash -ine $entry[0].sha256){
    throw "已有 UE4SS 文件未通过 SHA-256 校验，已保留原文件。请重新解压到新目录，或移走异常文件后重试。文件 $path"
   }
  }else{
   $missing+=[pscustomobject]@{Path=$destination;ArchivePath=$required[$path];Bytes=$entry[0].bytes;SHA256=$entry[0].sha256}
  }
 }

 if($missing.Count){
  # If upgrading and the game directory already has the exact verified UE4SS 4.0.0 DLLs, reuse locally without re-downloading.
  $reusedFromGame=$false
  if(!$ArchivePath -and $InstallGameRoot){
   $gRoot=Resolve-AC8GameRoot $InstallGameRoot
   $rtLocal=Get-AC8SharedRuntimeState $gRoot
   if($rtLocal.Status -eq 'Compatible' -and $rtLocal.Version -ceq $dependencies.version){
    $temporary=Join-Path $root ('.ac8-runtime-'+[guid]::NewGuid().ToString('N'))
    $null=New-Item -ItemType Directory -Path $temporary
    $staged=@(foreach($item in $missing){
     $srcGame=Join-Path $gRoot ('Game/Binaries/Win64/'+$item.ArchivePath)
     $tmpFile=Join-Path $temporary ([IO.Path]::GetFileName($item.Path))
     Copy-Item -LiteralPath $srcGame -Destination $tmpFile -Force
     if((Get-AC8FileHash -LiteralPath $tmpFile).Hash -ine $item.SHA256){throw "游戏目录内 $($item.ArchivePath) 校验失败。"}
     [pscustomobject]@{Source=$tmpFile;Destination=$item.Path;SHA256=$item.SHA256}
    })
    foreach($item in $staged){[IO.File]::Move($item.Source,$item.Destination)}
    $reusedFromGame=$true
   }
  }

  if(!$reusedFromGame){
   $temporary=Join-Path $root ('.ac8-runtime-'+[guid]::NewGuid().ToString('N'))
   $null=New-Item -ItemType Directory -Path $temporary
   if(!$ArchivePath){
    $ArchivePath=Join-Path $temporary 'UE4SS.zip'
    Write-Host "正在从 UE4SS 官方 GitHub 发布页下载 $($dependencies.version)…"
    $protocol=[Net.ServicePointManager]::SecurityProtocol
    try{
     [Net.ServicePointManager]::SecurityProtocol=$protocol -bor [Net.SecurityProtocolType]::Tls12
     for($attempt=1;$attempt -le 3;$attempt++){
      try{
       Invoke-WebRequest -Uri $source.url -OutFile $ArchivePath -UseBasicParsing -TimeoutSec 120
       if((Get-AC8FileHash -LiteralPath $ArchivePath).Hash -ine $source.sha256){throw 'UE4SS ZIP SHA256 mismatch'}
       break
      }catch{
       if($attempt -eq 3){throw}
       Start-Sleep -Seconds $attempt
      }
     }
    }finally{[Net.ServicePointManager]::SecurityProtocol=$protocol}
   }
   $ArchivePath=(Get-Item -LiteralPath $ArchivePath).FullName
   Add-Type -AssemblyName System.IO.Compression
   $stream=[IO.File]::Open($ArchivePath,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
   try{
    $sha=[Security.Cryptography.SHA256]::Create()
    try{$digest=[BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-','')}finally{$sha.Dispose()}
    if($digest -ine $source.sha256){throw 'UE4SS ZIP 的 SHA-256 校验失败。请重新下载指定的官方版本。'}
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
      if((Get-AC8FileHash -LiteralPath $file).Hash -ine $item.SHA256){throw "UE4SS DLL 的 SHA-256 校验失败。文件 $($item.ArchivePath)"}
      [pscustomobject]@{Source=$file;Destination=$item.Path;SHA256=$item.SHA256}
     })
    }finally{$zip.Dispose()}
   }finally{$stream.Dispose()}

   $created=@()
   try{
    foreach($item in $staged){
     [IO.File]::Move($item.Source,$item.Destination)
     $created+=$item
    }
   }catch{
    foreach($item in $created){
     Assert-AC8NoLinks $item.Destination
     if((Get-AC8FileHash -LiteralPath $item.Destination).Hash -ieq $item.SHA256){
      [IO.File]::Move($item.Destination,$item.Source)
     }
    }
    throw
   }
  }
  Write-Host 'UE4SS 运行时准备完成。可打开 AC8 Integrated.exe 检查环境并保存设置。'
 }else{
  Write-Host 'UE4SS 运行时已齐全，校验通过。'
 }
}finally{
 try{if($temporary -and (Test-Path -LiteralPath $temporary)){Remove-Item -LiteralPath $temporary -Recurse -Force}}
 finally{Exit-AC8Operation $operation}
}

if($InstallGameRoot){
 $gRoot=Resolve-AC8GameRoot $InstallGameRoot
 $res=Install-AC8SharedRuntime -PackageRoot $root -GameRoot $gRoot
 Write-Host $res.Message
}
