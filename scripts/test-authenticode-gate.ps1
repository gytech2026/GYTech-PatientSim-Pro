#requires -Version 5.1
<#
  Regression fixtures for every individual Authenticode policy condition.
  Pure policy helper only: no certificates, no signing, no bypass.
#>
param([string]$OutJson = 'reports\remediation\AUTHENTICODE_GATE_TESTS.json')
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $root
. (Join-Path $PSScriptRoot 'lib\authenticode-policy.ps1')
function New-ValidFixture([string]$Name = 'fixture.exe') {
  return [pscustomobject]@{
    path = $Name; exists = $true; sha256 = ('a' * 64); status = 'Valid'; signToolVerified = $true; signToolExitCode = 0
    timestamped = $true; codeSigningEku = $true; signerValidAtTimestamp = $true; signerCurrentlyValid = $false
  }
}
$results = @()
function Add-Fixture([string]$name, [bool]$pass, [string]$detail) {
  $script:results += [pscustomobject]@{ name = $name; pass = $pass; detail = $detail }
  Write-Host ("{0}  {1}  :: {2}" -f $(if ($pass) { 'PASS' } else { 'FAIL' }), $name, $detail)
}
$base = New-ValidFixture
Add-Fixture 'Baseline fixture satisfies all mandatory conditions' (Test-AuthenticodeEntry $base) 'timestamped+EKU+signerAtTimestamp+SignTool+SHA256+Valid'
$e = New-ValidFixture; $e.exists = $false
Add-Fixture 'Missing required file fails' (-not (Test-AuthenticodeEntry $e)) 'exists=false'
$e = New-ValidFixture; $e.status = 'HashMismatch'
Add-Fixture 'Status not Valid fails' (-not (Test-AuthenticodeEntry $e)) 'status=HashMismatch'
$e = New-ValidFixture; $e.status = 'NotSigned'
Add-Fixture 'Status NotSigned fails' (-not (Test-AuthenticodeEntry $e)) 'status=NotSigned'
$e = New-ValidFixture; $e.signToolVerified = $false
Add-Fixture 'SignTool verification false fails' (-not (Test-AuthenticodeEntry $e)) 'signToolVerified=false'
$e = New-ValidFixture; $e.signToolExitCode = 1
Add-Fixture 'SignTool non-zero exit code fails' (-not (Test-AuthenticodeEntry $e)) 'signToolExitCode=1'
$e = New-ValidFixture; $e.sha256 = ''
Add-Fixture 'Missing/empty SHA-256 fails' (-not (Test-AuthenticodeEntry $e)) 'sha256 empty'
$e = New-ValidFixture; $e.sha256 = 'not-a-sha'
Add-Fixture 'Malformed SHA-256 fails' (-not (Test-AuthenticodeEntry $e)) 'sha256 malformed'
$e = New-ValidFixture; $e.timestamped = $false
Add-Fixture 'No verified timestamp fails' (-not (Test-AuthenticodeEntry $e)) 'timestamped=false'
$e = New-ValidFixture; $e.codeSigningEku = $false
Add-Fixture 'No code-signing EKU fails' (-not (Test-AuthenticodeEntry $e)) 'codeSigningEku=false'
$e = New-ValidFixture; $e.timestamped = $true; $e.signerValidAtTimestamp = $false
Add-Fixture 'Timestamped=true cannot substitute for signerValidAtTimestamp=false' (-not (Test-AuthenticodeEntry $e)) 'timestamped=true signerValidAtTimestamp=false'
$second = New-ValidFixture 'second.dll'
$second.signerValidAtTimestamp = $false
$oneBad = @($base, $second)
$summaryBad = Get-AuthenticodeReportSummary -Entries $oneBad
Add-Fixture 'Aggregate allValid fails if any one entry fails any condition' (-not $summaryBad.allValid -and $summaryBad.valid -eq 1 -and $summaryBad.total -eq 2 -and $summaryBad.signerValidAtTimestamp -eq 1) "valid=$($summaryBad.valid)/$($summaryBad.total) allValid=$($summaryBad.allValid)"
$summaryEmpty = Get-AuthenticodeReportSummary -Entries @()
Add-Fixture 'Empty file set cannot pass allValid' (-not $summaryEmpty.allValid) "total=$($summaryEmpty.total)"
$summaryAll = Get-AuthenticodeReportSummary -Entries @($base, (New-ValidFixture 'second-valid.dll'))
Add-Fixture 'Two fully valid fixtures produce allValid=true' ($summaryAll.allValid -and $summaryAll.valid -eq 2 -and $summaryAll.allSignersValidAtTimestamp) "valid=$($summaryAll.valid)/$($summaryAll.total)"
$summary = [ordered]@{ passed = @($results | Where-Object { $_.pass }).Count; failed = @($results | Where-Object { -not $_.pass }).Count; total = $results.Count }
$out = [ordered]@{ schema = 'gytech-authenticode-gate-tests.v1'; generatedAt = (Get-Date).ToUniversalTime().ToString('o'); summary = $summary; results = $results }
$outPath = Join-Path $root $OutJson; New-Item -ItemType Directory -Force -Path (Split-Path $outPath -Parent) | Out-Null
$out | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $outPath -Encoding UTF8
Write-Host "==== AUTHENTICODE GATE TESTS passed=$($summary.passed) failed=$($summary.failed) total=$($summary.total) ===="
if ($summary.failed -gt 0) { exit 1 }
exit 0
