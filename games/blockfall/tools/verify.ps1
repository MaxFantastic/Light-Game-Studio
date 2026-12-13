param(
    [string]$Godot = '',
    [switch]$SkipVisual,
    [int]$TimeoutSeconds = 180
)

# This project is self-contained: every path is resolved from the project root,
# so the folder can be cloned anywhere and still verify.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$project = $root
$artifacts = Join-Path $root 'artifacts'
New-Item -ItemType Directory -Force -Path $artifacts | Out-Null
# Keep the screenshots inside this project so the folder stays self-contained.
$env:BLOCKFALL_ARTIFACTS = $artifacts

# Standalone project: first look for a tools\godot-4.7.2 folder above the
# project (up to four levels), then beside it, then inside it, then PATH.
if (-not $Godot) {
    $candidates = @(
        (Join-Path $root '..\..\..\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe'),
        (Join-Path $root '..\..\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe'),
        (Join-Path $root '..\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe'),
        (Join-Path $root '..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe'),
        (Join-Path $root 'tools\godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe')
    )
    $Godot = $candidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
}
if (-not $Godot) {
    $cmd = Get-Command 'godot.exe' -ErrorAction SilentlyContinue
    if ($cmd) { $Godot = $cmd.Source }
}
if (-not $Godot) {
    throw 'Could not find Godot 4.7.2. Put it in a tools\godot-4.7.2 folder above or beside the project, pass -Godot <path>, or add godot.exe to PATH.'
}
$Godot = (Resolve-Path -LiteralPath $Godot).Path

function Invoke-Godot {
    param([string[]]$Arguments)
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Godot
    $psi.Arguments = ($Arguments | ForEach-Object {
        if ($_ -match '\s') { '"' + $_ + '"' } else { $_ }
    }) -join ' '
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi
    [void]$proc.Start()
    $outTask = $proc.StandardOutput.ReadToEndAsync()
    $errTask = $proc.StandardError.ReadToEndAsync()
    if (-not $proc.WaitForExit($TimeoutSeconds * 1000)) {
        $proc.Kill()
        throw "Godot timed out after $TimeoutSeconds s: $($psi.Arguments)"
    }
    return @{ Code = $proc.ExitCode; Out = $outTask.Result; Err = $errTask.Result }
}

Write-Host "[verify] godot: $Godot"
Write-Host "[verify] importing $project"
$import = Invoke-Godot @('--headless', '--path', $project, '--import')
Write-Host "[verify] import exit=$($import.Code)"

Write-Host "[verify] running self test"
$test = Invoke-Godot @('--headless', '--path', $project, '--', '--selftest')
$lines = ($test.Out -split "`n") | Where-Object { $_ -match '^\[selftest\] (PASS|FAIL)' }
$checks = @()
foreach ($line in $lines) {
    $clean = $line.Trim()
    $checks += [ordered]@{
        result = $(if ($clean -match '^\[selftest\] PASS') { 'PASS' } else { 'FAIL' })
        detail = ($clean -replace '^\[selftest\] (PASS|FAIL) ', '')
    }
}
$pass = ($checks | Where-Object { $_.result -eq 'PASS' }).Count
$fail = ($checks | Where-Object { $_.result -eq 'FAIL' }).Count
Write-Host "[verify] self test: $pass passed, $fail failed (exit=$($test.Code))"

$shots = @()
if (-not $SkipVisual) {
    Write-Host "[verify] running visual capture"
    Get-ChildItem -Path $artifacts -Filter 'm0-*.png' -ErrorAction SilentlyContinue | Remove-Item -Force
    $visual = Invoke-Godot @('--path', $project, '--', '--autoplay')
    $shots = (($visual.Out -split "`n") | Where-Object { $_ -match '^\[shot\]' }) | ForEach-Object { $_.Trim() }
    Write-Host "[verify] visual exit=$($visual.Code) shots=$($shots.Count)"
}

$report = [ordered]@{
    timestamp = (Get-Date).ToString('s')
    godot = '4.7.2.stable'
    project = '.'
    selftest = [ordered]@{ passed = $pass; failed = $fail; exit = $test.Code; checks = $checks }
    screenshots = $shots
    importExit = $import.Code
}
$jsonPath = Join-Path $artifacts 'verification.json'
$report | ConvertTo-Json -Depth 6 | Set-Content -Path $jsonPath -Encoding UTF8
Write-Host "[verify] wrote $jsonPath"

if ($fail -gt 0 -or $test.Code -ne 0) { exit 1 }
exit 0
