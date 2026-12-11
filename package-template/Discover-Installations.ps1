# Read only Steam registration and its library/app manifests. No disk-wide scan.
function Read-AC8ValveData([string]$Path){
 if((Get-Item -LiteralPath $Path).Length -gt 2097152){throw 'Steam manifest too large.'}
 $raw=Get-Content -LiteralPath $Path -Raw -Encoding UTF8
 $matches=[regex]::Matches($raw,'"(?:\\.|[^"\\])*"|//[^\r\n]*|[{}]|[^\s{}"]+')
 $tokens=@($matches | Where-Object {$_.Value -notmatch '^//'} | ForEach-Object {$_.Value})
 $cursor=[pscustomobject]@{Index=0}
 function Read-Value([string]$Token){
  if($Token.StartsWith('"')){return [regex]::Replace($Token.Substring(1,$Token.Length-2),'\\([\\"])','$1')}
  return $Token
 }
 function Read-Object([bool]$Nested,[int]$Depth=0){
  if($Depth -gt 24){throw 'Steam manifest nesting too deep.'}
  $result=@{}
  while($cursor.Index -lt $tokens.Count){
   $token=$tokens[$cursor.Index];$cursor.Index++
   if($token -eq '}'){if(!$Nested){throw 'Unexpected closing brace.'};return $result}
   if($token -eq '{' -or $cursor.Index -ge $tokens.Count){throw 'Invalid Steam manifest.'}
   $key=Read-Value $token;$value=$tokens[$cursor.Index];$cursor.Index++
   if($result.ContainsKey($key)){throw 'Duplicate Steam manifest key.'}
   if($value -eq '{'){$result[$key]=Read-Object $true ($Depth+1)}
   elseif($value -eq '}'){throw 'Missing Steam manifest value.'}
   else{$result[$key]=Read-Value $value}
  }
  if($Nested){throw 'Unclosed Steam manifest object.'}
  return $result
 }
 return Read-Object $false
}
function Assert-AC8DiscoveryDrive([string]$Path){
 if($Path -match '^([A-Za-z]):'){
  $null=Get-PSDrive -Name $Matches[1] -PSProvider FileSystem -ErrorAction Stop
 }
}
function Get-AC8SteamCandidates([string]$Preferred,$Warnings){
 $paths=@($Preferred)
 foreach($key in @('HKCU:\Software\Valve\Steam','HKLM:\SOFTWARE\WOW6432Node\Valve\Steam','HKLM:\SOFTWARE\Valve\Steam')){
  try{$entry=Get-ItemProperty -LiteralPath $key -ErrorAction Stop}catch{continue}
  if($entry.SteamExe){$paths+=$entry.SteamExe}
  foreach($base in @($entry.SteamPath,$entry.InstallPath)){
   if(!$base){continue}
   try{
    Assert-AC8DiscoveryDrive $base
    $paths+=Join-Path $base 'steam.exe' -ErrorAction Stop
   }catch{if($null -ne $Warnings){$Warnings.Add("Steam registry path skipped [$base] $($_.Exception.Message)")}}
  }
 }
 try{$paths+=@(Get-Process steam -ErrorAction Stop | ForEach-Object {$_.Path})}catch{}
 foreach($base in @(${env:ProgramFiles(x86)},$env:ProgramFiles)){
  if(!$base){continue}
  try{
   Assert-AC8DiscoveryDrive $base
   $paths+=Join-Path $base 'Steam/steam.exe' -ErrorAction Stop
  }catch{if($null -ne $Warnings){$Warnings.Add("Steam default path skipped [$base] $($_.Exception.Message)")}}
 }
 $found=@()
 foreach($path in $paths){
  if(!$path){continue}
  try{
   Assert-AC8DiscoveryDrive $path
   if([IO.Path]::GetFileName($path) -ine 'steam.exe' -or !(Test-Path -LiteralPath $path -PathType Leaf -ErrorAction Stop)){
    if($null -ne $Warnings){$Warnings.Add("Steam executable unavailable [$path]")}
    continue
   }
   $full=[IO.Path]::GetFullPath($path)
   if($found -notcontains $full){$found+=$full}
  }catch{if($null -ne $Warnings){$Warnings.Add("Steam executable skipped [$path] $($_.Exception.Message)")}}
 }
 return $found
}
function Find-AC8Installations {
 param([string]$GamePath,[string]$SteamPath)
 $gameInput=$GamePath.Trim().Trim('"');$steamInput=$SteamPath.Trim().Trim('"')
 $warnings=[Collections.Generic.List[string]]::new()
 $steams=@(Get-AC8SteamCandidates $steamInput $warnings)
 $selectedSteam=if($steams -contains $steamInput){$steamInput}else{''}
 if(!$selectedSteam -and $steams.Count -eq 1){$selectedSteam=$steams[0]}
 $scan=@($steams)
 if($selectedSteam -and $steams -contains $selectedSteam){$scan=@($selectedSteam)}
 $games=@()
 foreach($steam in $scan){
  try{
   Assert-AC8DiscoveryDrive $steam
   $steamRoot=Split-Path $steam -Parent -ErrorAction Stop
  }catch{$warnings.Add("Steam installation skipped [$steam] $($_.Exception.Message)");continue}
  $libraries=@($steamRoot)
  foreach($relative in @('steamapps/libraryfolders.vdf','config/libraryfolders.vdf')){
   try{
    $manifest=Join-Path $steamRoot $relative -ErrorAction Stop
    if(!(Test-Path -LiteralPath $manifest -PathType Leaf -ErrorAction Stop)){continue}
    $data=Read-AC8ValveData $manifest
    foreach($key in @($data.libraryfolders.Keys)){
     if($key -notmatch '^\d+$'){continue}
     $item=$data.libraryfolders[$key]
     $library=if($item -is [System.Collections.IDictionary]){$item.path}else{$item}
     if($library -isnot [string] -or ![IO.Path]::IsPathRooted($library)){
      $warnings.Add("Invalid Steam library [$library] in [$manifest]")
     }elseif($libraries -notcontains $library){$libraries+=$library}
    }
    }catch{$warnings.Add("Steam library list skipped [$steamRoot/$relative] $($_.Exception.Message)")}
  }
  foreach($library in $libraries){
   try{
    Assert-AC8DiscoveryDrive $library
    if(!(Test-Path -LiteralPath $library -PathType Container -ErrorAction Stop)){
     $warnings.Add("Steam library unavailable [$library]");continue
    }
    $manifest=Join-Path $library 'steamapps/appmanifest_2288340.acf' -ErrorAction Stop
    if(!(Test-Path -LiteralPath $manifest -PathType Leaf -ErrorAction Stop)){continue}
    $data=Read-AC8ValveData $manifest
    $app=$data.AppState
    if($app.appid -ne '2288340' -or !$app.installdir -or [IO.Path]::IsPathRooted($app.installdir)){continue}
    $common=[IO.Path]::GetFullPath((Join-Path $library 'steamapps/common' -ErrorAction Stop)).TrimEnd('\','/')
    $candidate=[IO.Path]::GetFullPath((Join-Path $common $app.installdir -ErrorAction Stop))
    if(!$candidate.StartsWith($common+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)){continue}
    $exe=Join-Path $candidate 'Game/Binaries/Win64/AceCombat8.exe' -ErrorAction Stop
    if(!(Test-Path -LiteralPath $exe -PathType Leaf -ErrorAction Stop)){
     $warnings.Add("Game executable unavailable [$exe]")
    }elseif($games -notcontains $candidate){$games+=$candidate}
   }catch{$warnings.Add("Steam library skipped [$library] $($_.Exception.Message)")}
  }
 }
 $selectedGame=$gameInput
 if($selectedGame){
  try{
   Assert-AC8DiscoveryDrive $selectedGame
   if(!(Test-Path -LiteralPath $selectedGame -ErrorAction Stop)){throw 'Path unavailable.'}
  }catch{$warnings.Add("Saved or entered game path skipped [$selectedGame] $($_.Exception.Message)");$selectedGame=''}
 }
 if(!$selectedGame -and $games.Count -eq 1){$selectedGame=$games[0]}
 return [pscustomobject]@{GamePath=$selectedGame;SteamPath=$selectedSteam;GameCandidates=@($games);SteamCandidates=@($steams);Warnings=@($warnings | Select-Object -Unique)}
}
