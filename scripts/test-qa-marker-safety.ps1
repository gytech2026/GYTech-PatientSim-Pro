#requires -Version 5.1
<#
  Regression fixtures for QA marker safety. Uses only a temporary directory and
  never touches the real %APPDATA%\GYTech PatientSim Pro user-data directory.
#>
param([string]$OutJson = 'reports\remediation\WINDOWS_QA_MARKER_TESTS.json')
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $root
. (Join-Path $PSScriptRoot 'lib\qa-marker.ps1')
$tempRoot = Join-Path $env:TEMP ("gytech-qa-marker-test-" + [guid]::NewGuid().ToString('N'))
$userData = Join-Path $tempRoot 'GYTech PatientSim Pro'
New-Item -ItemType Directory -Force -Path $userData | Out-Null
$legacy = Join-Path $userData 'microsoft-store-qa-marker.txt'
$settings = Join-Path $userData 'user-settings.json'
$legacyContent = 'PRE-EXISTING LEGACY MARKER — MUST SURVIVE'
$settingsContent = '{"theme":"high-contrast","userData":"must survive"}'
Set-Content -LiteralPath $legacy -Value $legacyContent -Encoding UTF8 -NoNewline
Set-Content -LiteralPath $settings -Value $settingsContent -Encoding UTF8 -NoNewline
$results = @()
function Add-Fixture([string]$name, [bool]$pass, [string]$detail) {
  $script:results += [pscustomobject]@{ name = $name; pass = $pass; detail = $detail }
  Write-Host ("{0}  {1}  :: {2}" -f $(if ($pass) { 'PASS' } else { 'FAIL' }), $name, $detail)
}
try {
  # 1. Unique marker leaves pre-existing files and legacy marker untouched.
  $m = New-QaMarker -UserDataPath $userData
  $unique = ($m.Name -ne 'microsoft-store-qa-marker.txt') -and ($m.Name -match '^microsoft-store-qa-marker\.[0-9a-f]{32}\.txt$')
  $legacyIntact = ((Get-Content -LiteralPath $legacy -Raw) -eq $legacyContent) -and ((Get-Content -LiteralPath $settings -Raw) -eq $settingsContent)
  Add-Fixture 'New marker uses a unique filename and preserves pre-existing user files' ($unique -and $legacyIntact -and (Test-Path -LiteralPath $m.Path)) "unique=$unique legacyIntact=$legacyIntact"
  $removed = Remove-QaMarker $m
  Add-Fixture 'Cleanup removes only the new marker, never legacy marker/user-data directory' ($removed -and -not (Test-Path -LiteralPath $m.Path) -and (Test-Path -LiteralPath $legacy) -and (Test-Path -LiteralPath $settings) -and (Test-Path -LiteralPath $userData)) "removed=$removed"
  Add-Fixture 'Pre-existing marker and settings bytes are unchanged after cleanup' (((Get-Content -LiteralPath $legacy -Raw) -eq $legacyContent) -and ((Get-Content -LiteralPath $settings -Raw) -eq $settingsContent)) ''

  # 2. Existing marker collision is rejected without overwriting.
  $collision = Join-Path $userData 'microsoft-store-qa-marker.existing.txt'
  Set-Content -LiteralPath $collision -Value 'existing collision content' -Encoding UTF8 -NoNewline
  $threw = $false
  try { [void](New-QaMarker -UserDataPath $userData -MarkerName 'microsoft-store-qa-marker.existing.txt') } catch { $threw = $true }
  Add-Fixture 'Existing marker collision fails without overwriting' ($threw -and ((Get-Content -LiteralPath $collision -Raw) -eq 'existing collision content')) "threw=$threw"
  Remove-Item -LiteralPath $collision -Force

  # 3. Interrupted execution: finally-style cleanup removes our marker only.
  $m2 = $null
  $interrupted = $false
  try {
    $m2 = New-QaMarker -UserDataPath $userData
    throw 'simulated interruption after marker creation'
  } catch {
    $interrupted = $true
  } finally {
    [void](Remove-QaMarker $m2)
  }
  Add-Fixture 'Interrupted QA execution cleans up own marker in finally and preserves user data' ($interrupted -and $m2 -and -not (Test-Path -LiteralPath $m2.Path) -and (Test-Path -LiteralPath $legacy) -and (Test-Path -LiteralPath $settings) -and (Test-Path -LiteralPath $userData) -and ((Get-Content -LiteralPath $legacy -Raw) -eq $legacyContent)) "interrupted=$interrupted"
  Add-Fixture 'User-data directory is never deleted' (Test-Path -LiteralPath $userData -PathType Container) "exists=$(Test-Path -LiteralPath $userData)"

  # 4. Path traversal / unsafe marker names are rejected.
  $unsafe = $false
  try { [void](New-QaMarker -UserDataPath $userData -MarkerName '..\escape.txt') } catch { $unsafe = $true }
  Add-Fixture 'Unsafe marker name outside userData is rejected' $unsafe "rejected=$unsafe"
} finally {
  if (Test-Path -LiteralPath $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force }
}
$summary = [ordered]@{ passed = @($results | Where-Object { $_.pass }).Count; failed = @($results | Where-Object { -not $_.pass }).Count; total = $results.Count }
$out = [ordered]@{ schema = 'gytech-qa-marker-safety-tests.v1'; generatedAt = (Get-Date).ToUniversalTime().ToString('o'); summary = $summary; results = $results }
$outPath = Join-Path $root $OutJson; New-Item -ItemType Directory -Force -Path (Split-Path $outPath -Parent) | Out-Null
$out | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $outPath -Encoding UTF8
Write-Host "==== QA MARKER TESTS passed=$($summary.passed) failed=$($summary.failed) total=$($summary.total) ===="
if ($summary.failed -gt 0) { exit 1 }
exit 0
