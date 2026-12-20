#requires -Version 5.1
<#
.SYNOPSIS
  Failure-closed tests for the manual Microsoft Store release workflow gates.
.DESCRIPTION
  Uses only temporary copies of the locally staged unsigned artifacts under the
  OS temp directory. Never signs, publishes, creates tags, or modifies the real
  dist/release directories. Tests missing-secret handling, missing-tag handling,
  manifest commit mismatch, SHA-256 mismatch, unsigned signature gate and
  unsigned staging gate. Values used for the presence-only secret test are dummy
  strings and are never printed or persisted.
#>
param(
  [string]$OutJson = 'reports\remediation\WORKFLOW_GATE_TESTS.json'
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $root
$head = (& git rev-parse HEAD).Trim()
$distRoot = Join-Path $root 'dist\microsoft-store\v1.0.2'
if (-not (Test-Path -LiteralPath (Join-Path $distRoot 'BUILD-MANIFEST.json'))) { Write-Error 'Stage the unsigned artifacts first (node scripts/stage-microsoft-store.mjs).'; exit 2 }
$tempRoot = Join-Path $env:TEMP ("gytech-gate-fixtures-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null
$results = @()
function Add-GateResult([string]$name, [bool]$pass, [string]$detail) {
  $script:results += [pscustomobject]@{ name = $name; pass = $pass; detail = $detail }
  Write-Host ("{0}  {1}  :: {2}" -f $(if ($pass) { 'PASS' } else { 'FAIL' }), $name, $detail)
}
function New-Fixture([string]$label) {
  $dst = Join-Path $tempRoot $label
  Copy-Item -LiteralPath $distRoot -Destination $dst -Recurse -Force
  $manifestPath = Join-Path $dst 'BUILD-MANIFEST.json'
  $m = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
  $m.commit = $head
  $m.sourceDirty = $false
  $m | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $manifestPath -Encoding UTF8
  return $dst
}
function Invoke-Capture([string]$commandLine) {
  $out = cmd /c "$commandLine 2>&1"
  return @{ exit = $LASTEXITCODE; text = ($out -join "`n") }
}
try {
  # 1. Missing-secret presence gate (fail closed).
  $env:CSC_LINK = ''
  $env:CSC_KEY_PASSWORD = ''
  $r = Invoke-Capture 'powershell -NoProfile -ExecutionPolicy Bypass -File scripts\assert-signing-secrets.ps1'
  Add-GateResult 'Missing signing secrets are rejected before build' ($r.exit -ne 0 -and $r.text -match 'not configured') "exit=$($r.exit)"
  # Presence-only check with dummy values (not a certificate and never used to sign).
  $env:CSC_LINK = 'dummy-presence-test'
  $env:CSC_KEY_PASSWORD = 'dummy-presence-test'
  $r = Invoke-Capture 'powershell -NoProfile -ExecutionPolicy Bypass -File scripts\assert-signing-secrets.ps1'
  Add-GateResult 'Secret presence check passes for non-empty env (presence only; not proof of certificate)' ($r.exit -eq 0 -and $r.text -notmatch 'dummy-presence-test') "exit=$($r.exit); valuesNotPrinted=$($r.text -notmatch 'dummy-presence-test')"
  $env:CSC_LINK = ''
  $env:CSC_KEY_PASSWORD = ''

  # 2. Unsigned verification/staging rejection.
  $r = Invoke-Capture 'powershell -NoProfile -ExecutionPolicy Bypass -File scripts\verify-signatures.ps1 -RequireSigned'
  Add-GateResult 'verify-signatures -RequireSigned rejects unsigned artifacts' ($r.exit -ne 0) "exit=$($r.exit)"
  $r = Invoke-Capture 'node scripts\stage-microsoft-store.mjs --require-signed'
  Add-GateResult 'stage-microsoft-store --require-signed rejects unsigned artifacts' ($r.exit -ne 0 -and $r.text -match 'Refusing to stage') "exit=$($r.exit)"

  # 3. Missing-tag handling (no tag is created).
  $r = Invoke-Capture 'powershell -NoProfile -ExecutionPolicy Bypass -File scripts\verify-release-gates.ps1 -TagName v0.0.0-no-such-tag -DistPath dist'
  Add-GateResult 'Release gate rejects a missing tag (no tag created)' ($r.exit -ne 0 -and $r.text -match 'does not exist') "exit=$($r.exit)"

  # 4. Manifest commit mismatch.
  $f = New-Fixture 'commit-mismatch'
  $mp = Join-Path $f 'BUILD-MANIFEST.json'
  $m = Get-Content -LiteralPath $mp -Raw | ConvertFrom-Json
  $m.commit = '0000000000000000000000000000000000000000'
  $m | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $mp -Encoding UTF8
  $r = Invoke-Capture "powershell -NoProfile -ExecutionPolicy Bypass -File scripts\verify-release-gates.ps1 -SkipTagCheck -DistPath `"$f`""
  Add-GateResult 'Release gate rejects manifest commit mismatch' ($r.exit -ne 0 -and $r.text -match 'does not match checked-out commit') "exit=$($r.exit)"

  # 5. SHA256SUMS mismatch.
  $f = New-Fixture 'sha-mismatch'
  $sp = Join-Path $f 'SHA256SUMS.txt'
  $lines = @(Get-Content -LiteralPath $sp)
  $lines[0] = ('0' * 64) + $lines[0].Substring(64)
  $lines | Set-Content -LiteralPath $sp -Encoding UTF8
  $r = Invoke-Capture "powershell -NoProfile -ExecutionPolicy Bypass -File scripts\verify-release-gates.ps1 -SkipTagCheck -DistPath `"$f`""
  Add-GateResult 'Release gate rejects SHA256SUMS mismatch' ($r.exit -ne 0 -and $r.text -match 'SHA-256 mismatch in SHA256SUMS') "exit=$($r.exit)"

  # 6. Manifest artifact hash mismatch.
  $f = New-Fixture 'manifest-hash-mismatch'
  $mp = Join-Path $f 'BUILD-MANIFEST.json'
  $m = Get-Content -LiteralPath $mp -Raw | ConvertFrom-Json
  $m.artifacts[0].sha256 = '0' * 64
  $m | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $mp -Encoding UTF8
  $r = Invoke-Capture "powershell -NoProfile -ExecutionPolicy Bypass -File scripts\verify-release-gates.ps1 -SkipTagCheck -DistPath `"$f`""
  Add-GateResult 'Release gate rejects manifest artifact hash mismatch' ($r.exit -ne 0 -and $r.text -match 'Manifest SHA-256 mismatch') "exit=$($r.exit)"

  # 7. Unsigned manifest must not pass the publish gate even when hashes and commit match.
  $f = New-Fixture 'unsigned-gate'
  $r = Invoke-Capture "powershell -NoProfile -ExecutionPolicy Bypass -File scripts\verify-release-gates.ps1 -SkipTagCheck -DistPath `"$f`""
  Add-GateResult 'Publish gate rejects a hash-consistent but unsigned manifest' ($r.exit -ne 0 -and $r.text -match 'does not confirm trusted Authenticode signing') "exit=$($r.exit)"
} finally {
  $env:CSC_LINK = ''
  $env:CSC_KEY_PASSWORD = ''
  if (Test-Path -LiteralPath $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force }
}
$summary = [ordered]@{ passed = @($results | Where-Object { $_.pass }).Count; failed = @($results | Where-Object { -not $_.pass }).Count; total = $results.Count }
$out = [ordered]@{ schema = 'gytech-workflow-gate-tests.v1'; generatedAt = (Get-Date).ToUniversalTime().ToString('o'); commit = $head; summary = $summary; results = $results }
$outPath = Join-Path $root $OutJson
New-Item -ItemType Directory -Force -Path (Split-Path $outPath -Parent) | Out-Null
$out | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $outPath -Encoding UTF8
Write-Host "==== GATE TESTS passed=$($summary.passed) failed=$($summary.failed) total=$($summary.total) ===="
if ($summary.failed -gt 0) { exit 1 }
exit 0
