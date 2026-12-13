# Original geometric artwork rendered with Windows drawing APIs; no font files are distributed.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$balanceArt = Join-Path (Split-Path -Parent $PSScriptRoot) 'installer\assets'
New-Item -ItemType Directory -Path $balanceArt -Force | Out-Null
function Draw-BalanceMark($Graphics, [int]$X, [int]$Y, [int]$Size) {
    $balanceDark = New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(21, 40, 58))
    $balanceWhite = New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(234, 242, 247))
    $balanceAccent = New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(91, 199, 206))
    try {
        $Graphics.FillRectangle($balanceDark, $X, $Y, $Size, $Size)
        $balanceUnit = $Size / 16.0
        $Graphics.FillRectangle($balanceWhite, [single]($X+4*$balanceUnit), [single]($Y+3*$balanceUnit), [single](2*$balanceUnit), [single](10*$balanceUnit))
        foreach ($balanceRow in @(3,7,11)) {
            $Graphics.FillRectangle($balanceWhite, [single]($X+6*$balanceUnit), [single]($Y+$balanceRow*$balanceUnit), [single](6*$balanceUnit), [single](2*$balanceUnit))
        }
        $Graphics.FillRectangle($balanceAccent, [single]($X+10*$balanceUnit), [single]($Y+4*$balanceUnit), [single](2*$balanceUnit), [single](3*$balanceUnit))
        $Graphics.FillRectangle($balanceAccent, [single]($X+10*$balanceUnit), [single]($Y+8*$balanceUnit), [single](2*$balanceUnit), [single](3*$balanceUnit))
    } finally { $balanceDark.Dispose(); $balanceWhite.Dispose(); $balanceAccent.Dispose() }
}
$balanceFrames = @()
foreach ($balanceSize in @(16,32,48,64,128,256)) {
    $balanceBitmap = New-Object Drawing.Bitmap($balanceSize, $balanceSize)
    $balanceGraphics = [Drawing.Graphics]::FromImage($balanceBitmap)
    Draw-BalanceMark $balanceGraphics 0 0 $balanceSize
    $balanceMemory = New-Object IO.MemoryStream
    $balanceBitmap.Save($balanceMemory, [Drawing.Imaging.ImageFormat]::Png)
    $balanceFrames += ,@{ Size=$balanceSize; Bytes=$balanceMemory.ToArray() }
    $balanceMemory.Dispose(); $balanceGraphics.Dispose(); $balanceBitmap.Dispose()
}
$balanceIconFile = [IO.File]::Create((Join-Path $balanceArt 'balance.ico'))
$balanceWriter = New-Object IO.BinaryWriter($balanceIconFile)
try {
    $balanceWriter.Write([uint16]0); $balanceWriter.Write([uint16]1); $balanceWriter.Write([uint16]$balanceFrames.Count)
    $balanceOffset = 6 + 16 * $balanceFrames.Count
    foreach ($balanceFrame in $balanceFrames) {
        $balanceDimension = if ($balanceFrame.Size -eq 256) { 0 } else { $balanceFrame.Size }
        $balanceWriter.Write([byte]$balanceDimension); $balanceWriter.Write([byte]$balanceDimension)
        $balanceWriter.Write([byte]0); $balanceWriter.Write([byte]0); $balanceWriter.Write([uint16]1); $balanceWriter.Write([uint16]32)
        $balanceWriter.Write([uint32]$balanceFrame.Bytes.Length); $balanceWriter.Write([uint32]$balanceOffset)
        $balanceOffset += $balanceFrame.Bytes.Length
    }
    foreach ($balanceFrame in $balanceFrames) { $balanceWriter.Write([byte[]]$balanceFrame.Bytes) }
} finally { $balanceWriter.Dispose(); $balanceIconFile.Dispose() }
$balanceBitmap = New-Object Drawing.Bitmap(328, 628)
$balanceGraphics = [Drawing.Graphics]::FromImage($balanceBitmap)
$balanceGraphics.Clear([Drawing.Color]::FromArgb(21,40,58))
Draw-BalanceMark $balanceGraphics 44 62 128
$balanceBrush = New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(234,242,247))
$balanceAccentBrush = New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(91,199,206))
$balanceFont = New-Object Drawing.Font('Segoe UI',27,[Drawing.FontStyle]::Bold)
$balanceSmallFont = New-Object Drawing.Font('Segoe UI',11)
try {
    $balanceGraphics.DrawString('BALANCE', $balanceFont, $balanceBrush, 35, 233)
    $balanceGraphics.FillRectangle($balanceAccentBrush, 44, 308, 238, 3)
    $balanceGraphics.DrawString('MaxFantastic', $balanceSmallFont, $balanceBrush, 41, 345)
    $balanceGraphics.DrawString('Game Studio', $balanceSmallFont, $balanceBrush, 41, 375)
    $balanceGraphics.DrawString('DESKTOP / 1.4.9', $balanceSmallFont, $balanceBrush, 41, 546)
    $balanceBitmap.Save((Join-Path $balanceArt 'wizard.bmp'), [Drawing.Imaging.ImageFormat]::Bmp)
} finally {
    $balanceFont.Dispose(); $balanceSmallFont.Dispose(); $balanceBrush.Dispose(); $balanceAccentBrush.Dispose()
    $balanceGraphics.Dispose(); $balanceBitmap.Dispose()
}
$balanceBitmap = New-Object Drawing.Bitmap(110,110)
$balanceGraphics = [Drawing.Graphics]::FromImage($balanceBitmap)
Draw-BalanceMark $balanceGraphics 0 0 110
$balanceBitmap.Save((Join-Path $balanceArt 'wizard-small.bmp'), [Drawing.Imaging.ImageFormat]::Bmp)
$balanceGraphics.Dispose(); $balanceBitmap.Dispose()
