#requires -Version 5.1
<#
.SYNOPSIS
  Early fail-closed check that signing secrets are configured.
.DESCRIPTION
  Checks presence only (never prints values). Presence is not proof of a valid
  certificate: the real certificate chain/EKU/timestamp checks run after signing
  in scripts/verify-signatures.ps1 -RequireSigned.
#>
$ErrorActionPreference = 'Stop'
$linkValue = [string]$env:CSC_LINK
$passwordValue = [string]$env:CSC_KEY_PASSWORD
if ([string]::IsNullOrWhiteSpace($linkValue) -or [string]::IsNullOrWhiteSpace($passwordValue)) {
  Write-Error "WINDOWS_CSC_LINK / WINDOWS_CSC_KEY_PASSWORD are not configured. Microsoft Store MSI/EXE submissions require the installer and all PE files to be signed by a certificate chaining to a CA in the Microsoft Trusted Root Program. Refusing to continue unsigned."
  exit 1
}
Write-Host "Signing secrets are present (values not printed). Certificate validity, chain trust, code-signing EKU, signature and timestamp are verified after signing; presence alone is not accepted as proof."
exit 0
