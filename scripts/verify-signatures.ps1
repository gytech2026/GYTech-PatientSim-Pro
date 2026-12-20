#requires -Version 5.1
<#
.SYNOPSIS
  Verifies Authenticode signatures for the Windows Store release packages and
  every PE file in the packaged application.
.DESCRIPTION
  Produces reports/microsoft-store/SIGNATURE-REPORT.json. Exit code is 1 only
  when -RequireSigned is supplied and any required file is not validly signed.
  Unsigned local builds are reported truthfully as unsigned.
#>
param(
  [string]$Version = ((Get-Content (Join-Path $PSScriptRoot '..\package.json') -Raw | ConvertFrom-Json).version),
  [string]$ReleaseDirectory = 'release',
  [string]$ReportPath = 'reports/microsoft-store/SIGNATURE-REPORT.json',
  [switch]$RequireSigned
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $root

function Resolve-SignTool {
  $cmd = Get-Command signtool.exe -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  $kits = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\bin'
  if (Test-Path $kits) {
    $candidate = Get-ChildItem $kits -Recurse -Filter signtool.exe -ErrorAction SilentlyContinue |
      Where-Object { $_.FullName -match '\\x64\\' } |
      Sort-Object FullName -Descending |
      Select-Object -First 1
    if ($candidate) { return $candidate.FullName }
  }
  return $null
}

$signTool = Resolve-SignTool
$packages = @(
  (Join-Path $ReleaseDirectory "GYTech-PatientSim-Pro-x64-v$Version.msi"),
  (Join-Path $ReleaseDirectory "GYTech-PatientSim-Pro-Setup-v$Version.exe")
)
$peFiles = @()
$unpacked = Join-Path $ReleaseDirectory 'win-unpacked'
$unpackedFull = ''
if (Test-Path $unpacked) {
  $unpackedFull = (Resolve-Path $unpacked).Path.TrimEnd('\')
  $peFiles = @(Get-ChildItem $unpacked -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { $_.Extension -ieq '.exe' -or $_.Extension -ieq '.dll' } |
    ForEach-Object { $_.FullName })
}

$entries = @()
foreach ($path in @($packages + $peFiles)) {
  $fullPath = [System.IO.Path]::GetFullPath($path)
  $isPackagedPe = $unpackedFull -ne '' -and $fullPath.StartsWith($unpackedFull + '\', [System.StringComparison]::OrdinalIgnoreCase)
  $displayPath = if ($fullPath.StartsWith($root + '\', [System.StringComparison]::OrdinalIgnoreCase)) {
    $fullPath.Substring($root.Length + 1).Replace('\', '/')
  } else { $fullPath.Replace('\', '/') }
  if (-not (Test-Path -LiteralPath $path)) {
    $entries += [pscustomobject]@{
      path = $displayPath
      kind = if ($isPackagedPe) { 'pe' } else { 'installer' }
      exists = $false
      status = 'Missing'
      statusMessage = 'File not found'
      signerSubject = $null
      signerThumbprint = $null
      signerNotAfter = $null
      timestamped = $false
      signToolVerified = $false
      signToolExitCode = $null
      signToolOutputTail = ''
    }
    continue
  }
  $sig = Get-AuthenticodeSignature -LiteralPath $path
  $signer = $sig.SignerCertificate
  $sha256 = (Get-FileHash -LiteralPath $fullPath -Algorithm SHA256).Hash.ToLowerInvariant()
  $signToolExit = $null
  $signToolTail = ''
  if ($signTool) {
    $previousErrorAction = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $verifyOut = & $signTool verify /pa /all /v $path 2>&1 | Out-String
    $signToolExit = $LASTEXITCODE
    $ErrorActionPreference = $previousErrorAction
    $lines = @($verifyOut -split "`r?`n" | Where-Object { $_.Trim() -ne '' })
    $signToolTail = (($lines | Select-Object -Last 6) -join "`n")
  }
  $entries += [pscustomobject]@{
    path = $displayPath
    kind = if ($isPackagedPe) { 'pe' } else { 'installer' }
    exists = $true
    sha256 = $sha256
    status = [string]$sig.Status
    statusMessage = [string]$sig.StatusMessage
    signerSubject = if ($signer) { [string]$signer.Subject } else { $null }
    signerThumbprint = if ($signer) { [string]$signer.Thumbprint } else { $null }
    signerNotAfter = if ($signer) { $signer.NotAfter.ToString('o') } else { $null }
    timestamped = [bool]($sig.TimeStamperCertificate)
    signToolVerified = ($signToolExit -eq 0)
    signToolExitCode = $signToolExit
    signToolOutputTail = $signToolTail
  }
}

$total = @($entries).Count
$valid = @($entries | Where-Object { $_.status -eq 'Valid' -and $_.signToolVerified -and $_.timestamped }).Count
$notSigned = @($entries | Where-Object { $_.status -eq 'NotSigned' }).Count
$invalid = @($entries | Where-Object { $_.exists -and $_.status -ne 'Valid' -and $_.status -ne 'NotSigned' }).Count
$missing = @($entries | Where-Object { -not $_.exists }).Count
$timestampedCount = @($entries | Where-Object { $_.timestamped }).Count
$allTimestamped = ($total -gt 0 -and $timestampedCount -eq $total)
$verified = ($total -gt 0 -and $valid -eq $total)

$report = [ordered]@{
  schema = 'gytech-patientsim-authenticode-report.v1'
  generatedAt = (Get-Date).ToUniversalTime().ToString('o')
  version = $Version
  architecture = 'x64'
  signtool = $signTool
  packagesChecked = @($entries | Where-Object { $_.kind -eq 'installer' } | ForEach-Object { $_.path })
  summary = [ordered]@{
    total = $total
    valid = $valid
    notSigned = $notSigned
    invalid = $invalid
    missing = $missing
    timestamped = $timestampedCount
    allTimestamped = $allTimestamped
    allValid = $verified
    packageSigningStatus = if ($verified -and $allTimestamped) { 'signed-verified' } else { 'unsigned-or-invalid-or-untimestamped' }
  }
  verificationPolicy = 'Each installer package and packaged PE must have Status=Valid, SignTool /pa /all /v exit 0, a trusted chain, and a verified timestamp. Electron-builder is configured to request SHA-256 and an RFC 3161 timestamp (http://timestamp.digicert.com) when signing.'
  entries = $entries
}
$outFull = if ([System.IO.Path]::IsPathRooted($ReportPath)) { $ReportPath } else { Join-Path $root $ReportPath }
New-Item -ItemType Directory -Force -Path (Split-Path $outFull -Parent) | Out-Null
$report | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $outFull -Encoding UTF8

Write-Host "Authenticode verification (v$Version): total=$total valid=$valid notSigned=$notSigned invalid=$invalid missing=$missing"
Write-Host "SignTool: $signTool"
foreach ($e in $entries) {
  Write-Host ("{0,-12} {1,-10} timestamped={2,-5} {3}" -f $e.status, $e.kind, $e.timestamped, $e.path)
}
Write-Host "Report: $outFull"

if ($RequireSigned -and -not $verified) {
  Write-Error "Release is NOT validly signed for Microsoft Store submission."
  exit 1
}
exit 0
