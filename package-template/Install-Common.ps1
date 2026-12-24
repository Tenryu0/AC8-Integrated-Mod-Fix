. ([IO.Path]::Combine($PSScriptRoot,'PowerShell-Compat.ps1'))

$script:AC8KnownSharedRuntimes=[ordered]@{
 'UE4SS4.0.0'=@{
  DwmapiSha256='21FAFB3E49958E2B16721D57D5C1AF3EFCAAAE6D91A430BB6124A67E80F5FB42'
  Ue4ssSha256='3843D81A8280096B0DE3C750EEBF15507E374C250DC551CBF07E7BE7ACC1E2BA'
 }
 'UE4SS3.0.1-1152-ge3ba1016'=@{
  DwmapiSha256='CF440B9EB8643BB7C434ACFDA696AEE57FD981D185DCA5E57FB8DBB18F8FC1CD'
  Ue4ssSha256='680A026890ABB4D0DF2211251F8DEFC1681A584275F1521DCC0FE30AF480006F'
 }
}
$script:AC8RequiredLuaExports=@(
 '??0Lua@LuaMadeSimple@RC@@QEAA@PEAUlua_State@@@Z',
 '??1Lua@LuaMadeSimple@RC@@QEAA@XZ',
 '?get_stack_size@Lua@LuaMadeSimple@RC@@QEBAHXZ',
 '?is_number@Lua@LuaMadeSimple@RC@@QEBA_NH@Z',
 '?get_number@Lua@LuaMadeSimple@RC@@QEBANH@Z',
 '?set_number@Lua@LuaMadeSimple@RC@@QEBAXN@Z'
)
$script:AC8ReservedModDirs=@('AC8MouseAim','AC8SourceInit','shared')

function Stop-AC8Problem([string]$Code,[string]$Message,[string]$Hint) {
 $errorObject=New-Object InvalidOperationException($Message)
 $errorObject.Data['AC8Code']=$Code;$errorObject.Data['AC8Hint']=$Hint
 throw $errorObject
}
function Resolve-AC8GameRoot([string]$InputPath) {
 $value=$InputPath.Trim().Trim('"')
 if(!$value){Stop-AC8Problem 'GAME_PATH' '尚未输入游戏路径。' '可粘贴游戏根目录、Win64 目录或 AceCombat8.exe 的完整路径。'}
 try{$path=[IO.Path]::GetFullPath($value)}catch{Stop-AC8Problem 'GAME_PATH' '路径格式无效。' '请从资源管理器复制完整路径，不要输入 Steam 网页地址。'}
 if(Test-Path -LiteralPath $path -PathType Leaf){
  if([IO.Path]::GetFileName($path) -ine 'AceCombat8.exe'){Stop-AC8Problem 'GAME_PATH' '选择的文件不是 AceCombat8.exe。' '请重新选择游戏目录或 AceCombat8.exe。'}
  $path=Split-Path $path -Parent
 }
 for($level=0;$level -le 3;$level++){
  if(Test-Path -LiteralPath (Join-Path $path 'Game/Binaries/Win64/AceCombat8.exe') -PathType Leaf){return $path.TrimEnd('\','/')}
  $parent=Split-Path $path -Parent
  if(!$parent -or $parent -eq $path){break};$path=$parent
 }
 Stop-AC8Problem 'GAME_PATH' '未在所选位置找到 AC8 游戏。' 'Steam → 游戏 → 管理 → 浏览本地文件，复制打开的文件夹路径。输入 Q 可取消。'
}
# Steam build of AceCombat8.exe from its SHA-256; $null for a missing file or a build this package does not support.
# The native module checks its own addresses per build as well (native_camera.h, helmet_selection.h).
function Get-AC8GameBuild([string]$Exe) {
 $builds=@{
  '51510E2A520565DBE81FB0D569E95CD4393077ACAAA859371489B80B8128829F'='25201480'
  '3E47FD42858D1F2B81E59D7F57394A014C0EB6AAF4C02EE3DA351B6A42936BE2'='26002268'
  '388CF1CD0E9EF5C4ED3D447451C3E203DC3BF93AABB93E23948C1D5DF0AE608F'='26581806'
  '88BD981083B34E13BE817815C8F708E284FBDF2CA66E2E881DE3DF20362D51D1'='27079173'
  'B44172256587EC1C297AE4984575483CF834CE06B716F1B36A64C5805E4B1634'='27524536'
 }
 if(!(Test-Path -LiteralPath $Exe -PathType Leaf)){return $null}
 return $builds[[string](Get-AC8FileHash -LiteralPath $Exe).Hash]
}
function Test-AC8UE4SSExports([string]$DllPath) {
 # Pure read-only PE32+ x64 export table check; never loads the DLL into this process.
 if(!(Test-Path -LiteralPath $DllPath -PathType Leaf)){return $false}
 try{
  $bytes=[IO.File]::ReadAllBytes($DllPath)
  if($bytes.Length -lt 0x100 -or $bytes[0] -ne 0x4D -or $bytes[1] -ne 0x5A){return $false}
  $peOff=[BitConverter]::ToUInt32($bytes,0x3C)
  if($peOff + 0x108 -gt $bytes.Length){return $false}
  if($bytes[$peOff] -ne 0x50 -or $bytes[$peOff+1] -ne 0x45 -or $bytes[$peOff+2] -ne 0 -or $bytes[$peOff+3] -ne 0){return $false}
  $machine=[BitConverter]::ToUInt16($bytes,$peOff+4)
  $numSec=[BitConverter]::ToUInt16($bytes,$peOff+6)
  $optSize=[BitConverter]::ToUInt16($bytes,$peOff+20)
  $optOff=$peOff+24
  $magic=[BitConverter]::ToUInt16($bytes,$optOff)
  if($machine -ne 0x8664 -or $magic -ne 0x020B){return $false}
  $exportRva=[BitConverter]::ToUInt32($bytes,$optOff+112)
  $exportSize=[BitConverter]::ToUInt32($bytes,$optOff+116)
  if($exportRva -eq 0 -or $exportSize -eq 0){return $false}
  $secOff=$optOff+$optSize
  $sections=@()
  for($i=0;$i -lt $numSec;$i++){
   $off=$secOff+($i*40)
   if($off+40 -gt $bytes.Length){return $false}
   $vSize=[BitConverter]::ToUInt32($bytes,$off+8)
   $vAddr=[BitConverter]::ToUInt32($bytes,$off+12)
   $rSize=[BitConverter]::ToUInt32($bytes,$off+16)
   $rPtr=[BitConverter]::ToUInt32($bytes,$off+20)
   $sections+=[pscustomobject]@{VAddr=$vAddr;End=($vAddr+[Math]::Max($vSize,$rSize));RPtr=$rPtr}
  }
  $rvaToOff={param([uint32]$rva) foreach($s in $sections){if($rva -ge $s.VAddr -and $rva -lt $s.End){return [int]($rva-$s.VAddr+$s.RPtr)}};return -1}
  $expOff=& $rvaToOff $exportRva
  if($expOff -lt 0 -or $expOff+40 -gt $bytes.Length){return $false}
  $numNames=[BitConverter]::ToUInt32($bytes,$expOff+24)
  $namesOff=& $rvaToOff ([BitConverter]::ToUInt32($bytes,$expOff+32))
  if($namesOff -lt 0){return $false}
  $needed=New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
  foreach($sym in $script:AC8RequiredLuaExports){[void]$needed.Add($sym)}
  $found=New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
  for($i=0;$i -lt $numNames;$i++){
   $p=$namesOff+($i*4);if($p+4 -gt $bytes.Length){break}
   $nOff=& $rvaToOff ([BitConverter]::ToUInt32($bytes,$p))
   if($nOff -lt 0 -or $nOff -ge $bytes.Length){continue}
   $end=$nOff;while($end -lt $bytes.Length -and $bytes[$end] -ne 0){$end++}
   $name=[Text.Encoding]::ASCII.GetString($bytes,$nOff,$end-$nOff)
   if($needed.Contains($name)){[void]$found.Add($name);if($found.Count -eq $needed.Count){return $true}}
  }
  return $false
 }catch{return $false}
}
function Get-AC8ThirdPartyMods([string]$GameRoot) {
 $modsDir=Join-Path $GameRoot 'Game/Binaries/Win64/ue4ss/Mods'
 if(!(Test-Path -LiteralPath $modsDir -PathType Container)){return @()}
 $item=Get-Item -LiteralPath $modsDir -Force
 if(($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){return @()}
 return @(Get-ChildItem -LiteralPath $modsDir -Directory -Force |
  Where-Object {$script:AC8ReservedModDirs -notcontains $_.Name} |
  Sort-Object Name | ForEach-Object {$_.Name})
}
function Get-AC8SharedRuntimeState([string]$GameRoot) {
 $w64=Join-Path $GameRoot 'Game/Binaries/Win64'
 $dwm=Join-Path $w64 'dwmapi.dll'
 $ueDir=Join-Path $w64 'ue4ss'
 $dll=Join-Path $ueDir 'UE4SS.dll'
 $ledger=Join-Path $ueDir 'ac8-shared-runtime.json'
 $thirdParty=@(Get-AC8ThirdPartyMods $GameRoot)
 $provisionedByAC8=Test-Path -LiteralPath $ledger -PathType Leaf
 foreach($p in $w64,$ueDir,$dwm,$dll){
  if(Test-Path -LiteralPath $p){
   if(((Get-Item -LiteralPath $p -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){
    return [pscustomobject]@{Status='LinkRefused';Compatible=$false;Version=$null;ExactMatch=$false;ProvisionedByAC8=$provisionedByAC8;ThirdPartyMods=$thirdParty;Conflicts=@($p);Message="检测到符号链接或目录联接，已拒绝操作：$p"}
   }
  }
 }
 $hasDwm=Test-Path -LiteralPath $dwm
 $hasDll=Test-Path -LiteralPath $dll
 if(!$hasDwm -and !$hasDll){
  return [pscustomobject]@{Status='Absent';Compatible=$false;Version=$null;ExactMatch=$false;ProvisionedByAC8=$provisionedByAC8;ThirdPartyMods=$thirdParty;Conflicts=@();Message='未安装共享 UE4SS，首次保存设置时将自动安装已验证的官方 UE4SS 4.0.0。'}
 }
 if($hasDwm -ne $hasDll){
  $c=if($hasDwm){@('dwmapi.dll')}else{@('ue4ss/UE4SS.dll')}
  return [pscustomobject]@{Status='Partial';Compatible=$false;Version=$null;ExactMatch=$false;ProvisionedByAC8=$provisionedByAC8;ThirdPartyMods=$thirdParty;Conflicts=$c;Message='检测到残缺的 UE4SS（dwmapi.dll 与 ue4ss\UE4SS.dll 仅存在其一），已保留原文件，不覆盖。'}
 }
 if(!(Test-Path -LiteralPath $dwm -PathType Leaf) -or !(Test-Path -LiteralPath $dll -PathType Leaf)){
  return [pscustomobject]@{Status='Incompatible';Compatible=$false;Version=$null;ExactMatch=$false;ProvisionedByAC8=$provisionedByAC8;ThirdPartyMods=$thirdParty;Conflicts=@('dwmapi.dll','ue4ss/UE4SS.dll');Message='dwmapi.dll 或 UE4SS.dll 不是常规文件，已保留原文件。'}
 }
 $dwmHash=(Get-AC8FileHash -LiteralPath $dwm).Hash.ToUpperInvariant()
 $dllHash=(Get-AC8FileHash -LiteralPath $dll).Hash.ToUpperInvariant()
 $dwmKnown=$false;$dllKnown=$false
 foreach($ver in $script:AC8KnownSharedRuntimes.Keys){
  $known=$script:AC8KnownSharedRuntimes[$ver]
  if($dwmHash -eq $known.DwmapiSha256 -and $dllHash -eq $known.Ue4ssSha256){
   return [pscustomobject]@{Status='Compatible';Compatible=$true;Version=$ver;ExactMatch=$true;DwmapiSha256=$dwmHash;Ue4ssSha256=$dllHash;ProvisionedByAC8=$provisionedByAC8;ThirdPartyMods=$thirdParty;Conflicts=@();Message="已检测到兼容的共享 $ver，将直接复用（不覆盖、不降级）。"}
  }
  if($dwmHash -eq $known.DwmapiSha256){$dwmKnown=$true}
  if($dllHash -eq $known.Ue4ssSha256){$dllKnown=$true}
 }
 if($dwmKnown -or $dllKnown){
  return [pscustomobject]@{Status='Incompatible';Compatible=$false;Version=$null;ExactMatch=$false;DwmapiSha256=$dwmHash;Ue4ssSha256=$dllHash;ProvisionedByAC8=$provisionedByAC8;ThirdPartyMods=$thirdParty;Conflicts=@('dwmapi.dll','ue4ss/UE4SS.dll');Message='检测到混装或被篡改的 UE4SS 运行库（dwmapi.dll 与 UE4SS.dll 版本不配对），已拒绝覆盖以保护现有环境。'}
 }
 if(Test-AC8UE4SSExports $dll){
  return [pscustomobject]@{Status='Compatible';Compatible=$true;Version='Compatible-External';ExactMatch=$false;DwmapiSha256=$dwmHash;Ue4ssSha256=$dllHash;ProvisionedByAC8=$provisionedByAC8;ThirdPartyMods=$thirdParty;Conflicts=@();Message='已检测到用户安装的兼容共享 UE4SS（导出接口校验通过），将直接复用（不覆盖、不降级）。'}
 }
 return [pscustomobject]@{Status='Incompatible';Compatible=$false;Version=$null;ExactMatch=$false;DwmapiSha256=$dwmHash;Ue4ssSha256=$dllHash;ProvisionedByAC8=$provisionedByAC8;ThirdPartyMods=$thirdParty;Conflicts=@('dwmapi.dll','ue4ss/UE4SS.dll');Message='检测到未知或不兼容的 UE4SS 运行库，已拒绝覆盖以保护现有环境。'}
}
function Save-AC8SetupSettings([string]$Root,[string]$GameRoot,[string]$Steam,$Features=$null){
 if(!$Features){
  . (Join-Path $Root 'Feature-Settings.ps1')
  $Features=Read-FeatureSettings (Join-Path (Get-AC8DataRoot $Root) 'features.ini')
 }
 $option='"'+(Get-AC8SteamEntry $Root)+'" %command%'
 $data=Get-AC8DataRoot $Root
 $values=[ordered]@{
  'game-path.txt'=$GameRoot
  'steam-path.txt'=$Steam
  'features.ini'=$Features.Lines
  'Steam-Launch-Option.txt'=$option
 }
 $original=@{};$temporary=@{}
 try {
  foreach($name in $values.Keys){
   $path=Join-Path $data $name
   $exists=Test-Path -LiteralPath $path
   $original[$name]=[pscustomobject]@{Exists=$exists;Content=$(if($exists){[Convert]::ToBase64String([IO.File]::ReadAllBytes($path))}else{''})}
   $temporary[$name]=$path+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
   Set-Content -LiteralPath $temporary[$name] -Value $values[$name] -Encoding UTF8
  }
  foreach($name in $values.Keys){Move-Item -LiteralPath $temporary[$name] -Destination (Join-Path $data $name) -Force}
 }catch{
  foreach($name in $original.Keys){
   $path=Join-Path $data $name
   if($original[$name].Exists){[IO.File]::WriteAllBytes($path,[Convert]::FromBase64String([string]$original[$name].Content))}
   elseif(Test-Path -LiteralPath $path){Remove-Item -LiteralPath $path -Force}
  }
  throw
 }finally{foreach($path in $temporary.Values){if(Test-Path -LiteralPath $path){Remove-Item -LiteralPath $path -Force}}}
 return $option
}
function Assert-AC8PackageLocation([string]$PackageRoot,[string]$GameRoot) {
 $package=[IO.Path]::GetFullPath($PackageRoot).TrimEnd('\','/')
 $game=[IO.Path]::GetFullPath($GameRoot).TrimEnd('\','/')
 if($package.Equals($game,[StringComparison]::OrdinalIgnoreCase) -or $package.StartsWith($game+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)){
  Stop-AC8Problem 'PACKAGE_LOCATION' '整合包放在了游戏目录内部。' "请关闭此窗口，将整个整合包文件夹移到游戏目录之外（例如 D:\Mods\AC8-Integrated），再运行 Setup.cmd。当前整合包：$package"
 }
}
function Get-AC8Residuals([string]$GameRoot,[string]$PackageRoot=$PSScriptRoot) {
 $w64=Join-Path $GameRoot 'Game/Binaries/Win64'
 foreach($dir in 'ue4ss','ue4ss/Mods','ue4ss/Mods/shared','ue4ss/Mods/shared/UEHelpers'){
  $path=Join-Path $w64 $dir
  if(Test-Path -LiteralPath $path){
   $item=Get-Item -LiteralPath $path -Force
   if(!$item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)){return $dir}
  }
 }
 foreach($path in 'ue4ss/AC8SourceInit-owner.txt','ue4ss/Mods/AC8MouseAim','ue4ss/Mods/AC8SourceInit'){
  if(Test-Path -LiteralPath (Join-Path $w64 $path)){$path}
 }
 $appIdPath=Join-Path $w64 'steam_appid.txt'
 if(Test-Path -LiteralPath $appIdPath){
  $appIdItem=Get-Item -LiteralPath $appIdPath -Force
  $appIdOk=$false
  if(!$appIdItem.PSIsContainer -and (($appIdItem.Attributes -band [IO.FileAttributes]::ReparsePoint) -eq 0)){
   try{if(([string](Get-Content -LiteralPath $appIdPath -Raw -Encoding ASCII)).Trim() -ceq '2288340'){$appIdOk=$true}}catch{}
  }
  if(!$appIdOk){'steam_appid.txt'}
 }
 # Compatible shared UE4SS (4.0.0, 3.0.1-1152, or PE-export-verified external) is reused, never a conflict.
 $rt=Get-AC8SharedRuntimeState $GameRoot
 if($rt.Status -notin 'Absent','Compatible'){
  foreach($c in $rt.Conflicts){$c}
 }
}
function Repair-AC8ResidualsInteractive([string]$PackageRoot,[string]$GameRoot) {
 $items=@(Get-AC8Residuals $GameRoot $PackageRoot)
 if(!$items.Count){return}
 Write-Host ('检测到游戏目录已有加载器或飞控残留：'+($items -join '、')) -ForegroundColor Yellow
 Write-Host (Join-Path $GameRoot 'Game/Binaries/Win64')
 Write-Host '如果来自本整合包，可先备份校验再清理；若来自其他 Mod 或不清楚来源，请取消。'
 if((Read-Host '确认属于本整合包请输入 RECOVER；直接回车取消') -cne 'RECOVER'){
  Stop-AC8Problem 'LOADER_CONFLICT' '已保留现有文件，未继续启动。' '确认文件归属后运行 Recover-Cleanup.cmd；不要直接删除未知 DLL。'
 }
 & (Join-Path $PackageRoot 'Recover-Cleanup.ps1') -GameRoot $GameRoot -RecoverHistorical
 if(@(Get-AC8Residuals $GameRoot $PackageRoot).Count){Stop-AC8Problem 'LOADER_CONFLICT' '仍有残留或冲突文件。' '请保留清理报告，并检查 Recover-Cleanup.cmd 的提示。'}
}
function Assert-AC8WriteAccess([string]$Directory) {
 $probe=Join-Path $Directory ('.ac8-write-test-'+[guid]::NewGuid().ToString('N')+'.tmp')
 try{
  $stream=[IO.File]::Open($probe,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
  $stream.Dispose()
 }catch{Stop-AC8Problem 'WRITE_ACCESS' "无法写入目录：$Directory" '请检查此目录的写入权限及 Windows 安全中心/安全软件的保护历史。不要关闭安全软件；修正具体权限或误拦截后重试。'}
 finally{if(Test-Path -LiteralPath $probe){Remove-Item -LiteralPath $probe -Force}}
}
function Show-AC8Problem($Failure,[string]$PackageRoot,[string]$Stage='操作') {
 if($Failure.Exception.Data['AC8Shown']){return}
 $Failure.Exception.Data['AC8Shown']=$true
 $hint=[string]$Failure.Exception.Data['AC8Hint']
 $message=$Failure.Exception.Message
 if(!$hint){
  if($Failure.CategoryInfo.Category -eq 'PermissionDenied' -or $Failure.Exception -is [UnauthorizedAccessException]){
   $hint='请检查报错文件的只读属性、目录权限及安全软件保护历史。通用写入检查通过，也不能保证 DLL 不被单独拦截。'
  }elseif($message -match 'marker|Unknown dwmapi|Other UE4SS|Filesystem link|Staged file changed'){
   $hint='清理器无法安全确认归属，已保留相关文件。请核对其他 Mod、目录链接或文件变化；详见 docs\CLEANUP.md。'
  }elseif($message -match 'Game is already running|Close AC8|Close the game'){
   $hint='请正常退出游戏，再重新运行。'
  }else{$hint='请保留下面的诊断文件，并按错误信息检查路径和文件。'}
 }
 Write-Host "[$Stage 未完成] $message" -ForegroundColor Red
 Write-Host $hint -ForegroundColor Yellow
 try{
  $folder=Join-Path (Get-AC8DataRoot $PackageRoot) 'diagnostics';New-Item -ItemType Directory -Path $folder -Force | Out-Null
  $log=Join-Path $folder ((Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N')+'.txt')
  @("Stage: $Stage",$Failure.ToString(),$Failure.ScriptStackTrace) | Set-Content -LiteralPath $log -Encoding UTF8
  Write-Host "诊断文件：$log"
 }catch{Write-Host '诊断文件无法保存，请保留当前窗口截图。'}
}
function Get-AC8ConsoleBanner([string]$PackageRoot,$Validation) {
 $info=$null
 try{$info=Get-Content -LiteralPath (Join-Path $PackageRoot 'package-info.json') -Raw -Encoding UTF8|ConvertFrom-Json}catch{$info=$null}
 $version=if($info -and $info.native_controller_version){[string]$info.native_controller_version}elseif($info -and $info.version){[string]$info.version}else{'(unknown version)'}
 $community=$info -and $info.release_channel -eq 'community-portable'
 $candidate=(!$community) -and ($null -ne $Validation) -and ($Validation.candidateOnly -eq $true)
 if($community){$version+=' - Community Maintained Edition'}
 $title='AC8 Integrated Mod '+$version+$(if($candidate){' [local candidate]'}else{''})+' - F4 PEACE/WAR flight control. Offline single-player only. Keep this console open.'
 $keys='Mouse Aim: select Expert controls. F4 PEACE/WAR; F8 instructor; F9 recenter; F3 camera; F7 HUD, Alt+F7 gun cross; F10 reload settings; free-look/zoom keys from Keybindings.ini.'
 $ready=if($candidate){'Local candidate build, not a published release. Event recording is automatic.'}else{'Event recording is automatic; logs are archived when the game exits.'}
 return [pscustomobject]@{Title=$title;Keys=$keys;Ready=$ready}
}
function Get-AC8MissingDeployedDlls([string]$PayloadWin64,[string]$Win64) {
 $missing=@()
 $exactRuntimeMatch=$true
 foreach($rel in 'dwmapi.dll','ue4ss\UE4SS.dll'){
  $src=Join-Path $PayloadWin64 $rel;$dst=Join-Path $Win64 $rel
  if(!(Test-Path -LiteralPath $dst -PathType Leaf) -or !(Test-Path -LiteralPath $src -PathType Leaf)){$exactRuntimeMatch=$false;break}
  try{if((Get-AC8FileHash -LiteralPath $dst).Hash -ne (Get-AC8FileHash -LiteralPath $src).Hash){$exactRuntimeMatch=$false;break}}catch{$exactRuntimeMatch=$false;break}
 }
 if(!$exactRuntimeMatch){
  $gameRoot=Split-Path (Split-Path (Split-Path $Win64 -Parent) -Parent) -Parent
  $rt=Get-AC8SharedRuntimeState $gameRoot
  if(!$rt.Compatible){
   if(!(Test-Path -LiteralPath (Join-Path $Win64 'dwmapi.dll') -PathType Leaf)){$missing+='dwmapi.dll'}
   if(!(Test-Path -LiteralPath (Join-Path $Win64 'ue4ss\UE4SS.dll') -PathType Leaf)){$missing+='ue4ss\UE4SS.dll'}
   if(!$missing.Count){$missing+='ue4ss\UE4SS.dll'}
  }
 }
 $aimRel='ue4ss\Mods\AC8MouseAim\Scripts\ac8_mouse_aim_010.dll'
 $source=Join-Path $PayloadWin64 $aimRel;$target=Join-Path $Win64 $aimRel
 if(!(Test-Path -LiteralPath $target -PathType Leaf)){$missing+=$aimRel}
 else{
  try{if((Get-AC8FileHash -LiteralPath $target).Hash -ne (Get-AC8FileHash -LiteralPath $source).Hash){$missing+=$aimRel}}catch{$missing+=$aimRel}
 }
 return $missing
}
function Get-AC8ReadinessDiagnosis([string]$LogPath,$Features,[string[]]$MissingDlls=@()) {
 if($MissingDlls.Count){return 'DLL 缺失或被改动：'+($MissingDlls -join '、')+'。很可能被安全软件隔离；请在 Windows 安全中心的保护历史中查看并恢复。'}
 if(!(Test-Path -LiteralPath $LogPath -PathType Leaf)){return 'UE4SS 没有启动（没有生成 UE4SS.log）：游戏可能没有加载 dwmapi.dll。请确认是从 Steam 启动、没有同时使用其他注入工具，并查看安全软件的拦截记录。'}
 $text=''
 try{$stream=[IO.File]::Open($LogPath,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]'ReadWrite,Delete');$reader=New-Object IO.StreamReader($stream);try{$text=$reader.ReadToEnd()}finally{$reader.Dispose()}}catch{return '无法读取 UE4SS.log：'+$_.Exception.Message}
 $failed=[regex]::Match($text,'\[AC8SourceInit\] SOURCE_FAILED reason=([^\r\n]*)')
 if($failed.Success){return '导弹模块初始化失败（'+$failed.Groups[1].Value.Trim()+'）。鼠标飞控不受影响；可以先改用“仅鼠标飞控”，反馈时请附上本次会话的 UE4SS.log。'}
 if($text -notmatch '\[AC8MouseAim\].*Loaded\.'){
  return 'UE4SS 已启动，但鼠标飞控模块还没有加载。若一直如此，请保留 UE4SS.log 并反馈。'
 }
 if($Features.MissileEnhancement){
  if($Features.Options -contains 'visuals' -and $text -match '\[AC8MSLVisual\] (LOAD|START|PREPARE)_FAILED'){
   return 'MSL 外观模块准备失败，请保留 UE4SS.log。可以先取消勾选外观，再重新启动游戏。'
  }
  if($text -notmatch '\[AC8SourceInit\]'){return '鼠标飞控已加载，导弹模块没有加载。请保留 UE4SS.log 并反馈；可以先改用“仅鼠标飞控”。'}
  return '鼠标飞控已加载，导弹模块仍在等待游戏数据（通常进入主菜单后完成）。可以继续游戏，结果会写入日志。'
 }
 return '仍在加载，可以继续游戏。'
}
function Invoke-AC8OptionalAnalysis([string]$PackageRoot,[string]$Session) {
 if(!@(Get-ChildItem -LiteralPath (Join-Path $Session 'runtime-copy/Mods/AC8MouseAim/Logs') -Filter 'Shadow-*.csv' -File -ErrorAction SilentlyContinue).Count){
  Write-Host '未保存飞行记录（flight_recording=0），已跳过可选分析。文字日志已保留。';return
 }
 $python=Get-Command python.exe -ErrorAction SilentlyContinue
 if(!$python -or $python.Source -match '[\\/]WindowsApps[\\/]'){
  Write-Host '已跳过可选分析：未找到可用 Python。普通游玩不需要安装 Python 或 NumPy。';return
 }
 $ErrorActionPreference='Continue'
 try{
  $probe=@(& $python.Source -c 'import numpy' 2>&1)
  if($LASTEXITCODE -ne 0){Write-Host '已跳过可选分析：当前 Python 缺少可用的 NumPy。原始数据已保留，不影响游戏和清理。';return}
  $log=Join-Path $Session 'analysis-output.txt'
  & $python.Source -X utf8 (Join-Path $PackageRoot 'tools/analyze_experiment.py') --session $Session *> $log
  if($LASTEXITCODE -ne 0){Write-Host "可选分析未完成，详细信息：$log"}else{Write-Host "分析报告已保存：$Session"}
 }catch{Write-Host '可选分析暂不可用，原始数据已保留。'}
}
