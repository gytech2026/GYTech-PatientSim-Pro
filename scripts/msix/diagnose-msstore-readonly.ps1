#requires -Version 5.1
<#
  TEMPORARY READ-ONLY DIAGNOSTIC for the msstore init failure investigation.
  Runs only reconfigure-independent read commands; no publish, submission,
  update, delete, or upload command. Prints only sanitized output.
#>
$ErrorActionPreference = 'Continue'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
Set-Location $root
$msstore = (Get-Command msstore.exe -ErrorAction SilentlyContinue).Source
if (-not $msstore) { Write-Host 'msstore.exe not found'; exit 1 }
$secretValues = @($env:MSSTORE_TENANT_ID,$env:MSSTORE_SELLER_ID,$env:MSSTORE_CLIENT_ID,$env:MSSTORE_CLIENT_SECRET | Where-Object { $_ })
function Protect([string]$text) {
  if (-not $text) { return '' }
  foreach ($secret in $secretValues) { if ($secret) { $text = $text.Replace($secret, '<redacted-env-value>') } }
  $text = [regex]::Replace($text, 'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+', '<redacted-jwt>')
  $text = [regex]::Replace($text, '(?i)(Bearer\s+)[A-Za-z0-9._~+/=-]{12,}', '$1<redacted>')
  $text = [regex]::Replace($text, '(?i)(access_token|refresh_token|id_token|client_secret|clientSecret|authorization)\s*[=:]\s*[^\s,;"}]+', '$1=<redacted>')
  return $text
}
$report = [ordered]@{ schema = 'gytech-msstore-readonly-diagnostics.v1'; generatedAt = (Get-Date).ToUniversalTime().ToString('o'); commands = @() }
function Run-Diag([string]$label, [string[]]$arguments) {
  Write-Host "=== DIAGNOSTIC: $label ==="
  $out = & $msstore @arguments 2>&1 | Out-String
  $code = $LASTEXITCODE
  $safe = Protect $out
  $lines = @($safe -split "`r?`n" | Where-Object { $_.Trim() -ne '' })
  foreach ($line in $lines) { Write-Host $line }
  Write-Host "=== DIAGNOSTIC_EXIT: $label exit=$code lines=$($lines.Count) ==="
  $script:report.commands += [ordered]@{ label = $label; exitCode = $code; lineCount = $lines.Count; sanitizedOutput = $safe }
}
Run-Diag 'version' @('--version')
Run-Diag 'apps list' @('apps','list')
Run-Diag 'apps get 9NQHGDWGPKBX' @('apps','get','9NQHGDWGPKBX')
Run-Diag 'apps list -v' @('apps','list','-v')
Run-Diag 'apps get 9NQHGDWGPKBX -v' @('apps','get','9NQHGDWGPKBX','-v')
Run-Diag 'init --help' @('init','--help')
$outPath = Join-Path $root 'reports\remediation\MSSTORE_READONLY_DIAGNOSTICS.json'
New-Item -ItemType Directory -Force -Path (Split-Path $outPath -Parent) | Out-Null
$report | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $outPath -Encoding UTF8
Write-Host '=== DIAGNOSTIC_COMPLETE: read-only commands finished; no build or submission attempted ==='
exit 0
