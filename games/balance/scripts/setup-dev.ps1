$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$npmVersion = '12.2.0'
$npmIntegrity = 'sha512-ZsJjKpTnlmSXOLLXiU1xDCzC4Wlok4IwZmh/aw2KUuXytU7q6qMv/cUT7MoeSf95Slwuw/lRXYefGzGCspHPNQ=='
$toolsRoot = Join-Path $projectRoot '.tools'
$npmRoot = Join-Path $toolsRoot ('npm-' + $npmVersion)
$npmCli = Join-Path $npmRoot 'package\bin\npm-cli.js'
Get-Command node -ErrorAction Stop | Out-Null
node -e "const [a,b,c]=process.versions.node.split('.').map(Number);if(!((a===22&&(b>22||(b===22&&c>=2)))||(a===24&&b>=15)||a>=26))throw Error('Use Node 22.22.2+, 24.15+ or 26+');"
if ($LASTEXITCODE -ne 0) { throw 'Unsupported Node.js version.' }
if (-not (Test-Path -LiteralPath $npmCli)) {
    New-Item -ItemType Directory -Path $npmRoot -Force | Out-Null
    $archivePath = Join-Path $toolsRoot ('npm-' + $npmVersion + '.tgz')
    Invoke-WebRequest -Uri ('https://registry.npmjs.org/npm/-/npm-' + $npmVersion + '.tgz') -OutFile $archivePath
    $algorithm = [System.Security.Cryptography.SHA512]::Create()
    $archiveStream = [System.IO.File]::OpenRead($archivePath)
    try { $actualIntegrity = 'sha512-' + [Convert]::ToBase64String($algorithm.ComputeHash($archiveStream)) }
    finally { $archiveStream.Dispose(); $algorithm.Dispose() }
    if ($actualIntegrity -ne $npmIntegrity) { throw 'npm archive integrity mismatch.' }
    tar -xzf $archivePath -C $npmRoot
    if ($LASTEXITCODE -ne 0) { throw 'Unable to extract npm archive.' }
}
Push-Location -LiteralPath $projectRoot
try {
    node $npmCli --version
    if (Test-Path -LiteralPath 'package-lock.json') { $installCommand = 'ci' } else { $installCommand = 'install' }
    node $npmCli $installCommand --ignore-scripts --no-audit --no-fund --cache .cache/npm
    if ($LASTEXITCODE -ne 0) { throw 'Dependency installation failed.' }
    Write-Host 'Ready: .\npm.cmd test; .\npm.cmd run build:installer; .\npm.cmd run test:acceptance:desktop'
} finally { Pop-Location }
