#requires -Version 5.1
<#
  Installs the Microsoft Store Developer CLI from the official microsoft/msstore-cli
  GitHub release zip, pinned to an exact version and SHA-256. Never uses Store
  winget/UI or prints credentials. Adds the tool directory to PATH/GITHUB_PATH.
#>
param(
  [string]$Version = '0.4.5',
  [string]$ExpectedSha256 = 'a47aac4fc8e48ea7a46d9ac6e99988a881000eb9750ecdc9632b90cd05389060',
  [string]$Destination = ''
)
$ErrorActionPreference = 'Stop'
if ($Version -ne '0.4.5' -or $ExpectedSha256 -ne 'a47aac4fc8e48ea7a46d9ac6e99988a881000eb9750ecdc9632b90cd05389060') {
  Write-Error 'install-msstore.ps1 is pinned to msstore 0.4.5 (official win-x64 zip digest a47aac...5060). Update the pin and digest together after review.'
  exit 1
}
if (-not $Destination) {
  $base = if ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } else { $env:TEMP }
  $Destination = Join-Path $base "msstore-cli\$Version"
}
$exe = Join-Path $Destination 'msstore.exe'
if (-not (Test-Path -LiteralPath $exe)) {
  New-Item -ItemType Directory -Force -Path $Destination | Out-Null
  $zip = Join-Path $Destination "MSStoreCLI-win-x64-$Version.zip"
  $url = "https://github.com/microsoft/msstore-cli/releases/download/v$Version/MSStoreCLI-win-x64.zip"
  Write-Host "Downloading official Microsoft Store Developer CLI v$Version from $url"
  Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing -TimeoutSec 240
  $actual = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant()
  if ($actual -ne $ExpectedSha256) { Write-Error "msstore CLI zip SHA-256 mismatch: expected $ExpectedSha256, got $actual"; exit 1 }
  Expand-Archive -LiteralPath $zip -DestinationPath $Destination -Force
  Remove-Item -LiteralPath $zip -Force
}
$env:PATH = "$Destination;$env:PATH"
if ($env:GITHUB_PATH) { $Destination | Out-File -FilePath $env:GITHUB_PATH -Encoding utf8 -Append }
$ver = & $exe --version 2>&1 | Select-Object -First 1
Write-Host "Microsoft Store Developer CLI ready: $ver at $Destination"
