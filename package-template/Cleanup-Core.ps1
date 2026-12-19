. ([IO.Path]::Combine($PSScriptRoot,'PowerShell-Compat.ps1'))
# Shared by the session launcher, persistent shared-UE4SS provisioning, and historical recovery tool.
$AC8LoaderHashes=@(
 'CF440B9EB8643BB7C434ACFDA696AEE57FD981D185DCA5E57FB8DBB18F8FC1CD',
 '21FAFB3E49958E2B16721D57D5C1AF3EFCAAAE6D91A430BB6124A67E80F5FB42'
)
function Write-AC8Json($Value,[string]$Path) {
 $Value | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath ($Path+'.tmp') -Encoding UTF8
 Move-Item -LiteralPath ($Path+'.tmp') -Destination $Path -Force
}
function Assert-AC8NoLinks([string]$Path,[switch]$Tree) {
 $item=Get-Item -LiteralPath $Path -Force
 while($item){
  if(($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){throw "Filesystem link refused: $($item.FullName)"}
  if($item -is [IO.FileInfo]){$item=$item.Directory}else{$item=$item.Parent}
 }
 if($Tree -and (Test-Path -LiteralPath $Path -PathType Container)){
  foreach($child in Get-ChildItem -LiteralPath $Path -Force){Assert-AC8NoLinks $child.FullName -Tree}
 }
}
function Get-AC8Snapshot([string]$Path) {
 Assert-AC8NoLinks $Path -Tree
 if(Test-Path -LiteralPath $Path -PathType Leaf){
  return @([pscustomobject]@{Path='';SHA256=(Get-AC8FileHash -LiteralPath $Path).Hash})
 }
 $files=@(Get-ChildItem -LiteralPath $Path -File -Recurse -Force | Sort-Object FullName)
 return @($files | ForEach-Object {[pscustomobject]@{Path=$_.FullName.Substring($Path.Length+1);SHA256=(Get-AC8FileHash -LiteralPath $_.FullName).Hash}})
}
function Assert-AC8Snapshot([string]$Path,$Expected) {
 $actual=@(Get-AC8Snapshot $Path)
 if(($actual | ConvertTo-Json -Depth 4 -Compress) -ne (@($Expected) | ConvertTo-Json -Depth 4 -Compress)){throw "Contents changed or backup verification failed: $Path"}
}

# Never enumerate or copy the user's Mods directory. Only the two reserved mod
# folders may be recursively archived. All other owned targets are single files.
$AC8ModPaths=@('ue4ss/Mods/AC8MouseAim','ue4ss/Mods/AC8SourceInit')
$AC8Parents=@('ue4ss','ue4ss/Mods','ue4ss/Mods/shared','ue4ss/Mods/shared/UEHelpers')
$AC8Support=@('ue4ss/UE4SS.dll','ue4ss/UE4SS-settings.ini','ue4ss/LICENSE','ue4ss/Mods/shared/UEHelpers/UEHelpers.lua')
$AC8Marker='ue4ss/AC8SourceInit-owner.txt'
$AC8SharedLedger='ue4ss/ac8-shared-runtime.json'

function Install-AC8SharedRuntime {
 param([Parameter(Mandatory=$true)][string]$PackageRoot,[Parameter(Mandatory=$true)][string]$GameRoot,[string]$ArchivePath='')
 if(Get-Process -Name AceCombat8 -ErrorAction SilentlyContinue){throw '请先正常退出游戏，再安装或检测共享 UE4SS。'}
 if(!(Get-Command Get-AC8SharedRuntimeState -ErrorAction SilentlyContinue)){. (Join-Path $PSScriptRoot 'Install-Common.ps1')}
 $game=[IO.Path]::GetFullPath($GameRoot).TrimEnd('\','/')
 $w64=[IO.Path]::GetFullPath((Join-Path $game 'Game/Binaries/Win64'))
 Assert-AC8NoLinks $w64
 $rt=Get-AC8SharedRuntimeState $game
 if($rt.Compatible){
  return [pscustomobject]@{Action='Reused';Version=$rt.Version;ThirdPartyMods=$rt.ThirdPartyMods;Message=$rt.Message}
 }
 if($rt.Status -ne 'Absent'){
  Stop-AC8Problem 'SHARED_RUNTIME_CONFLICT' $rt.Message '请先核对游戏目录中现有 UE4SS 的来源与完整性，本工具不会覆盖或删除未知/残缺运行库。'
 }
 $payload=[IO.Path]::GetFullPath((Join-Path $PackageRoot 'payload/Game/Binaries/Win64'))
 $dwmSrc=Join-Path $payload 'dwmapi.dll'
 $dllSrc=Join-Path $payload 'ue4ss/UE4SS.dll'
 if(!(Test-Path -LiteralPath $dwmSrc -PathType Leaf) -or !(Test-Path -LiteralPath $dllSrc -PathType Leaf)){
  & (Join-Path $PackageRoot 'Prepare-Runtime.ps1') -PackageRoot $PackageRoot -ArchivePath $ArchivePath
 }
 $deps=Get-Content -LiteralPath (Join-Path $PackageRoot 'runtime-dependencies.json') -Raw -Encoding UTF8 | ConvertFrom-Json
 foreach($entry in $deps.files){
  $src=Join-Path $PackageRoot ('payload/'+$entry.path)
  if(!(Test-Path -LiteralPath $src -PathType Leaf) -or (Get-AC8FileHash -LiteralPath $src).Hash -ine $entry.sha256){
   throw "便携包内共享运行库校验失败：$($entry.path)。请先运行 Prepare-Runtime.cmd。"
  }
 }
 $operation=Enter-AC8Operation $game
 $createdFiles=@()
 $createdDirs=@()
 try{
  $rtCheck=Get-AC8SharedRuntimeState $game
  if($rtCheck.Compatible){return [pscustomobject]@{Action='Reused';Version=$rtCheck.Version;ThirdPartyMods=$rtCheck.ThirdPartyMods;Message=$rtCheck.Message}}
  if($rtCheck.Status -ne 'Absent'){throw $rtCheck.Message}

  foreach($rel in $AC8Parents){
   $dir=Join-Path $w64 $rel
   if(!(Test-Path -LiteralPath $dir)){
    New-Item -ItemType Directory -Path $dir | Out-Null
    $createdDirs+=$rel
   }
   Assert-AC8NoLinks $dir
  }
  $copyList=@('dwmapi.dll','ue4ss/UE4SS.dll','ue4ss/UE4SS-settings.ini','ue4ss/LICENSE','ue4ss/Mods/shared/UEHelpers/UEHelpers.lua','ue4ss/Mods/mods.txt')
  foreach($rel in $copyList){
   $dst=Join-Path $w64 $rel
   if(Test-Path -LiteralPath $dst){Assert-AC8NoLinks $dst;continue}
   $src=Join-Path $payload $rel
   if(!(Test-Path -LiteralPath $src -PathType Leaf)){continue}
   Assert-AC8NoLinks (Split-Path $dst -Parent)
   if($rel -eq 'ue4ss/Mods/mods.txt'){
    # Neutral shared mods.txt without hardcoding AC8MouseAim; flight control uses its own enabled.txt.
    $text="Keybinds : 1`r`n"
    [IO.File]::WriteAllText($dst,$text,[Text.UTF8Encoding]::new($false))
   }else{
    [IO.File]::Copy($src,$dst,$false)
   }
   $createdFiles+=[pscustomobject]@{Path=$rel;SHA256=(Get-AC8FileHash -LiteralPath $dst).Hash}
  }
  $verify=Get-AC8SharedRuntimeState $game
  if(!$verify.Compatible){throw '共享 UE4SS 安装后校验失败，已回滚。'}
  $ledgerPath=Join-Path $w64 $AC8SharedLedger
  $ledgerObj=[pscustomobject]@{
   schema=1
   provisioned_by='AC8-Integrated'
   version=[string]$deps.version
   installed_utc=[DateTime]::UtcNow.ToString('o')
   created_files=$createdFiles
   created_dirs=$createdDirs
  }
  Write-AC8Json $ledgerObj $ledgerPath
  return [pscustomobject]@{
   Action='Installed';Version=[string]$deps.version;ThirdPartyMods=$verify.ThirdPartyMods
   Message="已自动安装并校验共享 $($deps.version) 到游戏目录（退出游戏保留，供第三方 MOD 共享）。"
  }
 }catch{
  # Atomic rollback: remove ONLY files and empty directories created during this failed provision.
  for($i=$createdFiles.Count-1;$i -ge 0;$i--){
   $f=Join-Path $w64 $createdFiles[$i].Path
   try{if(Test-Path -LiteralPath $f -PathType Leaf){Remove-Item -LiteralPath $f -Force}}catch{}
  }
  $lp=Join-Path $w64 $AC8SharedLedger
  try{if(Test-Path -LiteralPath $lp -PathType Leaf){Remove-Item -LiteralPath $lp -Force}}catch{}
  for($i=$createdDirs.Count-1;$i -ge 0;$i--){
   $d=Join-Path $w64 $createdDirs[$i]
   try{if(Test-Path -LiteralPath $d -PathType Container){[IO.Directory]::Delete($d,$false)}}catch{}
  }
  throw
 }finally{Exit-AC8Operation $operation}
}

function Uninstall-AC8SharedRuntime {
 param([Parameter(Mandatory=$true)][string]$GameRoot,[Parameter(Mandatory=$true)][string]$BackupRoot,[switch]$CheckOnly)
 if(Get-Process -Name AceCombat8 -ErrorAction SilentlyContinue){throw '请先正常退出游戏，再卸载共享 UE4SS。'}
 if(!(Get-Command Get-AC8ThirdPartyMods -ErrorAction SilentlyContinue)){. (Join-Path $PSScriptRoot 'Install-Common.ps1')}
 $game=[IO.Path]::GetFullPath($GameRoot).TrimEnd('\','/')
 $w64=[IO.Path]::GetFullPath((Join-Path $game 'Game/Binaries/Win64'))
 Assert-AC8NoLinks $w64
 $backup=[IO.Path]::GetFullPath($BackupRoot).TrimEnd('\','/')
 if($backup.Equals($game,[StringComparison]::OrdinalIgnoreCase) -or $backup.StartsWith($game+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)){throw 'Cleanup backup must be outside the game directory.'}
 $operation=$null
 if(!$CheckOnly){$operation=Enter-AC8Operation $game}
 try{
  foreach($rel in $AC8Marker,'ue4ss/Mods/AC8MouseAim','ue4ss/Mods/AC8SourceInit'){
   if(Test-Path -LiteralPath (Join-Path $w64 $rel)){throw "仍存在飞控会话文件 $rel，请先运行清理/恢复工具。"}
  }
  $ledgerPath=Join-Path $w64 $AC8SharedLedger
  if(!(Test-Path -LiteralPath $ledgerPath -PathType Leaf)){
   throw '未找到本工具的共享 UE4SS 归属记录（ac8-shared-runtime.json）。共享 UE4SS 可能由你手动或其他工具安装，已保留原文件。'
  }
  Assert-AC8NoLinks $ledgerPath
  $ledger=Get-Content -LiteralPath $ledgerPath -Raw -Encoding UTF8 | ConvertFrom-Json
  if($ledger.provisioned_by -ne 'AC8-Integrated'){throw '共享 UE4SS 归属标识不符，已保留原文件。'}
  $thirdParty=@(Get-AC8ThirdPartyMods $game)
  if($thirdParty.Count){
   throw ('检测到第三方 MOD（'+($thirdParty -join '、')+'），已拒绝卸载共享 UE4SS，以免破坏其他 MOD。')
  }
  $modsDir=Join-Path $w64 'ue4ss/Mods'
  if(Test-Path -LiteralPath $modsDir -PathType Container){
   $extraFiles=@(Get-ChildItem -LiteralPath $modsDir -File -Force | Where-Object {$_.Name -ine 'mods.txt'})
   if($extraFiles.Count){throw 'Mods 目录存在其他第三方文件，已拒绝卸载共享 UE4SS。'}
  }
  $allowedShared=@('dwmapi.dll','ue4ss/UE4SS.dll','ue4ss/UE4SS-settings.ini','ue4ss/LICENSE','ue4ss/Mods/shared/UEHelpers/UEHelpers.lua','ue4ss/Mods/mods.txt')
  $plans=@()
  foreach($entry in @($ledger.created_files)){
   $rel=[string]$entry.Path
   if($rel -notin $allowedShared){throw "共享归属清单包含非法路径：$rel"}
   $full=Join-Path $w64 $rel
   if(!(Test-Path -LiteralPath $full)){continue}
   if(!(Test-Path -LiteralPath $full -PathType Leaf)){throw "预期为文件：$rel"}
   $snap=@(Get-AC8Snapshot $full)
   if($rel -in 'dwmapi.dll','ue4ss/UE4SS.dll' -and $snap[0].SHA256 -ine [string]$entry.SHA256){
    throw "共享运行库 $rel 已被外部修改或升级，已保留原文件。"
   }
   $plans+=[pscustomobject]@{Name=$rel;Files=$snap}
  }
  # Also remove UE4SS.log if present and owned ledger itself.
  foreach($extra in 'ue4ss/UE4SS.log',$AC8SharedLedger){
   $full=Join-Path $w64 $extra
   if(Test-Path -LiteralPath $full -PathType Leaf){
    $plans+=[pscustomobject]@{Name=$extra;Files=@(Get-AC8Snapshot $full)}
   }
  }
  if($CheckOnly){
   Write-Host ('SHARED RUNTIME UNINSTALL CHECK: '+((@($plans | ForEach-Object Name)) -join ', ')+'. No files changed.')
   return $null
  }
  New-Item -ItemType Directory -Path $backup -Force | Out-Null
  $archive=Join-Path $backup ('shared-runtime-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Path $archive | Out-Null
  foreach($plan in $plans){
   $src=Join-Path $w64 $plan.Name
   $dst=Join-Path $archive $plan.Name
   [void][IO.Directory]::CreateDirectory((Split-Path $dst -Parent))
   Copy-Item -LiteralPath $src -Destination $dst -Force
   Assert-AC8Snapshot $dst $plan.Files
  }
  foreach($plan in $plans){
   $target=Join-Path $w64 $plan.Name
   Assert-AC8Snapshot $target $plan.Files
   Remove-Item -LiteralPath $target -Force
  }
  $dirs=@($ledger.created_dirs)
  [array]::Reverse($dirs)
  foreach($dir in $dirs){
   $path=Join-Path $w64 $dir
   if(Test-Path -LiteralPath $path -PathType Container){
    Assert-AC8NoLinks $path
    try{[IO.Directory]::Delete($path,$false)}catch [IO.IOException]{}
   }
  }
  Write-Host "SHARED RUNTIME UNINSTALLED: 已安全备份并移除本工具安装的共享 UE4SS。备份位置：$archive"
  return $archive
 }finally{Exit-AC8Operation $operation}
}

function Install-AC8Session($Payload,$Win64,$Features,$Session,$RecordPath){
 function Record-Component($Rel,$Digest){
  $Session.Files+=[pscustomobject]@{Name=$Rel;SHA256=$Digest}
  Write-AC8Json $Session $RecordPath
 }
 function Add-SessionFile($Rel,$Source,$Text){
  $dst=Join-Path $Win64 $Rel
  Assert-AC8NoLinks (Split-Path $dst -Parent)
  if($Source){
   $hash=(Get-AC8FileHash -LiteralPath $Source).Hash
   [IO.File]::Copy($Source,$dst,$false)
  }else{
   $bytes=[Text.Encoding]::ASCII.GetBytes($Text)
   $sha=[Security.Cryptography.SHA256]::Create()
   try{$hash=[BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-','')}finally{$sha.Dispose()}
   $stream=[IO.File]::Open($dst,[IO.FileMode]::CreateNew)
   try{$stream.Write($bytes,0,$bytes.Length)}finally{$stream.Dispose()}
  }
  Record-Component $Rel $hash
 }
 $borrow=Test-Path -LiteralPath (Join-Path $Win64 'dwmapi.dll')
 foreach($rel in $AC8Parents){
  $dir=Join-Path $Win64 $rel
  if(!(Test-Path -LiteralPath $dir)){
   New-Item -ItemType Directory -Path $dir | Out-Null
   $Session.CreatedDirs+=$rel
   Write-AC8Json $Session $RecordPath
  }
  Assert-AC8NoLinks $dir
  if($rel -eq 'ue4ss'){Add-SessionFile $AC8Marker $null $Session.Id}
 }
 foreach($rel in $AC8Support){
  $file=Join-Path $Win64 $rel
  if(Test-Path -LiteralPath $file){Assert-AC8NoLinks $file;continue}
  Add-SessionFile $rel (Join-Path $Payload $rel) $null
 }
 $mods=Join-Path $Win64 'ue4ss/Mods'
 foreach($rel in $AC8ModPaths){
  if($rel -like '*/AC8SourceInit' -and !$Features.MissileEnhancement){continue}
  $dst=Join-Path $Win64 $rel
  New-Item -ItemType Directory -Path $dst | Out-Null
  Record-Component $rel ''
  Copy-Item -LiteralPath (Join-Path $Payload "$rel/Scripts") -Destination $dst -Recurse
  foreach($file in Get-ChildItem -LiteralPath (Join-Path $Payload $rel) -Force | Where-Object Name -ne 'Scripts'){
   Copy-Item -LiteralPath $file.FullName -Destination $dst -Recurse
  }
  if($rel -like '*/AC8SourceInit'){
   $mode=$Features.MissileMode
   if($mode -eq 'custom'){$mode+=':'+($Features.Options -join ',')}
   Set-Content -LiteralPath (Join-Path $dst 'Scripts/installation_mode.lua') -Value ("return '"+$mode+"'") -Encoding ASCII
  }
  # Use UE4SS's own per-mod flag; never rewrite an existing mods.txt.
  [IO.File]::WriteAllBytes((Join-Path $dst 'enabled.txt'),[byte[]]@())
 }
 if(!(Test-Path -LiteralPath (Join-Path $mods 'mods.txt')) -and 'ue4ss/Mods' -in $Session.CreatedDirs){
  $list="AC8MouseAim : 1`r`n"
  if($Features.MissileEnhancement){$list="AC8SourceInit : 1`r`n"+$list}
  Add-SessionFile 'ue4ss/Mods/mods.txt' $null $list
 }
 if('ue4ss' -in $Session.CreatedDirs){Record-Component 'ue4ss/UE4SS.log' ''}
 if(!$borrow){Add-SessionFile 'dwmapi.dll' (Join-Path $Payload 'dwmapi.dll') $null}
 $appIdDst=Join-Path $Win64 'steam_appid.txt'
 if(Test-Path -LiteralPath $appIdDst){
  Assert-AC8NoLinks $appIdDst
  if(([string](Get-Content -LiteralPath $appIdDst -Raw -Encoding ASCII)).Trim() -cne '2288340'){throw 'Existing steam_appid.txt does not match 2288340.'}
 }else{
  Add-SessionFile 'steam_appid.txt' $null "2288340`r`n"
 }
}
function Invoke-AC8Cleanup {
 param([string]$GameRoot,[string]$BackupRoot,$State,[switch]$RecoverHistorical,[switch]$CheckOnly)
 if(Get-Process -Name AceCombat8 -ErrorAction SilentlyContinue){throw 'Close AC8 normally before cleanup.'}
 $game=[IO.Path]::GetFullPath($GameRoot).TrimEnd('\','/')
 $operation=$null
 if(!$CheckOnly){$operation=Enter-AC8Operation $game}
 try {
 $w64=[IO.Path]::GetFullPath((Join-Path $game 'Game/Binaries/Win64'))
 if(!(Test-Path -LiteralPath (Join-Path $w64 'AceCombat8.exe') -PathType Leaf)){throw 'Select the game root containing Game/Binaries/Win64/AceCombat8.exe.'}
 Assert-AC8NoLinks $w64
 $backup=[IO.Path]::GetFullPath($BackupRoot).TrimEnd('\','/')
 if($backup.Equals($game,[StringComparison]::OrdinalIgnoreCase) -or $backup.StartsWith($game+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)){throw 'Cleanup backup must be outside the game directory.'}
 if($State -and [IO.Path]::GetFullPath([string]$State.Win64) -ne $w64){throw 'Session game path changed; refusing cleanup.'}
 $modern=$State -and $State.Scope -eq 'ComponentsV1'
 if($State.Scope -and !$modern){throw 'Unknown session scope'}
 $marker=Join-Path $w64 $AC8Marker
 $allowed=$AC8ModPaths+$AC8Support+@('dwmapi.dll','steam_appid.txt','ue4ss/Mods/mods.txt','ue4ss/UE4SS.log',$AC8Marker)
 $names=@()
 if($modern){
  foreach($entry in $State.Files){
   if($entry.Name -notin $allowed -or $entry.Name -in $names){throw 'Invalid session component'}
   $names+=[string]$entry.Name
  }
  $dirs=@($AC8Parents | Where-Object {$_ -in $State.CreatedDirs})
 }else{
  # Legacy records never prove ownership of an entire UE4SS installation.
  $dirs=@()
  $names=@($AC8ModPaths)+@($AC8Marker)
  if($State){$names+=@('dwmapi.dll','steam_appid.txt')}
  elseif(!(Test-Path -LiteralPath $marker)){
   if(!(Test-Path -LiteralPath (Join-Path $w64 'ue4ss/Mods/AC8MouseAim')) -and
      !(Test-Path -LiteralPath (Join-Path $w64 'ue4ss/Mods/AC8SourceInit'))){return $null}
   throw 'Ownership marker missing. Files retained.'
  }
 }
 $present=@($names | Where-Object {Test-Path -LiteralPath (Join-Path $w64 $_)})
 if(!$present.Count){return $null}
 if(!$State -and !$RecoverHistorical){throw 'No session record. Confirm historical ownership first.'}
 if(Test-Path -LiteralPath $marker){
  Assert-AC8NoLinks $marker
  $id=([string](Get-Content -LiteralPath $marker -Raw -Encoding UTF8)).Trim()
  if($State -and $id -ne $State.Id){throw 'Ownership marker mismatched. Files retained.'}
  $parsed=[guid]::Empty
  if(![guid]::TryParse($id,[ref]$parsed)){throw 'Unrecognized ownership marker. Files retained.'}
 }elseif($modern -or (Test-Path -LiteralPath (Join-Path $w64 'ue4ss'))){throw 'Ownership marker missing. Files retained.'}
 $plans=@()
 # Remove the marker last so failed cleanup can be retried.
 foreach($name in @($present | Where-Object {$_ -ne $AC8Marker})+@($present | Where-Object {$_ -eq $AC8Marker})){
  $path=Join-Path $w64 $name
  if($name -in $AC8ModPaths){
   if(!(Test-Path -LiteralPath $path -PathType Container)){throw "Expected mod directory: $name"}
  }elseif(!(Test-Path -LiteralPath $path -PathType Leaf)){throw "Expected a file: $name"}
  $snapshot=@(Get-AC8Snapshot $path)
  if($name -notin $AC8ModPaths -and $name -notin @($AC8Marker,'ue4ss/UE4SS.log')){
   $record=@($State.Files | Where-Object {$_.Name -eq $name})
   if($record.Count -gt 1){throw "Duplicate file record: $name"}
   if($record.Count){
    if($snapshot[0].SHA256 -ne $record[0].SHA256){
     if($name -like 'ue4ss/*' -and $name -ne 'ue4ss/UE4SS.dll'){continue}
     throw "Staged file changed; retained for review: $name"
    }
   }else{throw "No ownership record for $name"}
  }
  $plans+=[pscustomobject]@{Name=$name;Files=$snapshot;Removed=$false}
 }
 $names=@($plans | ForEach-Object Name)
 if($CheckOnly){Write-Host ('CLEANUP CHECK: recognized items: '+($present -join ', ')+'. No files changed.');return $null}
 New-Item -ItemType Directory -Path $backup -Force | Out-Null
 Assert-AC8NoLinks $backup
 $archive=Join-Path $backup ((Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N'))
 New-Item -ItemType Directory -Path $archive | Out-Null
 $report=[pscustomobject]@{Version=1;Win64=$w64;Status='backing-up';Items=$plans}
 $reportPath=Join-Path $archive 'cleanup-report.json'
 Write-AC8Json $report $reportPath
 foreach($plan in $plans){
  $src=Join-Path $w64 $plan.Name
  $dst=Join-Path $archive $plan.Name
  [void][IO.Directory]::CreateDirectory((Split-Path $dst -Parent))
  Copy-Item -LiteralPath $src -Destination $dst -Recurse -Force
  Assert-AC8Snapshot $dst $plan.Files
 }
 # In persistent shared-UE4SS mode, archive a read-only copy of UE4SS.log for diagnostics without removing it.
 $sharedLog=Join-Path $w64 'ue4ss/UE4SS.log'
 $archivedLog=Join-Path $archive 'ue4ss/UE4SS.log'
 if((Test-Path -LiteralPath $sharedLog -PathType Leaf) -and !(Test-Path -LiteralPath $archivedLog)){
  [void][IO.Directory]::CreateDirectory((Split-Path $archivedLog -Parent))
  Copy-Item -LiteralPath $sharedLog -Destination $archivedLog -Force
 }
 $report.Status='backup-verified';Write-AC8Json $report $reportPath
 foreach($plan in $plans){
  if(Get-Process -Name AceCombat8 -ErrorAction SilentlyContinue){throw "Game started during cleanup; backup retained at $archive"}
  $target=[IO.Path]::GetFullPath((Join-Path $w64 $plan.Name))
  if($target -notin @($names | ForEach-Object {Join-Path $w64 $_})){throw 'Cleanup target escaped allowlist.'}
  Assert-AC8Snapshot $target $plan.Files
  Remove-Item -LiteralPath $target -Recurse:($plan.Name -in $AC8ModPaths) -Force
  $plan.Removed=$true;Write-AC8Json $report $reportPath
 }
 $remaining=@($names | Where-Object {Test-Path -LiteralPath (Join-Path $w64 $_)})
 if($remaining.Count){throw ('Cleanup incomplete: '+($remaining -join ', '))}
 [array]::Reverse($dirs)
 foreach($dir in $dirs){
  $path=Join-Path $w64 $dir
  if(Test-Path -LiteralPath $path -PathType Container){
   Assert-AC8NoLinks $path
   try{[IO.Directory]::Delete($path,$false)}catch [IO.IOException]{}
  }
 }
 $report.Status='complete';Write-AC8Json $report $reportPath
 Write-Host "CLEANUP COMPLETE: session components removed. Verified backup: $archive"
 return $archive
 }finally{Exit-AC8Operation $operation}
}
