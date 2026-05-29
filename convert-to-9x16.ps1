# Resize all photos in ./foto to 1080x1920 (9:16)
# It keeps aspect ratio by center-cropping/padding via System.Drawing

$ErrorActionPreference = 'Stop'

$inputDir = Join-Path $PSScriptRoot 'foto'
$files = Get-ChildItem -Path $inputDir -File | Where-Object { $_.Extension -match '\.(jpg|jpeg|png|webp|bmp|gif)$' }

if (-not $files) {
  Write-Host 'No image files found in foto/'
  exit 0
}

$targetW = 1080
$targetH = 1920

# Ensure .NET can load System.Drawing (Windows PowerShell)
Add-Type -AssemblyName System.Drawing

foreach ($f in $files) {
  $inPath = $f.FullName
  $outPath = Join-Path $inputDir ($f.Name + '.resized.jpg')

  $img = [System.Drawing.Image]::FromFile($inPath)

  $srcW = $img.Width
  $srcH = $img.Height

  # compute scale to cover target (center-crop)
  $scale = [Math]::Max($targetW / $srcW, $targetH / $srcH)
  $newW = [int]([Math]::Round($srcW * $scale))
  $newH = [int]([Math]::Round($srcH * $scale))

  $bmp = New-Object System.Drawing.Bitmap $newW, $newH
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

  $g.DrawImage($img, 0, 0, $newW, $newH)
  $g.Dispose()
  $img.Dispose()

  # center-crop to 1080x1920
  $cropX = [int]([Math]::Floor(($newW - $targetW) / 2))
  $cropY = [int]([Math]::Floor(($newH - $targetH) / 2))

  $out = New-Object System.Drawing.Bitmap $targetW, $targetH
  $g2 = [System.Drawing.Graphics]::FromImage($out)
  $g2.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g2.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $g2.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

  $rect = New-Object System.Drawing.Rectangle $cropX, $cropY, $targetW, $targetH
  $g2.DrawImage($bmp, 0, 0, $rect, [System.Drawing.GraphicsUnit]::Pixel)
  $g2.Dispose()
  $bmp.Dispose()

  $out.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Jpeg)
  $out.Dispose()

  Write-Host "Resized: $($f.Name) -> $([System.IO.Path]::GetFileName($outPath))"
}

Write-Host 'Done.'

