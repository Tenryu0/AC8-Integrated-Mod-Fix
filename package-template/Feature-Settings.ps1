# The field counts are checked against the upstream Lua specification in tests.
function Get-AC8FeatureGroups {
 return [ordered]@{
  guidance=@{Label='比例制导';Fields=32}
  speed=@{Label='速度与加速';Fields=44}
  handling=@{Label='追踪与转向';Fields=28}
  lifetime=@{Label='持续时间';Fields=14}
  lock=@{Label='锁定范围与类型';Fields=30}
  assist=@{Label='选目标辅助';Fields=24}
  cloud=@{Label='云层影响';Fields=26}
  damage=@{Label='直接伤害';Fields=7}
  salvo=@{Label='待发与齐射';Fields=12}
  proximity=@{Label='近炸设置';Fields=94}
  blast=@{Label='范围效果';Fields=64}
  visuals=@{Label='MSL 外观';Fields=0}
 }
}
function New-AC8FeatureSelection {
 param([ValidateSet('none','guidance','full','custom')][string]$Mode='none',
       [string[]]$Options=@(),[bool]$ExtraModsEnabled=$false)
 $groups=Get-AC8FeatureGroups
 $mode=$Mode.ToLowerInvariant()
 if($mode -ne 'custom' -and $Options.Count){throw '仅自定义模式可以指定分项。'}
 $keys=@()
 switch($mode){
  'guidance' {$keys=@('guidance')}
  'full' {$keys=@($groups.Keys)}
  'custom' {
   # Only emit canonical keys, never copy user input to the staged Lua script.
   $keys=@($groups.Keys | Where-Object {$Options -ccontains $_})
   if(!$keys.Count -or $keys.Count -ne $Options.Count){throw '自定义分项缺失、重复或无效。'}
   if($keys.Count -eq $groups.Count){$mode='full'}
   elseif($keys.Count -eq 1 -and $keys[0] -eq 'guidance'){$mode='guidance'}
  }
 }
 $count=0
 foreach($key in $keys){$count+=$groups[$key].Fields}
 $lines=@("missile_mode=$mode")
 if($mode -eq 'custom'){$lines+=('missile_options='+($keys -join ','))}
 $lines+=('extra_mods='+[int]$ExtraModsEnabled)
 return [pscustomobject]@{
  MissileMode=$mode;MissileEnhancement=($mode -ne 'none');ExpectedFields=$count
  Options=$keys;ExtraModsEnabled=$ExtraModsEnabled;Lines=$lines
 }
}
function Read-FeatureSettings([string]$Path) {
 $mode='none';$options=@();$extra=$false;$seen=@{}
 if(Test-Path -LiteralPath $Path){
  foreach($line in Get-Content -LiteralPath $Path -Encoding UTF8 -ErrorAction Stop){
   $clean=$line.Trim();if(!$clean -or $clean.StartsWith(';')){continue}
   if($clean -notmatch '^([a-z_]+)\s*=\s*(\S+)$'){throw "无效的功能设置：$clean"}
   $key=$Matches[1].ToLowerInvariant();$value=$Matches[2].ToLowerInvariant()
   if($key -eq 'missile_enhancement' -and $value -in '0','1'){
    $key='missile_mode';$value=if($value -eq '1'){'full'}else{'none'}
   }
   if($seen[$key]){throw "功能设置重复：$key"}
   $seen[$key]=$true
   switch($key){
    'missile_mode' {$mode=$value}
    'missile_options' {$options=$value.Split(',')}
    'extra_mods' {if($value -notin '0','1'){throw 'extra_mods 只能是 0 或 1。'};$extra=$value -eq '1'}
    default {throw "未知的功能设置：$key"}
   }
  }
 }
 return New-AC8FeatureSelection $mode $options $extra
}
function Get-AC8ExtraModNameProblem([string]$Name) {
 # Folder names usable as UE4SS mod names (mods.txt), not taken by this package's own components.
 if($Name.EndsWith('.') -or $Name -notmatch '^[A-Za-z0-9][A-Za-z0-9_.\-]{0,63}$'){return '名称只能使用英文字母、数字和 _ . -'}
 if(@('AC8MouseAim','AC8SourceInit','shared') -contains $Name){return '与本整合包自带的组件同名'}
 return $null
}
function Get-AC8ExtraMods([string]$DataRoot) {
 # Other UE4SS mods placed in ue4ss-mods of the player data folder (2.4.3; the package folder when portable,
 # <install>\data for the installed app). A folder with the standard UE4SS layout (Scripts\main.lua
 # and/or dlls\main.dll) is deployed with this package's UE4SS and enabled; a folder starting with _ is disabled. Names
 # reserved by this package, unusual names and filesystem links are skipped with a reason.
 $folder=Join-Path $DataRoot 'ue4ss-mods'
 if(!(Test-Path -LiteralPath $folder -PathType Container)){return @()}
 $link=[IO.FileAttributes]::ReparsePoint
 if((Get-Item -LiteralPath $folder -Force).Attributes -band $link){throw '附加 Mod 根目录不能是文件系统链接。'}
 return @(foreach($dir in @(Get-ChildItem -LiteralPath $folder -Directory -Force | Sort-Object Name)){
  $name=$dir.Name;$problem=$null;$kind=@()
  if($name.StartsWith('_')){$problem='已停用（名称以 _ 开头）'}
  elseif(($nameProblem=Get-AC8ExtraModNameProblem $name)){$problem=$nameProblem}
  elseif(($dir.Attributes -band $link) -or @(Get-ChildItem -LiteralPath $dir.FullName -Recurse -Force | Where-Object {$_.Attributes -band $link}).Count){$problem='包含文件系统链接'}
  else{
   if(Test-Path -LiteralPath (Join-Path $dir.FullName 'Scripts/main.lua') -PathType Leaf){$kind+='Lua'}
   if(Test-Path -LiteralPath (Join-Path $dir.FullName 'dlls/main.dll') -PathType Leaf){$kind+='C++'}
   if(!$kind.Count){$problem='不是 UE4SS Mod（缺少 Scripts\main.lua 或 dlls\main.dll）'}
  }
  [pscustomobject]@{Name=$name;Path=$dir.FullName;Kind=($kind -join '+');Problem=$problem}
 })
}
function Install-SelectedUE4SS([string]$PayloadRoot,[string]$Destination,$Features,$ExtraMods=@()) {
 $source=[IO.Path]::GetFullPath($PayloadRoot);$target=[IO.Path]::GetFullPath($Destination)
 if($source.Equals($target,[StringComparison]::OrdinalIgnoreCase)){throw 'Payload and staging directory must differ.'}
 $options=@()
 if($Features.MissileMode -eq 'custom'){$options=$Features.Options}
 $Features=New-AC8FeatureSelection $Features.MissileMode $options
 if(@(Get-ChildItem -LiteralPath $target -Force | Where-Object Name -ne 'AC8SourceInit-owner.txt').Count){throw 'Staging directory is not empty; finish owned cleanup first.'}
 foreach($file in Get-ChildItem -LiteralPath $source -Force){
  if($file.Name -eq 'Mods'){continue}
  Copy-Item -LiteralPath $file.FullName -Destination $target -Recurse
 }
 $mods=Join-Path $target 'Mods';New-Item -ItemType Directory -Path $mods -Force | Out-Null
 Copy-Item -LiteralPath (Join-Path $source 'Mods/AC8MouseAim') -Destination $mods -Recurse
 # UE4SS shared Lua library (UEHelpers) of the same UE4SS build, used by many other Lua mods.
 $shared=Join-Path $source 'Mods/shared';if(Test-Path -LiteralPath $shared){Copy-Item -LiteralPath $shared -Destination $mods -Recurse}
 if($Features.MissileEnhancement){
  Copy-Item -LiteralPath (Join-Path $source 'Mods/AC8SourceInit') -Destination $mods -Recurse
  $selection=$Features.MissileMode
  if($selection -eq 'custom'){$selection+=':'+($Features.Options -join ',')}
  Set-Content -LiteralPath (Join-Path $mods 'AC8SourceInit/Scripts/installation_mode.lua') -Value ("return '"+$selection+"'") -Encoding ASCII
 }
 $lines=@('AC8MouseAim : 1')
 if($Features.MissileEnhancement){$lines=@('AC8SourceInit : 1')+$lines}
 # Extra mods load after this package's own mods (mods.txt order).
 foreach($extra in @($ExtraMods | Where-Object {$_ -and !$_.Problem})){
  Copy-Item -LiteralPath $extra.Path -Destination (Join-Path $mods $extra.Name) -Recurse
  $lines+=($extra.Name+' : 1')
 }
 Set-Content -LiteralPath (Join-Path $mods 'mods.txt') -Value $lines -Encoding ASCII
}
function Get-FeatureReadinessPattern($Features) {
 if($Features.MissileEnhancement){return '\[AC8SourceInit\].*SOURCE_APPLIED mode='+$Features.MissileMode+'\b.*verified='+$Features.ExpectedFields+'\b'}
 return '\[AC8MouseAim\].*Loaded\.'
}

function Get-AC8FeatureReadiness([string]$LogPath,$Features) {
 # Inspect a single log snapshot. In particular, verified=0 cannot establish visual readiness.
 $lines=Get-Content -LiteralPath $LogPath -Raw -Encoding UTF8 -ErrorAction Stop
 if($Features.MissileEnhancement -and $lines -match '\[AC8SourceInit\] SOURCE_FAILED'){return 'failed'}
 if($Features.Options -contains 'visuals'){
  if($lines -match '\[AC8MSLVisual\] (LOAD|START|PREPARE)_FAILED'){return 'failed'}
  if($lines -notmatch '\[AC8MSLVisual\].*\bREADY models='){return 'waiting'}
 }
 if($lines -match '\[AC8MouseAim\].*Loaded\.' -and $lines -match (Get-FeatureReadinessPattern $Features)){return 'ready'}
 return 'waiting'
}
