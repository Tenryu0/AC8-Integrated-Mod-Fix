param([string]$Action,[string]$Root,[string]$GamePath,[string]$SteamPath,[ValidateSet('none','guidance','full','custom')][string]$MissileMode='none',
 [bool]$ConfirmRecovery=$false,[string[]]$MissileOptions=@(),[bool]$ExtraModsEnabled=$false)
$ErrorActionPreference='Stop'
try{
 . (Join-Path $PSScriptRoot 'Gui-Core.ps1')
 Invoke-AC8GuiAction -Action $Action -Root $Root -GamePath $GamePath -SteamPath $SteamPath -MissileMode $MissileMode -ConfirmRecovery $ConfirmRecovery -MissileOptions $MissileOptions -ExtraModsEnabled $ExtraModsEnabled}
catch{
 $failure=$_
 if(Get-Command Show-AC8Problem -ErrorAction SilentlyContinue){Show-AC8Problem $failure $Root $Action}
 $hint=[string]$failure.Exception.Data['AC8Hint']
 if(!$hint){$hint='请查看诊断记录，核对文件归属、目录权限或其他 Mod。'}
 [pscustomobject]@{Success=$false;Title='操作未完成';Message=($failure.Exception.Message+"`n"+$hint);GameRoot=$null;Option=$null}
}
