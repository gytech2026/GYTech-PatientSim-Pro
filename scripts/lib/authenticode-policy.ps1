#requires -Version 5.1
<#
  Pure Authenticode evidence policy used by verify-signatures.ps1 and by
  regression tests. Every required condition is mandatory; timestamped does NOT
  substitute for signerValidAtTimestamp. The policy never inspects a real file,
  which makes individual failure conditions directly testable.
#>

function Test-Sha256Evidence {
  param([AllowNull()][string]$Value)
  return [bool]($Value -and $Value -match '^[0-9a-fA-F]{64}$')
}

function Test-AuthenticodeEntry {
  param([Parameter(Mandatory = $false)]$Entry)
  if ($null -eq $Entry) { return $false }
  $ok = $true
  $ok = $ok -and ($Entry.exists -eq $true)
  $ok = $ok -and ([string]$Entry.status -eq 'Valid')
  $ok = $ok -and ($Entry.signToolVerified -eq $true)
  $ok = $ok -and ($Entry.signToolExitCode -eq 0)
  $ok = $ok -and (Test-Sha256Evidence ([string]$Entry.sha256))
  $ok = $ok -and ($Entry.timestamped -eq $true)
  $ok = $ok -and ($Entry.codeSigningEku -eq $true)
  $ok = $ok -and ($Entry.signerValidAtTimestamp -eq $true)
  return [bool]$ok
}

function Get-AuthenticodeReportSummary {
  param([Parameter(Mandatory = $false)][object[]]$Entries)
  $all = @($Entries)
  $total = $all.Count
  $valid = @($all | Where-Object { Test-AuthenticodeEntry $_ }).Count
  $notSigned = @($all | Where-Object { $_.exists -eq $true -and [string]$_.status -eq 'NotSigned' }).Count
  $invalid = @($all | Where-Object { $_.exists -eq $true -and [string]$_.status -ne 'Valid' -and [string]$_.status -ne 'NotSigned' }).Count
  $missing = @($all | Where-Object { $_.exists -ne $true }).Count
  $timestampedCount = @($all | Where-Object { $_.timestamped -eq $true }).Count
  $ekuCount = @($all | Where-Object { $_.codeSigningEku -eq $true }).Count
  $signerTimestampCount = @($all | Where-Object { $_.signerValidAtTimestamp -eq $true }).Count
  $allTimestamped = ($total -gt 0 -and $timestampedCount -eq $total)
  $allEku = ($total -gt 0 -and $ekuCount -eq $total)
  $allSignerTimestamp = ($total -gt 0 -and $signerTimestampCount -eq $total)
  $validAll = ($total -gt 0 -and $valid -eq $total -and $missing -eq 0)
  return [ordered]@{
    total = $total
    valid = $valid
    notSigned = $notSigned
    invalid = $invalid
    missing = $missing
    timestamped = $timestampedCount
    allTimestamped = $allTimestamped
    codeSigningEku = $ekuCount
    allCodeSigningEku = $allEku
    signerValidAtTimestamp = $signerTimestampCount
    allSignersValidAtTimestamp = $allSignerTimestamp
    allValid = $validAll
    packageSigningStatus = if ($validAll) { 'signed-verified' } else { 'unsigned-or-invalid-or-untimestamped' }
  }
}
