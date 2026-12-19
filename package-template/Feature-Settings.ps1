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
       [string[]]$Options=@())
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
 return [pscustomobject]@{
  MissileMode=$mode;MissileEnhancement=($mode -ne 'none');ExpectedFields=$count
  Options=$keys;Lines=$lines
 }
}
function Read-FeatureSettings([string]$Path) {
 $mode='none';$options=@();$seen=@{}
 if(Test-Path -LiteralPath $Path){
  foreach($line in Get-Content -LiteralPath $Path -Encoding UTF8 -ErrorAction Stop){
   $clean=$line.Trim();if(!$clean -or $clean.StartsWith(';')){continue}
   if($clean -notmatch '^([a-z_]+)\s*=\s*(\S+)$'){throw "无效的功能设置：$clean"}
   $key=$Matches[1].ToLowerInvariant();$value=$Matches[2].ToLowerInvariant()
   if($key -eq 'missile_enhancement' -and $value -in '0','1'){
    $key='missile_mode';$value=if($value -eq '1'){'full'}else{'none'}
   }
   if($key -eq 'extra_mods'){continue}
   if($seen[$key]){throw "功能设置重复：$key"}
   $seen[$key]=$true
   switch($key){
    'missile_mode' {$mode=$value}
    'missile_options' {$options=$value.Split(',')}
    default {throw "未知的功能设置：$key"}
   }
  }
 }
 return New-AC8FeatureSelection $mode $options
}
function Install-SelectedUE4SS([string]$PayloadRoot,[string]$Destination,$Features) {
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
