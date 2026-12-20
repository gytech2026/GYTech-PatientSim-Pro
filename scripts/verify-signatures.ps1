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
. (Join-Path $PSScriptRoot 'lib\authenticode-policy.ps1')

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
      signerNotBefore = $null
      signerNotAfter = $null
      signatureType = 'Missing'
      signerCertificateSource = $null
      timestamped = $false
      codeSigningEku = $false
      signerCurrentlyValid = $false
      signerValidAtTimestamp = $false
      timestampTime = $null
      signToolVerified = $false
      signToolExitCode = $null
      signToolOutputTail = ''
    }
    continue
  }
  $sig = Get-AuthenticodeSignature -LiteralPath $path
  # Prefer the embedded Authenticode signer certificate. For some Microsoft OS
  # binaries Get-AuthenticodeSignature returns a catalog signer instead, which
  # can be a different certificate/timestamp chain than SignTool verifies for
  # the embedded signature. Using the embedded certificate keeps the validity
  # window check tied to the same signer that SignTool verified.
  $signer = $sig.SignerCertificate
  $signerCertificateSource = if ($signer) { 'Get-AuthenticodeSignature' } else { $null }
  if ($sig.Status -ne 'NotSigned') {
    try {
      $embeddedCertificate = [System.Security.Cryptography.X509Certificates.X509Certificate]::CreateFromSignedFile($path)
      if ($embeddedCertificate) {
        $signer = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($embeddedCertificate)
        $signerCertificateSource = 'Embedded Authenticode certificate'
      }
    } catch {
      # Keep the PowerShell signer as a fallback; the strict policy will still
      # require a valid timestamp window and EKU before the entry can pass.
    }
  }
  $sha256 = (Get-FileHash -LiteralPath $fullPath -Algorithm SHA256).Hash.ToLowerInvariant()
  $signToolExit = $null
  $signToolTail = ''
  $verifyOut = ''
  if ($signTool) {
    $previousErrorAction = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $verifyOut = & $signTool verify /pa /all /v $path 2>&1 | Out-String
    $signToolExit = $LASTEXITCODE
    $ErrorActionPreference = $previousErrorAction
    $lines = @($verifyOut -split "`r?`n" | Where-Object { $_.Trim() -ne '' })
    $signToolTail = (($lines | Select-Object -Last 6) -join "`n")
  }
  $now = Get-Date
  $signerCurrentlyValid = $false
  $signerValidAtTimestamp = $false
  $codeSigningEku = $false
  $timestampTime = $null
  if ($signer) {
    $signerCurrentlyValid = ($signer.NotBefore -le $now -and $signer.NotAfter -ge $now)
    foreach ($extension in $signer.Extensions) {
      if ($extension.Oid.Value -eq '2.5.29.37') {
        $ekuText = $extension.Format($false)
        if ($ekuText -match '1\.3\.6\.1\.5\.5\.7\.3\.3|Code Signing') { $codeSigningEku = $true }
      }
    }
    $stampMatch = [regex]::Match($verifyOut, 'signature is timestamped:\s*([^\r\n]+)', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    if ($stampMatch.Success) {
      try {
        $timestampTime = [datetime]::ParseExact(
          $stampMatch.Groups[1].Value.Trim(),
          'ddd MMM d HH:mm:ss yyyy',
          [Globalization.CultureInfo]::GetCultureInfo('en-US')
        )
        $signerValidAtTimestamp = ($timestampTime -ge $signer.NotBefore -and $timestampTime -le $signer.NotAfter)
      } catch {
        $timestampTime = $null
      }
    }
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
    signerNotBefore = if ($signer) { $signer.NotBefore.ToString('o') } else { $null }
    signerNotAfter = if ($signer) { $signer.NotAfter.ToString('o') } else { $null }
    signatureType = [string]$sig.SignatureType
    signerCertificateSource = $signerCertificateSource
    timestamped = [bool]($sig.TimeStamperCertificate)
    codeSigningEku = $codeSigningEku
    signerCurrentlyValid = $signerCurrentlyValid
    signerValidAtTimestamp = $signerValidAtTimestamp
    timestampTime = if ($timestampTime) { $timestampTime.ToString('o') } else { $null }
    signToolVerified = ($signToolExit -eq 0)
    signToolExitCode = $signToolExit
    signToolOutputTail = $signToolTail
  }
}

$summary = Get-AuthenticodeReportSummary -Entries $entries
$total = $summary.total
$valid = $summary.valid
$notSigned = $summary.notSigned
$invalid = $summary.invalid
$missing = $summary.missing
$verified = $summary.allValid

$report = [ordered]@{
  schema = 'gytech-patientsim-authenticode-report.v1'
  generatedAt = (Get-Date).ToUniversalTime().ToString('o')
  version = $Version
  architecture = 'x64'
  signtool = $signTool
  packagesChecked = @($entries | Where-Object { $_.kind -eq 'installer' } | ForEach-Object { $_.path })
  summary = $summary
  verificationPolicy = 'ALL required conditions are mandatory for every installer and packaged PE (and no required file may be missing): exists=true; Status=Valid (trusted chain); SignTool /pa /all /v exit 0/signToolVerified; non-empty 64-hex SHA-256 evidence; verified timestamp (timestamped); code-signing EKU 1.3.6.1.5.5.7.3.3; signerValidAtTimestamp=true (embedded signer certificate NotBefore <= verified timestamp <= NotAfter). timestamped=true never substitutes for signerValidAtTimestamp=true. allValid fails if any entry or condition fails. Electron-builder is configured to request SHA-256 and an RFC 3161 timestamp (http://timestamp.digicert.com) when signing.'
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
