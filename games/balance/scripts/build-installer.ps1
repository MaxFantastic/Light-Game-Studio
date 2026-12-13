param(
    [string]$PackageVersion = '1.4.9.1',
    [string]$OutputDirectory,
    [switch]$SkipDesktopBuild
)
$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -lt 6) { $env:PSModulePath = Join-Path $PSHOME 'Modules' }
Import-Module (Join-Path $PSHOME 'Modules\Microsoft.PowerShell.Security\Microsoft.PowerShell.Security.psd1') -ErrorAction Stop
$balanceRoot = Split-Path -Parent $PSScriptRoot
if ($PackageVersion -notmatch '^\d+\.\d+\.\d+\.\d+$') { throw 'Use a four-part installer version.' }
$balanceCompiler = @(
    (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'),
    (Join-Path $env:ProgramFiles 'Inno Setup 6\ISCC.exe')
) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $balanceCompiler) {
    $balanceCommand = Get-Command ISCC.exe -ErrorAction SilentlyContinue
    if ($balanceCommand) { $balanceCompiler = $balanceCommand.Source }
}
if (-not $balanceCompiler) { throw 'Inno Setup 6 ISCC.exe was not found.' }
$balanceCache = Join-Path $balanceRoot '.cache\installer'
New-Item -ItemType Directory -Path $balanceCache -Force | Out-Null
$balanceLock = Get-Content -LiteralPath (Join-Path $balanceRoot 'installer\runtime.lock.json') -Raw | ConvertFrom-Json
$balanceRuntime = Join-Path $balanceCache $balanceLock.filename
if (-not (Test-Path -LiteralPath $balanceRuntime)) {
    $balanceDownload = $balanceRuntime + '.download'
    & curl.exe --fail --location --retry 2 --output $balanceDownload $balanceLock.url
    if ($LASTEXITCODE -ne 0) { throw 'Microsoft offline runtime download failed.' }
    if ((Get-FileHash -LiteralPath $balanceDownload -Algorithm SHA256).Hash -ne $balanceLock.sha256) {
        throw 'Runtime download differs from the reviewed lock file. Review and pin a new release before rebuilding.'
    }
    Move-Item -LiteralPath $balanceDownload -Destination $balanceRuntime -Force
}
$balanceSignature = Get-AuthenticodeSignature -LiteralPath $balanceRuntime
if ((Get-FileHash -LiteralPath $balanceRuntime -Algorithm SHA256).Hash -ne $balanceLock.sha256 -or
    (Get-Item -LiteralPath $balanceRuntime).Length -ne $balanceLock.bytes -or
    $balanceSignature.Status -ne 'Valid' -or $balanceSignature.SignerCertificate.Subject -ne $balanceLock.signer) {
    throw 'Offline prerequisite failed the pinned SHA-256, size or Microsoft signature check.'
}
$balanceScript = Get-Content -LiteralPath (Join-Path $balanceRoot 'installer\BALANCE.iss') -Raw
if (-not $balanceScript.Contains($balanceLock.sha256)) { throw 'The installer runtime hash and lock file disagree.' }
& (Join-Path $PSScriptRoot 'make-installer-art.ps1')
if (-not $SkipDesktopBuild) {
    & (Join-Path $PSScriptRoot 'build-desktop.ps1') -Locked
}
$balancePublished = Join-Path $balanceRoot 'release\BALANCE_WebView_Preview'
if (-not (Test-Path -LiteralPath (Join-Path $balancePublished 'BALANCE.exe'))) { throw 'Build the desktop application first.' }
$balanceStage = Join-Path $balanceCache ('payload-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $balanceStage | Out-Null
try {
Get-ChildItem -LiteralPath $balancePublished | Copy-Item -Destination $balanceStage -Recurse
Copy-Item -LiteralPath (Join-Path $balanceRoot 'installer\INSTALLED_README.txt') -Destination (Join-Path $balanceStage 'README.txt') -Force
@{ GameVersion = '1.4.9'; PackageVersion = $PackageVersion; RuntimeSHA256 = $balanceLock.sha256 } |
    ConvertTo-Json | Set-Content -LiteralPath (Join-Path $balanceStage 'install-build.json') -Encoding UTF8
if (-not $OutputDirectory) { $OutputDirectory = $balanceRoot }
$OutputDirectory = [IO.Path]::GetFullPath($OutputDirectory)
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$balanceArgs = @('/Qp', ('/DPackageVersion=' + $PackageVersion), ('/DPayloadDir=' + $balanceStage),
    ('/DRuntimeInstaller=' + $balanceRuntime), ('/O' + $OutputDirectory), (Join-Path $balanceRoot 'installer\BALANCE.iss'))
& $balanceCompiler @balanceArgs
if ($LASTEXITCODE -ne 0) { throw 'Inno Setup compilation failed.' }
$balanceSetup = Join-Path $OutputDirectory 'BALANCE_Setup_1.4.9_Offline_x64.exe'
$balanceHash = (Get-FileHash -LiteralPath $balanceSetup -Algorithm SHA256).Hash
($balanceHash + '  ' + [IO.Path]::GetFileName($balanceSetup)) | Set-Content -LiteralPath ($balanceSetup + '.sha256.txt') -Encoding ASCII
@{ Installer = $balanceSetup; PackageVersion = $PackageVersion; Bytes = (Get-Item -LiteralPath $balanceSetup).Length;
    SHA256 = $balanceHash; Compiler = $balanceCompiler; Runtime = $balanceLock;
    DesktopDLLSHA256 = (Get-FileHash -LiteralPath (Join-Path $balancePublished 'BALANCE.dll') -Algorithm SHA256).Hash } |
    ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $OutputDirectory 'build-info.json') -Encoding UTF8
Write-Host ('Installer ready: ' + $balanceSetup)
} finally {
    $balanceStageFull = [IO.Path]::GetFullPath($balanceStage)
    $balanceCachePrefix = [IO.Path]::GetFullPath($balanceCache).TrimEnd('\') + '\'
    if (-not $balanceStageFull.StartsWith($balanceCachePrefix, [StringComparison]::OrdinalIgnoreCase) -or
        [IO.Path]::GetFileName($balanceStageFull) -notmatch '^payload-[0-9a-f]{32}$') {
        throw 'Refusing to clean a staging directory outside the installer cache.'
    }
    Remove-Item -LiteralPath $balanceStageFull -Recurse -Force
}
