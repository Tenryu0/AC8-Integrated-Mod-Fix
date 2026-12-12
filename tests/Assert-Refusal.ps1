function Assert-Refusal($Operation,[string]$MessagePattern,[string]$Code,[switch]$GuiActionValidation) {
 try {& $Operation | Out-Null} catch {
  if($GuiActionValidation){
   # ValidateSet also guards MissileMode. Require the exact command and parameter.
   if($_.FullyQualifiedErrorId -ne 'ParameterArgumentValidationError,Invoke-AC8GuiAction' -or
      $_.Exception -isnot [System.Management.Automation.ParameterBindingException] -or
      $_.Exception.ParameterName -ne 'Action'){throw}
  }
  elseif($Code){if($_.Exception.Data['AC8Code'] -ne $Code){throw}}
  elseif($_.Exception.Message -notmatch $MessagePattern){throw}
  return
 }
 if($GuiActionValidation){throw 'Expected Invoke-AC8GuiAction to reject the Action parameter.'}
 throw "Expected refusal matching $MessagePattern $Code"
}
