#requires -Version 5.1
<#
.SYNOPSIS
  Builds the Microsoft Store MSIX for GYTech PatientSim Pro v1.0.2 using the
  official Microsoft Store Developer CLI (msstore) Electron integration.
.DESCRIPTION
  Flow: fail-closed identity check -> msstore reconfigure (GitHub secrets) ->
  msstore init (actual Partner Center identity) -> project identity consistency
  check -> msstore package --arch x64 -> stage/checksum -> verify-msix.
  Never calls msstore publish/submission commands. Restores package.json and
  package-lock.json after packaging so build metadata changes are ephemeral.
#>
param(
  [string]$MsStorePath = '',
  [string]$ExpectedManifestVersion = '1.0.2.0'
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
Set-Location $root
if ($MsStorePath) { $env:PATH = (Split-Path $MsStorePath -Parent) + ';' + $env:PATH }
$msstore = if ($MsStorePath) { $MsStorePath } else { (Get-Command msstore.exe -ErrorAction SilentlyContinue).Source }
if (-not $msstore) { Write-Error 'msstore.exe not found. Run scripts/msix/install-msstore.ps1 first.'; exit 1 }

Write-Host 'Step 1/7: validate owner-provided MSIX identity variables (fail closed)'
& node scripts/msix/validate-msix-identity.mjs
if ($LASTEXITCODE -ne 0) { exit 1 }

Write-Host 'Step 2/7: verify .NET 9 Desktop Runtime and MSIX tooling prerequisites'
$runtime = (& dotnet --list-runtimes 2>&1 | Select-String -Pattern '^Microsoft\.WindowsDesktop\.App 9\.' | Select-Object -First 1)
if (-not $runtime) { Write-Error '.NET 9 Desktop Runtime (Microsoft.WindowsDesktop.App 9.x) is required to run msstore. Install it before packaging.'; exit 1 }
$cliVersion = (& $msstore --version 2>&1 | Select-Object -First 1)
Write-Host "msstore version: $cliVersion"

$secretNames = @('MSSTORE_TENANT_ID','MSSTORE_SELLER_ID','MSSTORE_CLIENT_ID','MSSTORE_CLIENT_SECRET')
foreach ($name in $secretNames) {
  if ([string]::IsNullOrWhiteSpace([Environment]::GetEnvironmentVariable($name))) {
    Write-Error "Partner Center automation secret $name is missing. Owner must configure tenant/seller/client id + encrypted client secret. Refusing to package without authenticated Partner Center identity retrieval."
    exit 1
  }
}
$secretValues = @($secretNames | ForEach-Object { [Environment]::GetEnvironmentVariable($_) })
function Protect-Text([string]$text) {
  foreach ($secret in $secretValues) { if ($secret) { $text = $text.Replace($secret, '<redacted>') } }
  return $text
}
function Invoke-MsStore([string[]]$arguments) {
  $ErrorActionPreference = 'Continue'
  $out = & $msstore @arguments 2>&1 | Out-String
  $code = $LASTEXITCODE
  $ErrorActionPreference = 'Stop'
  $safe = Protect-Text $out
  if ($safe.Trim()) { Write-Host (($safe -split "`r?`n" | Where-Object { $_.Trim() } | Select-Object -Last 15) -join "`n") }
  if ($code -ne 0) { throw "msstore $($arguments[0]) failed with exit code $code. Review sanitized output above." }
}

$pkgPath = Join-Path $root 'package.json'
$lockPath = Join-Path $root 'package-lock.json'
$origPackage = [IO.File]::ReadAllText($pkgPath)
$origLock = if (Test-Path -LiteralPath $lockPath) { [IO.File]::ReadAllText($lockPath) } else { $null }
$existingAppxAssets = @()
$appxAssetDir = Join-Path $root 'build\appx'
if (Test-Path -LiteralPath $appxAssetDir) { $existingAppxAssets = @(Get-ChildItem -LiteralPath $appxAssetDir -File -Recurse | ForEach-Object { $_.FullName }) }
$started = Get-Date
try {
  Write-Host 'Step 3/7: configure msstore Partner Center automation credentials (values not printed)'
  Invoke-MsStore @('reconfigure','--tenantId',$env:MSSTORE_TENANT_ID,'--sellerId',$env:MSSTORE_SELLER_ID,'--clientId',$env:MSSTORE_CLIENT_ID,'--clientSecret',$env:MSSTORE_CLIENT_SECRET)

  Write-Host 'Step 4/7: msstore init against the owner Product ID (writes actual Partner Center identity to package.json)'
  Invoke-MsStore @('init', $root, '--appId', $env:MSSTORE_PRODUCT_ID, '--publisherDisplayName', $env:MSSTORE_PUBLISHER_DISPLAY_NAME)

  Write-Host 'Step 5/7: verify msstore-written package.json identity exactly matches owner variables'
  & node scripts/msix/validate-msstore-project.mjs
  if ($LASTEXITCODE -ne 0) { throw 'msstore init identity does not match owner variables.' }

  Write-Host 'Step 6/7: msstore package (Electron/electron-builder AppX, x64; unsigned Store-only build)'
  Invoke-MsStore @('package', $root, '--arch','x64')

  $candidates = @()
  foreach ($outDir in @('dist','release')) {
    $dir = Join-Path $root $outDir
    if (Test-Path -LiteralPath $dir) {
    # Windows PowerShell 5.1 ignores -Include when combined with -LiteralPath,
    # which can select unrelated build files (for example builder-debug.yml).
    # Filter the extension explicitly after enumerating files.
    $candidates += @(Get-ChildItem -LiteralPath $dir -Recurse -File -ErrorAction SilentlyContinue | Where-Object { ($_.Extension -ieq '.appx' -or $_.Extension -ieq '.msix') -and $_.LastWriteTime -ge $started.AddMinutes(-5) })
    }
  }
  $candidates = @($candidates | Sort-Object LastWriteTime -Descending)
  if ($candidates.Count -eq 0) { throw 'msstore package completed but no .appx/.msix output was found under dist/ or release/.' }
  $builtPackage = $candidates[0].FullName
  Write-Host "Built package: $builtPackage ($($candidates[0].Length) bytes)"

  Write-Host 'Step 7/7: stage with exact SHA-256, validate manifest/identity/assets/digest'
  $stageOut = & node scripts/msix/stage-msix.mjs $builtPackage 2>&1 | Out-String
  Write-Host $stageOut.Trim()
  if ($LASTEXITCODE -ne 0) { throw 'MSIX staging failed.' }
  $staged = ([regex]::Match($stageOut, 'STAGED=(.+)')).Groups[1].Value.Trim()
  $digest = ([regex]::Match($stageOut, 'SHA256=([0-9a-f]{64})')).Groups[1].Value.TrimStart().TrimEnd()
  if (-not $staged -or -not $digest) { throw 'Could not parse staging output.' }
  & powershell -NoProfile -ExecutionPolicy Bypass -File scripts/msix/verify-msix.ps1 -PackagePath $staged -Version $ExpectedManifestVersion -Architecture x64 -ExpectedSha256 $digest
  if ($LASTEXITCODE -ne 0) { throw 'MSIX package validation failed.' }
  Write-Host "MSIX_BUILD_OK package=$staged sha256=$digest"
} finally {
  # Packaging identity/version metadata written by msstore init is ephemeral;
  # restore tracked source files so CI/local tree is not left mutated.
  try { [IO.File]::WriteAllText($pkgPath, $origPackage, (New-Object Text.UTF8Encoding($false))) } catch { Write-Warning "Could not restore package.json: $($_.Exception.Message)" }
  if ($null -ne $origLock) { try { [IO.File]::WriteAllText($lockPath, $origLock, (New-Object Text.UTF8Encoding($false))) } catch { Write-Warning "Could not restore package-lock.json: $($_.Exception.Message)" } }
  if (Test-Path -LiteralPath $appxAssetDir) {
    foreach ($file in @(Get-ChildItem -LiteralPath $appxAssetDir -File -Recurse -ErrorAction SilentlyContinue)) {
      if ($existingAppxAssets -notcontains $file.FullName) { try { Remove-Item -LiteralPath $file.FullName -Force } catch { } }
    }
    if ($existingAppxAssets.Count -eq 0) { try { Remove-Item -LiteralPath $appxAssetDir -Recurse -Force -ErrorAction SilentlyContinue } catch { } }
  }
}
