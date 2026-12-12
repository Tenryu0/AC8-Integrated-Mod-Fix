$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Assert-Refusal.ps1')
. (Join-Path (Split-Path $PSScriptRoot -Parent) 'package-template/Gui-Core.ps1')

function Assert-NotAccepted($Probe,[string]$ExpectedId){
 try {Assert-Refusal $Probe -GuiActionValidation}
 catch {
  if($_.FullyQualifiedErrorId -ne $ExpectedId){throw}
  return
 }
 throw "Unexpectedly accepted a non-Action refusal: $ExpectedId"
}

$thread=[Threading.Thread]::CurrentThread
$originalCulture=$thread.CurrentUICulture
try {
 foreach($locale in 'zh-CN','en-US'){
  $thread.CurrentUICulture=[Globalization.CultureInfo]::GetCultureInfo($locale)
  foreach($action in 'UpdateCheck','UpdateAuto','Repair'){
   $expected=$action
   Assert-Refusal {
    if($action -cne $expected){throw 'Action variable was shadowed'}
    Invoke-AC8GuiAction -Action $action
   } -GuiActionValidation
  }
  Assert-NotAccepted {Invoke-AC8GuiAction -Action Check -MissileMode invalid} 'ParameterArgumentValidationError,Invoke-AC8GuiAction'
  function Invoke-OtherAction {param([ValidateSet('Check')]$Action)}
  Assert-NotAccepted {Invoke-OtherAction -Action Repair} 'ParameterArgumentValidationError,Invoke-OtherAction'
  Assert-NotAccepted {throw 'portable'} 'portable'
  Assert-NotAccepted {return $true} 'Expected Invoke-AC8GuiAction to reject the Action parameter.'
  Write-Host "PASS $locale GUI Action validation and negative controls"
 }
} finally {
 $thread.CurrentUICulture=$originalCulture
}
