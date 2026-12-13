param(
    [string]$Godot = $env:GODOT,
    [switch]$Play,
    [switch]$HeadlessOnly
)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$artifacts = Join-Path $project 'artifacts'
New-Item -ItemType Directory -Path $artifacts -Force | Out-Null

if (-not $Godot) {
    $command = Get-Command godot.exe -ErrorAction SilentlyContinue
    if ($command) { $Godot = $command.Source }
}
if (-not $Godot) {
    $base = $project
    for ($depth=0; $depth -le 4 -and $base; $depth++) {
        $exe = Join-Path $base 'tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe'
        if (Test-Path -LiteralPath $exe) { $Godot=$exe; break }
        $base = Split-Path -Parent $base
    }
}
if (-not $Godot) { throw 'Set GODOT to the Godot 4.7.2 executable or add godot.exe to PATH.' }
$Godot = (Get-Command $Godot -CommandType Application).Source
$console = $Godot -replace '(?<!_console)\.exe$','_console.exe'
if (-not (Test-Path -LiteralPath $console)) { $console=$Godot }
function Invoke-GameCheck([string]$Name, [string[]]$Options, [string]$Expected) {
    $out = Join-Path $artifacts "$Name.log"
    $err = Join-Path $artifacts "$Name.err.log"
    $job = Start-Process -FilePath $console -WorkingDirectory $project -WindowStyle Hidden -ArgumentList $Options -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
    $null = $job.Handle
    if (-not $job.WaitForExit(150000)) { $job.Kill(); throw "$Name timeout" }
    $job.WaitForExit()
    $lines = (Get-Content -LiteralPath $out,$err -Encoding UTF8) -join [Environment]::NewLine
    if ($job.ExitCode -ne 0 -or $lines -match 'SCRIPT ERROR|SHADER ERROR|ERROR:|FAIL ' -or ($Expected -and $lines -notmatch $Expected)) {
        throw "$Name failed (exit $($job.ExitCode)). Check $out and $err."
    }
    Write-Host "PASS $Name"
}
$render = @('--rendering-method','forward_plus','--rendering-driver','vulkan','--disable-vsync','--resolution','1920x1080')
if (-not $Play -or -not (Test-Path (Join-Path $project '.godot\imported\probe.png-*.ctex'))) {
    Invoke-GameCheck 'import' @('--headless','--import') ''
}
if ($Play) {
    Start-Process -FilePath $Godot -WorkingDirectory $project -ArgumentList $render
    exit 0
}
Invoke-GameCheck 'collision' @('--headless','--fixed-fps','240','--quit-after','800','--script','res://check_flight.gd') 'Flight checks 14/14'
$campaign = @('--headless','--fixed-fps','240','--quit-after','90000','--script','res://check_escape.gd','--','--escape-check')
Invoke-GameCheck 'story' $campaign 'Escape checks 57/57'
Invoke-GameCheck 'districts' @('--headless','--fixed-fps','240','--quit-after','3000','--script','res://check_districts.gd','--','--escape-check') 'District checks 70/70'
Invoke-GameCheck 'escape' ($campaign + @('--walk')) 'Escape checks 40/40'
$street = @('--script','res://check_street.gd','--','--escape-check')
Invoke-GameCheck 'street' (@('--headless','--fixed-fps','240','--quit-after','800') + $street) 'Street checks 44/44'
if (-not $HeadlessOnly) {
    Invoke-GameCheck 'audio' ($render + @('--quit-after','10000') + $street + @('--listen')) 'Street checks 7/7'
    $before = [DateTime]::UtcNow
    Invoke-GameCheck 'cruise' ($render + @('--quit-after','9000','--','--verify','--live','--short')) 'Cruise benchmark:'
    foreach ($shot in 'game35.png','game55.png','game95.png','game200.png') {
        $image = Get-Item -LiteralPath (Join-Path $artifacts $shot)
        if ($image.LastWriteTimeUtc -lt $before -or $image.Length -lt 10240) { throw "Missing or stale screenshot $shot" }
    }
    Write-Host 'PASS in-game captures'
}
Write-Host "PASS 14 flight, 57 story, 70 district, 40 route and 44 street checks. Logs: $artifacts"
