#requires -Version 5.1
<#
  Runs Windows App Certification Kit (WACK) appcert.exe against a staged MSIX.
  WACK requires an elevated process; this script fails closed when unavailable.
  Does not install, sign or publish the package.
#>
param(
  [Parameter(Mandatory = $true)][string]$PackagePath,
  [string]$ReportPath = 'reports\remediation\WACK_REPORT.xml',
  [string]$OutJson = 'reports\remediation\WACK_RESULT.json'
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
Set-Location $root
function Write-Result([string]$status, [string]$detail, [int]$exitCode = 1) {
  $out = [ordered]@{
    schema = 'gytech-msix-wack-result.v1'; generatedAt = (Get-Date).ToUniversalTime().ToString('o')
    status = $status; detail = $detail; packagePath = $PackagePath; reportPath = $ReportPath; exitCode = $exitCode
  }
  $p = if ([IO.Path]::IsPathRooted($OutJson)) { $OutJson } else { Join-Path $root $OutJson }
  New-Item -ItemType Directory -Force -Path (Split-Path $p -Parent) | Out-Null
  $out | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $p -Encoding UTF8
}
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
$isAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
  Write-Host 'ERROR: Windows App Certification Kit requires an elevated (Administrator) process. WACK was NOT executed locally; run this script in an elevated terminal or a GitHub Windows runner.'
  Write-Result 'NOT EXECUTED' 'BLOCKED — appcert.exe requires Administrator; current process is not elevated.' 2
  exit 2
}
$pkg = if ([IO.Path]::IsPathRooted($PackagePath)) { $PackagePath } else { Join-Path $root $PackagePath }
if (-not (Test-Path -LiteralPath $pkg -PathType Leaf)) { Write-Host "ERROR: Package not found: $pkg"; Write-Result 'FAIL' "Package not found: $pkg" 1; exit 1 }
$kits = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\App Certification Kit'
$appcert = Get-ChildItem -LiteralPath $kits -Filter 'appcert.exe' -File -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $appcert) {
  $found = Get-ChildItem 'C:\Program Files (x86)\Windows Kits' -Recurse -Filter 'appcert.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
  $appcert = $found
}
if (-not $appcert) { Write-Host 'ERROR: appcert.exe (Windows App Certification Kit) not found.'; Write-Result 'NOT EXECUTED' 'BLOCKED — appcert.exe not found.' 1; exit 1 }
$reportFull = if ([IO.Path]::IsPathRooted($ReportPath)) { $ReportPath } else { Join-Path $root $ReportPath }
New-Item -ItemType Directory -Force -Path (Split-Path $reportFull -Parent) | Out-Null
if (Test-Path -LiteralPath $reportFull) { Remove-Item -LiteralPath $reportFull -Force }
Write-Host "Running WACK: $($appcert.FullName) test -appxpackagepath `"$pkg`" -reportoutputpath `"$reportFull`""
& $appcert.FullName reset | Out-Host
$ErrorActionPreference = 'Continue'
& $appcert.FullName test -appxpackagepath $pkg -reportoutputpath $reportFull 2>&1 | Out-Host
$code = $LASTEXITCODE
$ErrorActionPreference = 'Stop'
if ($code -ne 0) { Write-Host "ERROR: WACK appcert.exe exited $code."; Write-Result 'FAIL' "appcert.exe non-zero exit code=$code" $code; exit $code }
if (-not (Test-Path -LiteralPath $reportFull)) { Write-Host 'ERROR: WACK exited 0 but no report file was produced.'; Write-Result 'FAIL' 'WACK report missing.' 1; exit 1 }
Write-Host "WACK completed. Report: $reportFull"
Write-Result 'PASS' 'appcert.exe completed exit 0; inspect WACK XML report for detailed results. Report exists.' 0
exit 0
