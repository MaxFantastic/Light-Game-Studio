param([switch]$Locked)
$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -lt 6) { $env:PSModulePath = Join-Path $PSHOME 'Modules' }
$balanceRoot = Split-Path -Parent $PSScriptRoot
& (Join-Path $PSScriptRoot 'make-installer-art.ps1')
$env:DOTNET_CLI_HOME = Join-Path $balanceRoot '.cache\dotnet'
$env:NUGET_PACKAGES = Join-Path $balanceRoot '.cache\nuget'
$env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
$env:DOTNET_GENERATE_ASPNET_CERTIFICATE = 'false'
$balanceProject = Join-Path $balanceRoot 'desktop\BALANCE.Desktop\BALANCE.Desktop.csproj'
$balanceOutput = Join-Path $balanceRoot 'release\BALANCE_WebView_Preview'
$balanceRestoreArgs = @('restore', $balanceProject, '-r', 'win-x64', '--source', 'https://api.nuget.org/v3/index.json')
if ($Locked) { $balanceRestoreArgs += '--locked-mode' }
& dotnet @balanceRestoreArgs
if ($LASTEXITCODE -ne 0) { throw 'Desktop dependency restore failed.' }
& dotnet publish $balanceProject -c Release -r win-x64 --self-contained true --no-restore -o $balanceOutput
if ($LASTEXITCODE -ne 0) { throw 'Desktop publish failed.' }
Write-Host "Preview ready: $balanceOutput\BALANCE.exe"
