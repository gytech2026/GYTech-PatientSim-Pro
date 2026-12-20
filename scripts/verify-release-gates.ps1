#requires -Version 5.1
<#
.SYNOPSIS
  Fail-closed pre-publish gate for the manual Microsoft Store workflow.
.DESCRIPTION
  Verifies the checked-out tag (unless -SkipTagCheck is supplied for isolated
  fixture tests), manifest commit, manifest signing status, all manifest artifact
  hashes and SHA256SUMS.txt hashes. It never signs, publishes, creates tags or
  modifies artifacts. -SkipTagCheck is for local fixture tests only and is never
  used by the workflow.
#>
param(
  [string]$Version = '',
  [string]$DistPath = 'dist',
  [string]$TagName = '',
  [string]$ExpectedCommit = '',
  [switch]$SkipTagCheck
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $root
function Fail([string]$message) {
  Write-Error $message
  exit 1
}
if (-not $Version) { $Version = (Get-Content (Join-Path $root 'package.json') -Raw | ConvertFrom-Json).version }
if (-not $TagName) { $TagName = "v$Version" }
$head = if ($ExpectedCommit) { $ExpectedCommit } else { (& git rev-parse HEAD 2>$null).Trim() }
if (-not $head) { Fail 'Unable to resolve expected commit.' }

if (-not $SkipTagCheck) {
  $previousErrorAction = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  $tagCommit = (& git rev-list -n 1 $TagName 2>$null)
  $tagExit = $LASTEXITCODE
  $ErrorActionPreference = $previousErrorAction
  if ($tagExit -ne 0 -or -not $tagCommit) { Fail "Tag $TagName does not exist. This workflow never creates tags; owner must create the tag only after signing approval." }
  if ($tagCommit.Trim() -ne $head) { Fail "Tag $TagName points to $($tagCommit.Trim()), not the checked-out commit $head." }
}

if (-not (Test-Path -LiteralPath $DistPath)) { Fail "Distribution path not found: $DistPath" }
$manifests = @(Get-ChildItem -LiteralPath $DistPath -Recurse -Filter BUILD-MANIFEST.json -ErrorAction SilentlyContinue)
if ($manifests.Count -ne 1) { Fail "Expected exactly one BUILD-MANIFEST.json under $DistPath; found $($manifests.Count)." }
$dir = $manifests[0].Directory.FullName
$manifest = Get-Content -LiteralPath $manifests[0].FullName -Raw | ConvertFrom-Json
if ($manifest.application.version -ne $Version) { Fail "Manifest version $($manifest.application.version) does not match expected $Version." }
if ($manifest.commit -ne $head) { Fail "Manifest commit $($manifest.commit) does not match checked-out commit $head." }

if (-not (Test-Path -LiteralPath (Join-Path $dir 'SHA256SUMS.txt'))) { Fail 'SHA256SUMS.txt is missing from staged artifacts.' }
$sums = @(Get-Content -LiteralPath (Join-Path $dir 'SHA256SUMS.txt') | Where-Object { $_.Trim() -ne '' })
if ($sums.Count -eq 0) { Fail 'SHA256SUMS.txt is empty.' }
foreach ($line in $sums) {
  if ($line -notmatch '^([0-9a-f]{64})  (.+)$') { Fail "Malformed SHA256SUMS.txt line: $line" }
  $expectedHash = $Matches[1]
  $fileName = $Matches[2]
  $filePath = Join-Path $dir $fileName
  if (-not (Test-Path -LiteralPath $filePath)) { Fail "SHA256SUMS.txt references missing file: $fileName" }
  $actualHash = (Get-FileHash -LiteralPath $filePath -Algorithm SHA256).Hash.ToLowerInvariant()
  if ($actualHash -ne $expectedHash) { Fail "SHA-256 mismatch in SHA256SUMS.txt for $fileName." }
}
$artifactNames = @()
foreach ($artifact in $manifest.artifacts) {
  $filePath = Join-Path $dir $artifact.name
  if (-not (Test-Path -LiteralPath $filePath)) { Fail "Manifest references missing artifact $($artifact.name)." }
  $actualHash = (Get-FileHash -LiteralPath $filePath -Algorithm SHA256).Hash.ToLowerInvariant()
  if ($actualHash -ne $artifact.sha256) { Fail "Manifest SHA-256 mismatch for $($artifact.name)." }
  $actualSize = (Get-Item -LiteralPath $filePath).Length
  if ([int64]$actualSize -ne [int64]$artifact.bytes) { Fail "Manifest size mismatch for $($artifact.name)." }
  $artifactNames += $artifact.name
}
if ($artifactNames -notcontains "GYTech-PatientSim-Pro-x64-v$Version.msi") { Fail 'Preferred Store MSI is missing from the manifest.' }
if ($artifactNames -notcontains "GYTech-PatientSim-Pro-Setup-v$Version.exe") { Fail 'NSIS Setup EXE is missing from the manifest.' }
if (-not $manifest.signing.verified -or -not $manifest.microsoftStore.submissionReady) {
  Fail 'Manifest does not confirm trusted Authenticode signing. Refusing to publish unsigned or unverified artifacts.'
}
Write-Host "Release gates passed: tag $TagName, commit $head, version $Version, manifest hashes and SHA256SUMS verified, trusted signing confirmed."
exit 0
