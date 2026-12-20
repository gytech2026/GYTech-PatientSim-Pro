#requires -Version 5.1
<#
  Validates the Microsoft Store AppX tile/logo assets before packaging.
  The Wide310x150Logo is a 310x150 tile with the square GYTech mark centred at
  150x150; the square assets are proportional renders from build/icon.png.
#>
param(
  [string]$AssetDirectory = 'build\appx',
  [string]$OutJson = 'reports\remediation\APPX_ASSET_TESTS.json'
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
Set-Location $root
Add-Type -AssemblyName System.Drawing
$dir = if ([IO.Path]::IsPathRooted($AssetDirectory)) { $AssetDirectory } else { Join-Path $root $AssetDirectory }
$expected = [ordered]@{
  'StoreLogo.png' = @(50, 50)
  'Square44x44Logo.png' = @(44, 44)
  'Square150x150Logo.png' = @(150, 150)
  'Wide310x150Logo.png' = @(310, 150)
}
$results = @()
function Add-AssetCheck([string]$name, [bool]$pass, [string]$detail) {
  $script:results += [pscustomobject]@{ name = $name; pass = [bool]$pass; detail = [string]$detail }
  Write-Host ("{0}  {1}  :: {2}" -f $(if ($pass) { 'PASS' } else { 'FAIL' }), $name, $detail)
}
$sourcePath = Join-Path $root 'build\icon.png'
if (Test-Path -LiteralPath $sourcePath) {
  $src = [System.Drawing.Image]::FromFile($sourcePath)
  try { Add-AssetCheck 'Authoritative source icon is square 1024x1024' ($src.Width -eq 1024 -and $src.Height -eq 1024) "source=build/icon.png $($src.Width)x$($src.Height)" } finally { $src.Dispose() }
} else { Add-AssetCheck 'Authoritative source icon is square 1024x1024' $false 'missing build/icon.png' }
foreach ($name in $expected.Keys) {
  $path = Join-Path $dir $name
  $exists = Test-Path -LiteralPath $path -PathType Leaf
  Add-AssetCheck "$name exists" $exists $path
  if (-not $exists) { continue }
  try {
    $image = [System.Drawing.Image]::FromFile($path)
    try {
      $wantW = $expected[$name][0]; $wantH = $expected[$name][1]
      Add-AssetCheck "$name is exactly $wantW x $wantH" ($image.Width -eq $wantW -and $image.Height -eq $wantH) "actual=$($image.Width)x$($image.Height) fileBytes=$((Get-Item -LiteralPath $path).Length)"
    } finally { $image.Dispose() }
  } catch {
    Add-AssetCheck "$name decodes as an image" $false $_.Exception.Message
  }
}
$summary = [ordered]@{ passed = @($results | Where-Object { $_.pass }).Count; failed = @($results | Where-Object { -not $_.pass }).Count; total = $results.Count }
$out = [ordered]@{ schema = 'gytech-appx-asset-tests.v1'; generatedAt = (Get-Date).ToUniversalTime().ToString('o'); expected = $expected; summary = $summary; results = @($results) }
$outPath = Join-Path $root $OutJson
New-Item -ItemType Directory -Force -Path (Split-Path $outPath -Parent) | Out-Null
$out | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $outPath -Encoding UTF8
Write-Host "==== APPX ASSET TESTS passed=$($summary.passed) failed=$($summary.failed) total=$($summary.total) ===="
if ($summary.failed -gt 0) { exit 1 }
exit 0
