param(
    [string] $Compiler = "$PSScriptRoot/../bin/pawncc.exe",
    [string] $Baseline
)

$ErrorActionPreference = 'Stop'
$Compiler = (Resolve-Path -LiteralPath $Compiler).Path
if ($Baseline) { $Baseline = (Resolve-Path -LiteralPath $Baseline).Path }
if (!(Get-Command cl.exe -ErrorAction SilentlyContinue) -or $env:VSCMD_ARG_TGT_ARCH -ne 'x86') {
    throw 'Run this script from an x86 Native Tools Command Prompt for Visual Studio.'
}

$root = (Resolve-Path "$PSScriptRoot/..").Path
$dir = New-Item -ItemType Directory -Force -Path "$root/build/vm"
$amx = "$root/source/amx"
Push-Location $dir
try {
    & cl.exe /nologo /O2 /DNDEBUG /D_CRT_SECURE_NO_WARNINGS /DAMX_NODYNALOAD /DHAVE_STDINT_H "/I$amx" "$PSScriptRoot/run-initref.c" "$amx/amx.c" "$amx/amxaux.c" /Fe:vm.exe
    if ($LASTEXITCODE) { throw 'Could not build the AMX test runner.' }

    $cases = foreach ($level in 0..2) {
        foreach ($debug in 0..3) {
            foreach ($compact in '+','-') {
                foreach ($compat in '+','-') {
                    [pscustomobject]@{ O=$level; d=$debug; C=$compact; Z=$compat }
                }
            }
        }
    }
    $rows = foreach ($src in Get-ChildItem "$PSScriptRoot/*.pwn") {
        foreach ($case in $cases) {
            $flags = @($src.FullName, '-p', "-O$($case.O)", "-d$($case.d)", "-C$($case.C)", "-Z$($case.Z)")
            $log = & $Compiler @flags '-otest.amx' 2>&1
            if ($LASTEXITCODE) { throw "$flags failed. $log" }
            $result = & .\vm.exe test.amx
            if ($LASTEXITCODE) { throw "$flags failed. $result" }
            $same = $null
            if ($Baseline) {
                $log = & $Baseline @flags '-obase.amx' 2>&1
                if ($LASTEXITCODE) { throw "$flags failed on the baseline. $log" }
                $same = (Get-FileHash base.amx).Hash -eq (Get-FileHash test.amx).Hash
                if (!$same) { throw "Different AMX files for $flags" }
            }
            [pscustomobject]@{ src=$src.Name; O=$case.O; d=$case.d; C=$case.C; Z=$case.Z; result=$result; identical=$same }
        }
    }
    $rows | Export-Csv vm.csv
    Write-Output "$($rows.Count) VM tests passed."

    $rows = foreach ($test in Import-Csv "$PSScriptRoot/3.11.5o/arithmetic.csv") {
        "main(){return $($test.expr);}" | Set-Content -Encoding ascii arith.pwn
        $log = & $Compiler arith.pwn '-p' '-a' '-O0' '-d0' 2>&1
        if ($LASTEXITCODE) { throw "$($test.expr) failed. $log" }
        $asm = Get-Content arith.asm -Raw
        $actual = if ($asm -match 'const\.pri\s+([0-9a-f]+)') {
            [Convert]::ToInt32($Matches[1],16)
        } elseif ($asm -match 'zero\.pri') { 0 } else { throw "Unexpected assembly for $($test.expr)" }
        if ($actual -ne [int]$test.expected) { throw "$($test.expr) gave $actual, expected $($test.expected)" }
        [pscustomobject]@{ expr=$test.expr; expected=$test.expected; actual=$actual; exit=0; ok=$true }
    }
    $rows | Export-Csv arithmetic.csv
    Write-Output "$($rows.Count) arithmetic tests passed. Results in $dir"
} finally {
    Pop-Location
}
