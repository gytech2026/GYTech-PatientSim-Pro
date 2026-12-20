#requires -Version 5.1
<#
.SYNOPSIS
  Generates the Microsoft Store AppX logo assets from the authoritative GYTech icon.
.DESCRIPTION
  Source artwork: assets/branding/gytech-logo.svg (original GYTech mark),
  rendered master build/icon.png (1024x1024). Square tiles are proportionally
  resampled. The Wide310x150Logo uses the same square mark at 150x150 centered
  on #050b0e (the logo's dark gradient end colour); the mark is never stretched.
  Output is written to build/appx, electron-builder's standard AppX asset folder.
#>
param(
  [string]$SourceIcon = 'build\icon.png',
  [string]$OutputDirectory = 'build\appx'
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
Set-Location $root
Add-Type -AssemblyName System.Drawing
$sourcePath = if ([IO.Path]::IsPathRooted($SourceIcon)) { $SourceIcon } else { Join-Path $root $SourceIcon }
$outDir = if ([IO.Path]::IsPathRooted($OutputDirectory)) { $OutputDirectory } else { Join-Path $root $OutputDirectory }
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$source = [System.Drawing.Image]::FromFile($sourcePath)
try {
  if ($source.Width -ne $source.Height) { throw "Source logo must be square; got $($source.Width)x$($source.Height)." }
  function Set-HighQuality([System.Drawing.Graphics]$g) {
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
  }
  function New-SquareAsset([int]$size, [string]$name) {
    $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    try {
      $g.Clear([System.Drawing.Color]::Transparent)
      Set-HighQuality $g
      $dest = New-Object System.Drawing.Rectangle(0, 0, $size, $size)
      $g.DrawImage($source, $dest, 0, 0, $source.Width, $source.Height, [System.Drawing.GraphicsUnit]::Pixel)
    } finally { $g.Dispose() }
    try { $bmp.Save((Join-Path $outDir $name), [System.Drawing.Imaging.ImageFormat]::Png) } finally { $bmp.Dispose() }
  }
  New-SquareAsset 50 'StoreLogo.png'
  New-SquareAsset 44 'Square44x44Logo.png'
  New-SquareAsset 150 'Square150x150Logo.png'
  # Wide tile: preserve aspect ratio by drawing the 150x150 square mark in the
  # centre of a 310x150 canvas, not by resizing the logo to the wide rectangle.
  $wide = New-Object System.Drawing.Bitmap(310, 150, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $wg = [System.Drawing.Graphics]::FromImage($wide)
  try {
    $wg.Clear([System.Drawing.Color]::FromArgb(255, 5, 11, 14)) # #050b0e logo gradient end
    Set-HighQuality $wg
    $dest = New-Object System.Drawing.Rectangle(80, 0, 150, 150)
    $wg.DrawImage($source, $dest, 0, 0, $source.Width, $source.Height, [System.Drawing.GraphicsUnit]::Pixel)
  } finally { $wg.Dispose() }
  try { $wide.Save((Join-Path $outDir 'Wide310x150Logo.png'), [System.Drawing.Imaging.ImageFormat]::Png) } finally { $wide.Dispose() }
} finally { $source.Dispose() }
Write-Host "AppX assets generated from $SourceIcon into $outDir"
