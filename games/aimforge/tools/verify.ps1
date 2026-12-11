param(
    [switch]$SkipAutoplay,
    [switch]$KeepSave
)

# This project is self-contained: paths are resolved from the project root.
$root = Split-Path -Parent $PSScriptRoot
$project = $root
$artifacts = Join-Path $root 'artifacts'

# Standalone project: first look for a tools\godot-4.7.2 folder above the
# project (up to four levels), then beside it, then inside it.
$consoleCandidates = @(
    (Join-Path $root '..\..\..\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe'),
    (Join-Path $root '..\..\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe'),
    (Join-Path $root '..\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe'),
    (Join-Path $root '..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe'),
    (Join-Path $root 'tools\godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe')
)
$windowedCandidates = @(
    (Join-Path $root '..\..\..\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe'),
    (Join-Path $root '..\..\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe'),
    (Join-Path $root '..\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe'),
    (Join-Path $root '..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe'),
    (Join-Path $root 'tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe')
)
$console = $consoleCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
$windowed = $windowedCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $console -or -not $windowed) {
    throw 'Could not find Godot 4.7.2. Put it in a tools\godot-4.7.2 folder above or beside the project, or edit the candidate paths at the top of tools\verify.ps1.'
}

foreach ($path in @($project, $artifacts)) {
    if (-not (Test-Path -LiteralPath $path)) {
        throw "AIMFORGE verify prerequisite missing: $path"
    }
}

$console = (Resolve-Path -LiteralPath $console).Path
$windowed = (Resolve-Path -LiteralPath $windowed).Path
$project = (Resolve-Path -LiteralPath $project).Path
$artifacts = (Resolve-Path -LiteralPath $artifacts).Path

# Godot writes harmless platform warnings (certificate store, user:// logs) to
# stderr even on success. Windows PowerShell 5.1 treats native stderr as an
# error record, so keep Continue here and assert every exit code explicitly.
$ErrorActionPreference = 'Continue'

Write-Host '== AIMFORGE verify ==' -ForegroundColor Cyan
Write-Host "project: $project"

# Keep generated screenshots out of the import cache.
$gdignore = Join-Path $artifacts '.gdignore'
if (-not (Test-Path -LiteralPath $gdignore)) {
    Set-Content -LiteralPath $gdignore -Value '' -Encoding ascii
}
Get-ChildItem -LiteralPath $artifacts -Filter '*.import' -File | Remove-Item -Force -ErrorAction SilentlyContinue

# Route Godot through cmd.exe so its platform warnings stay ordinary text.
# Windows PowerShell 5.1 otherwise turns native stderr into NativeCommandError.
Write-Host '-- import --'
$importCommand = '"' + $console + '" --headless --path "' + $project + '" --import 2>&1'
& cmd.exe /d /c $importCommand | Out-Host
$importCode = $LASTEXITCODE
if ($importCode -ne 0) { throw "Godot import failed with exit code $importCode" }

Write-Host '-- headless selftest --'
$selftestLog = Join-Path $artifacts 'selftest.log'
$selftestCommand = '"' + $console + '" --headless --path "' + $project + '" -- --selftest 2>&1'
& cmd.exe /d /c $selftestCommand | Tee-Object -FilePath $selftestLog | Out-Host
$selftestCode = $LASTEXITCODE
if ($selftestCode -ne 0) { throw "AIMFORGE selftest failed with exit code $selftestCode" }
$selftestText = Get-Content -LiteralPath $selftestLog -Raw
if ($selftestText -notmatch '\[selftest\] PASS \d+/\d+') {
    throw "AIMFORGE selftest did not print a PASS line; see $selftestLog"
}

if ($SkipAutoplay) {
    Write-Host 'AIMFORGE VERIFY PASS (autoplay skipped)' -ForegroundColor Green
    exit 0
}

Write-Host '-- windowed autoplay --'
$autoplayLog = Join-Path $artifacts 'autoplay.log'
$expected = @(
    '01-menu.png', '02-menu-motionshot.png', '03-settings.png', '04-stats.png',
    '05-countdown.png', '06-gameplay.png', '07-pause.png', '08-results.png',
    '09-menu-light.png', '10-gameplay-light.png'
)
foreach ($name in $expected) {
    $file = Join-Path $artifacts $name
    if (Test-Path -LiteralPath $file) { Remove-Item -LiteralPath $file -Force }
}
$autoplayCommand = '"' + $windowed + '" --path "' + $project + '" -- --autoplay 2>&1'
& cmd.exe /d /c $autoplayCommand | Tee-Object -FilePath $autoplayLog | Out-Host
$autoplayCode = $LASTEXITCODE
if ($autoplayCode -ne 0) { throw "AIMFORGE autoplay failed with exit code $autoplayCode" }

foreach ($name in $expected) {
    $file = Join-Path $artifacts $name
    if (-not (Test-Path -LiteralPath $file)) { throw "Missing screenshot: $file" }
    if ((Get-Item -LiteralPath $file).Length -lt 10000) { throw "Screenshot looks empty: $file" }
}

$autoplayText = Get-Content -LiteralPath $autoplayLog -Raw
if ($autoplayText -notmatch '\[autoplay\] PASS screenshots=10') {
    throw "Autoplay did not print its PASS line; see $autoplayLog"
}

if (-not $KeepSave) {
    $tempSave = Join-Path $project 'aimforge_autoplay.cfg'
    if (Test-Path -LiteralPath $tempSave) { Remove-Item -LiteralPath $tempSave -Force }
}

Write-Host 'AIMFORGE VERIFY PASS' -ForegroundColor Green
