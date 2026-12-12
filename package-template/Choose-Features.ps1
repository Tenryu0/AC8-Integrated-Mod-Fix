param([switch]$SelectOnly)
$ErrorActionPreference='Stop'
. ([IO.Path]::Combine($PSScriptRoot,'PowerShell-Compat.ps1'))
Assert-AC8PortableLayout $PSScriptRoot
. (Join-Path $PSScriptRoot 'Feature-Settings.ps1')
$data=Get-AC8DataRoot $PSScriptRoot
function Assert-Idle {
 if((Get-Process AceCombat8 -ErrorAction SilentlyContinue) -or (Test-Path -LiteralPath (Join-Path $data 'active-session.json'))){
  throw '请先退出游戏，等待会话清理完成。'
 }
}
Assert-Idle
$file=Join-Path $data 'features.ini';$previous=Read-FeatureSettings $file
$extra=$previous.ExtraModsEnabled
$groups=Get-AC8FeatureGroups
$names=@($groups.Keys)
Write-Host '1. 仅比例制导 / Guidance only     2. 完整强化 / Full'
Write-Host '3. 仅鼠标飞控 / Mouse only       4. 自定义 / Custom'
Write-Host '5. 切换附加 Mod 加载（只使用你信任的文件）'
while($true){
 $choice=(Read-Host "选择模式，回车保留 $($previous.MissileMode)，附加 Mod=$extra，Q 取消").Trim()
 if(!$choice){$selection=New-AC8FeatureSelection $(if($previous.Options.Count){'custom'}else{'none'}) $previous.Options $extra;break}
 if($choice -ieq 'Q'){throw '已取消功能选择，设置未更改。'}
 if($choice -eq '5'){$extra=!$extra;continue}
 if($choice -in '1','2','3'){
  $selection=New-AC8FeatureSelection (@('guidance','full','none')[[int]$choice-1]) -ExtraModsEnabled $extra
  break
 }
 if($choice -eq '4'){
  for($i=0;$i -lt $names.Count;$i++){Write-Host "$($i+1). $($groups[$names[$i]].Label) ($($names[$i]))"}
  $indices=(Read-Host '输入分项编号，以逗号分开，回车返回').Trim()
  if(!$indices){continue}
  $options=@(foreach($index in $indices -split '[,，]'){
   if($index.Trim() -notmatch '^[1-9][0-9]?$' -or [int]$index -gt $names.Count){throw '无效编号，设置未更改。'}
   $names[[int]$index-1]
  })
  $selection=New-AC8FeatureSelection custom $options $extra
  break
 }
 Write-Host '请输入 1 至 5，设置尚未更改。' -ForegroundColor Yellow
}
Assert-Idle
if($SelectOnly){return $selection}
$tmp=$file+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
try{
 Set-Content -LiteralPath $tmp -Value $selection.Lines -Encoding UTF8
 Move-Item -LiteralPath $tmp -Destination $file -Force
}finally{if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp -Force}}
Write-Host "已保存，下次启动生效。$($selection.Lines -join '  ')"
