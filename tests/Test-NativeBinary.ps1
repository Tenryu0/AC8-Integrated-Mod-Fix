param(
    [Parameter(Mandatory=$true)][string]$Dll,
    [Parameter(Mandatory=$true)][string]$Runtime,
    [Parameter(Mandatory=$true)][string]$ReportDirectory
)
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
$Dll=(Resolve-Path -LiteralPath $Dll).Path
$Runtime=(Resolve-Path -LiteralPath $Runtime).Path
$null=New-Item -ItemType Directory -Path $ReportDirectory -Force

$bytes=[IO.File]::ReadAllBytes($Dll)
$pe=[BitConverter]::ToInt32($bytes,0x3c)
if ([BitConverter]::ToUInt32($bytes,$pe) -ne 0x4550 -or
    [BitConverter]::ToUInt16($bytes,$pe+4) -ne 0x8664 -or
    [BitConverter]::ToUInt16($bytes,$pe+24) -ne 0x20b -or
    ([BitConverter]::ToUInt16($bytes,$pe+22) -band 0x2000) -eq 0) {
    throw 'MouseAim output must be a Windows AMD64 PE32+ DLL.'
}

function Save-Dump([string]$Switch,[string]$Binary,[string]$Name) {
    $lines=& dumpbin.exe $Switch $Binary
    if ($LASTEXITCODE -ne 0) { throw "dumpbin failed for $Binary" }
    $lines | Set-Content -LiteralPath (Join-Path $ReportDirectory $Name) -Encoding UTF8
    return $lines -join "`n"
}

$null=Save-Dump '/headers' $Dll 'mouse-aim-headers.txt'
$imports=Save-Dump '/imports' $Dll 'mouse-aim-imports.txt'
$exports=Save-Dump '/exports' $Dll 'mouse-aim-exports.txt'
$ue4ssExports=Save-Dump '/exports' $Runtime 'ue4ss-exports.txt'
if ($imports -notmatch '(?im)^\s+UE4SS\.dll\s*$') { throw 'UE4SS.dll import is missing.' }
foreach ($crt in [regex]::Matches($imports,'(?im)^\s+((?:VCRUNTIME|MSVCP|CONCRT)[\w]*\.dll)\s*$')) {
    if ($crt.Groups[1].Value -notmatch '^(?:VCRUNTIME|MSVCP|CONCRT)140(?:_[\w]+)?\.dll$') {
        throw "MouseAim depends on an unexpected Visual C++ runtime: $($crt.Groups[1].Value)"
    }
}

$luaDefs=Get-Content -LiteralPath (Join-Path $repo 'native/src/ue4ss_lua.def')
foreach ($line in $luaDefs) {
    $name=$line.Trim()
    if (!$name.StartsWith('?')) { continue }
    $symbol='(?m)(?<!\S)'+[regex]::Escape($name)+'(?!\S)'
    if ($imports -notmatch $symbol -or $ue4ssExports -notmatch $symbol) {
        throw "UE4SS import/export ABI mismatch for $name"
    }
}

$nativeSource=Get-Content -Raw -LiteralPath (Join-Path $repo 'native/src/mouse_aim.cpp')
$expected=[regex]::Matches($nativeSource,'__declspec\(dllexport\)\s+int\s+(ac8_mouseaim_\w+)') |
    ForEach-Object { $_.Groups[1].Value }
$actual=[regex]::Matches($exports,'(?m)\b(ac8_mouseaim_\w+)\b') |
    ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique
if (!$expected -or (Compare-Object -ReferenceObject @($expected) -DifferenceObject @($actual))) {
    throw 'MouseAim Lua export names differ from the build source.'
}
# Map the real pinned runtime's exports without starting UE4SS's game initialization.
# Load MouseAim normally so Windows resolves its dependencies and calls its entry point.
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class AC8LoaderProbe
{
    [DllImport("kernel32.dll", EntryPoint="LoadLibraryExW", SetLastError=true, CharSet=CharSet.Unicode, ExactSpelling=true)]
    public static extern IntPtr MapRuntime(string path, IntPtr file, uint flags);
    [DllImport("kernel32.dll", EntryPoint="LoadLibraryW", SetLastError=true, CharSet=CharSet.Unicode, ExactSpelling=true)]
    public static extern IntPtr LoadModule(string path);
    [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Ansi, ExactSpelling=true)]
    public static extern IntPtr GetProcAddress(IntPtr module, string name);
    [DllImport("kernel32.dll")]
    public static extern bool FreeLibrary(IntPtr module);
}
'@
$runtimeModule=[AC8LoaderProbe]::MapRuntime($Runtime,[IntPtr]::Zero,1)
if ($runtimeModule -eq [IntPtr]::Zero) {
    throw "Could not map pinned UE4SS.dll: Win32 $([Runtime.InteropServices.Marshal]::GetLastWin32Error())"
}
try {
    $nativeModule=[AC8LoaderProbe]::LoadModule($Dll)
    if ($nativeModule -eq [IntPtr]::Zero) {
        throw "Could not load MouseAim DLL: Win32 $([Runtime.InteropServices.Marshal]::GetLastWin32Error())"
    }
    try {
        foreach ($name in $expected) {
            if ([AC8LoaderProbe]::GetProcAddress($nativeModule,$name) -eq [IntPtr]::Zero) {
                throw "The loaded MouseAim DLL does not export $name."
            }
        }
    } finally { $null=[AC8LoaderProbe]::FreeLibrary($nativeModule) }
} finally { $null=[AC8LoaderProbe]::FreeLibrary($runtimeModule) }

$hash=(Get-FileHash -LiteralPath $Dll -Algorithm SHA256).Hash
"$hash  ac8_mouse_aim_010.dll" | Set-Content -LiteralPath (Join-Path $ReportDirectory 'native.sha256') -Encoding ASCII
Write-Host "PASS AMD64 PE32+ DLL, $($actual.Count) Lua exports, pinned UE4SS ABI, redistributable imports and Windows loader smoke. SHA256 $hash"
