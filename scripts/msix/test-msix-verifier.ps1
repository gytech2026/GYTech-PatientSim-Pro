#requires -Version 5.1
<#
  Synthetic MSIX verification fixtures. Uses a clearly non-production test
  identity (Name/Publisher/DisplayName labelled TEST FIXTURE) and the owner-
  provided Publisher Display Name value. Never creates, installs or publishes a
  production package.
#>
param([string]$OutJson = 'reports\remediation\MSIX_VERIFIER_TESTS.json')
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
Set-Location $root
. (Join-Path $PSScriptRoot '..\lib\sha256.ps1')
Add-Type -AssemblyName System.Drawing
$verifier = Join-Path $PSScriptRoot 'verify-msix.ps1'
$tempRoot = Join-Path $env:TEMP ("gytech-msix-synthetic-" + [guid]::NewGuid().ToString('N'))
$baseDir = Join-Path $tempRoot 'base'
New-Item -ItemType Directory -Force -Path (Join-Path $baseDir 'assets'), (Join-Path $baseDir 'app\resources') | Out-Null
function New-TestPng([string]$path, [int]$width, [int]$height) {
  $bitmap = New-Object System.Drawing.Bitmap($width, $height)
  try {
    $g = [System.Drawing.Graphics]::FromImage($bitmap)
    try { $g.Clear([System.Drawing.Color]::FromArgb(255, 5, 11, 14)) } finally { $g.Dispose() }
    $bitmap.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
  } finally { $bitmap.Dispose() }
}
New-TestPng (Join-Path $baseDir 'assets\StoreLogo.png') 50 50
New-TestPng (Join-Path $baseDir 'assets\Square44x44Logo.png') 44 44
New-TestPng (Join-Path $baseDir 'assets\Square150x150Logo.png') 150 150
New-TestPng (Join-Path $baseDir 'assets\Wide310x150Logo.png') 310 150
$exe = Join-Path $baseDir 'app\GYTech PatientSim Pro.exe'; $fs = [IO.File]::Open($exe, [IO.FileMode]::Create); $fs.SetLength(1200000); $fs.Dispose()
$asar = Join-Path $baseDir 'app\resources\app.asar'; $fs = [IO.File]::Open($asar, [IO.FileMode]::Create); $fs.SetLength(1200000); $fs.Dispose()
$baseManifest = @'
<?xml version="1.0" encoding="utf-8"?>
<Package xmlns="http://schemas.microsoft.com/appx/manifest/foundation/windows10" xmlns:uap="http://schemas.microsoft.com/appx/manifest/uap/windows10" xmlns:rescap="http://schemas.microsoft.com/appx/manifest/foundation/windows10/restrictedcapabilities" xmlns:desktop="http://schemas.microsoft.com/appx/manifest/desktop/windows10">
  <Identity Name="TestFixture.PatientSimPro" Publisher="CN=Test Fixture Only" Version="1.0.2.0" ProcessorArchitecture="x64" />
  <Properties><DisplayName>GYTech PatientSim Pro TEST FIXTURE</DisplayName><PublisherDisplayName>GYTech | Digital Services Solutions</PublisherDisplayName><Logo>assets\StoreLogo.png</Logo></Properties>
  <Dependencies><TargetDeviceFamily Name="Windows.Desktop" MinVersion="10.0.14316.0" MaxVersionTested="10.0.14316.0" /></Dependencies>
  <Capabilities><rescap:Capability Name="runFullTrust" /></Capabilities>
  <Applications><Application Id="App" Executable="app\GYTech PatientSim Pro.exe" EntryPoint="Windows.FullTrustApplication"><uap:VisualElements DisplayName="GYTech PatientSim Pro TEST FIXTURE" Description="GYTech PatientSim Pro TEST FIXTURE" BackgroundColor="#464646" Square150x150Logo="assets\Square150x150Logo.png" Square44x44Logo="assets\Square44x44Logo.png"><uap:DefaultTile Wide310x150Logo="assets\Wide310x150Logo.png" /></uap:VisualElements></Application></Applications>
</Package>
'@
$fixtureIdentity = @{ Name = 'TestFixture.PatientSimPro'; Publisher = 'CN=Test Fixture Only'; DisplayName = 'GYTech PatientSim Pro TEST FIXTURE'; PublisherDisplayName = 'GYTech | Digital Services Solutions' }
$results = @()
function Add-Fixture([string]$name, [bool]$pass, [string]$detail) { $script:results += [pscustomobject]@{ name = $name; pass = $pass; detail = $detail }; Write-Host ("{0}  {1}  :: {2}" -f $(if ($pass) { 'PASS' } else { 'FAIL' }), $name, $detail) }
function Invoke-Verifier([string]$package, [string]$identityName = $fixtureIdentity.Name, [string]$identityPublisher = $fixtureIdentity.Publisher, [string]$displayName = $fixtureIdentity.DisplayName, [string]$pdn = $fixtureIdentity.PublisherDisplayName, [string]$sha = '') {
  $rp = Join-Path $tempRoot ("report-" + [guid]::NewGuid().ToString('N') + '.json')
  $args = @('-NoProfile','-ExecutionPolicy','Bypass','-File',$verifier,'-PackagePath',$package,'-Version','1.0.2.0','-Architecture','x64','-IdentityName',$identityName,'-IdentityPublisher',$identityPublisher,'-DisplayName',$displayName,'-PublisherDisplayName',$pdn,'-ReportPath',$rp)
  if ($sha) { $args += @('-ExpectedSha256', $sha) }
  $out = & powershell @args 2>&1 | Out-String
  return @{ exit = $LASTEXITCODE; text = $out; report = $rp }
}
function New-Variant([string]$manifest, [scriptblock]$mutateFiles = $null) {
  $vdir = Join-Path $tempRoot ("variant-" + [guid]::NewGuid().ToString('N'))
  Copy-Item -LiteralPath $baseDir -Destination $vdir -Recurse -Force
  Set-Content -LiteralPath (Join-Path $vdir 'AppxManifest.xml') -Value $manifest -Encoding utf8
  if ($mutateFiles) { & $mutateFiles $vdir }
  $zip = "$vdir.msix"; Add-Type -AssemblyName System.IO.Compression.FileSystem
  [IO.Compression.ZipFile]::CreateFromDirectory($vdir, $zip, [IO.Compression.CompressionLevel]::NoCompression, $false)
  return $zip
}
try {
  $validZip = New-Variant $baseManifest
  $sha = Get-Sha256Hex -Path $validZip
  $r = Invoke-Verifier $validZip -sha $sha
  Add-Fixture 'Baseline synthetic MSIX fixture passes all validation checks' ($r.exit -eq 0) "exit=$($r.exit)"

  $r = Invoke-Verifier (Join-Path $tempRoot 'missing.msix')
  Add-Fixture 'Missing package fails' ($r.exit -ne 0) "exit=$($r.exit)"

  $empty = Join-Path $tempRoot 'empty.msix'; [IO.File]::WriteAllBytes($empty, [byte[]]@())
  $r = Invoke-Verifier $empty -sha (Get-Sha256Hex -Path $empty)
  Add-Fixture 'Empty package fails' ($r.exit -ne 0) "exit=$($r.exit)"

  $wrongExt = Join-Path $tempRoot 'wrong.zip'; Copy-Item -LiteralPath $validZip -Destination $wrongExt
  $r = Invoke-Verifier $wrongExt -sha $sha
  Add-Fixture 'Wrong package extension fails' ($r.exit -ne 0) "exit=$($r.exit)"

  $cases = @(
    @{ name = 'Wrong manifest version fails'; manifest = $baseManifest.Replace('Version="1.0.2.0"','Version="1.0.1.0"'); files = $null },
    @{ name = 'Wrong architecture fails'; manifest = $baseManifest.Replace('ProcessorArchitecture="x64"','ProcessorArchitecture="x86"'); files = $null },
    @{ name = 'Identity Name mismatch fails'; manifest = $baseManifest.Replace('Name="TestFixture.PatientSimPro"','Name="Wrong.Identity"'); files = $null },
    @{ name = 'Identity Publisher mismatch fails'; manifest = $baseManifest.Replace('Publisher="CN=Test Fixture Only"','Publisher="CN=Wrong Publisher"'); files = $null },
    @{ name = 'Reserved display name mismatch fails'; manifest = $baseManifest.Replace('<DisplayName>GYTech PatientSim Pro TEST FIXTURE</DisplayName>','<DisplayName>Wrong Display Name</DisplayName>'); files = $null },
    @{ name = 'Publisher Display Name mismatch fails'; manifest = $baseManifest.Replace('<PublisherDisplayName>GYTech | Digital Services Solutions</PublisherDisplayName>','<PublisherDisplayName>Wrong Publisher Display Name</PublisherDisplayName>'); files = $null },
    @{ name = 'Missing runFullTrust capability fails'; manifest = $baseManifest.Replace('<Capabilities><rescap:Capability Name="runFullTrust" /></Capabilities>','<Capabilities />'); files = $null },
    @{ name = 'Extra unnecessary capability fails'; manifest = $baseManifest.Replace('<Capabilities><rescap:Capability Name="runFullTrust" /></Capabilities>','<Capabilities><rescap:Capability Name="runFullTrust" /><Capability Name="internetClient" /></Capabilities>'); files = $null },
    @{ name = 'Wrong EntryPoint fails'; manifest = $baseManifest.Replace('EntryPoint="Windows.FullTrustApplication"','EntryPoint="Windows.FullTrustApplicationOther"'); files = $null },
    @{ name = 'Wrong executable path fails'; manifest = $baseManifest.Replace('Executable="app\GYTech PatientSim Pro.exe"','Executable="app\Wrong.exe"'); files = $null },
    @{ name = 'Missing executable file fails'; manifest = $baseManifest; files = { param($d) Remove-Item -LiteralPath (Join-Path $d 'app\GYTech PatientSim Pro.exe') -Force } },
    @{ name = 'Wrong Square150x150Logo dimensions (300x300) fail'; manifest = $baseManifest; files = { param($d) New-TestPng (Join-Path $d 'assets\Square150x150Logo.png') 300 300 } },
    @{ name = 'Wrong Wide310x150Logo dimensions (620x300) fail'; manifest = $baseManifest; files = { param($d) New-TestPng (Join-Path $d 'assets\Wide310x150Logo.png') 620 300 } },
    @{ name = 'Wrong StoreLogo dimensions fail'; manifest = $baseManifest; files = { param($d) New-TestPng (Join-Path $d 'assets\StoreLogo.png') 51 51 } },
    @{ name = 'Wrong Square44x44Logo dimensions fail'; manifest = $baseManifest; files = { param($d) New-TestPng (Join-Path $d 'assets\Square44x44Logo.png') 45 45 } },
    @{ name = 'Missing required logo asset fails'; manifest = $baseManifest; files = { param($d) Remove-Item -LiteralPath (Join-Path $d 'assets\StoreLogo.png') -Force } },
    @{ name = 'Present AppxSignature.p7x development signature fails' ; manifest = $baseManifest; files = { param($d) Set-Content -LiteralPath (Join-Path $d 'AppxSignature.p7x') -Value 'DEV-SIGNATURE-FIXTURE' -Encoding ascii } }
  )
  foreach ($c in $cases) {
    $zipPath = New-Variant $c.manifest $c.files
    $caseSha = Get-Sha256Hex -Path $zipPath
    $rr = Invoke-Verifier $zipPath -sha $caseSha
    Add-Fixture $c.name ($rr.exit -ne 0) "exit=$($rr.exit)"
  }
  $r = Invoke-Verifier $validZip -sha ('0' * 64)
  Add-Fixture 'SHA-256 mismatch fails' ($r.exit -ne 0) "exit=$($r.exit)"
  $r = Invoke-Verifier $validZip
  Add-Fixture 'Missing expected SHA-256 fails final digest binding' ($r.exit -ne 0) "exit=$($r.exit)"
  $r = Invoke-Verifier $validZip -pdn 'GYTech MSIX Test Fixture (NOT FOR DISTRIBUTION)' -sha $sha
  Add-Fixture 'Non-owner Publisher Display Name is rejected even with matching manifest' ($r.exit -ne 0) "exit=$($r.exit)"
} finally {
  if (Test-Path -LiteralPath $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force }
}
$summary = [ordered]@{ passed = @($results | Where-Object { $_.pass }).Count; failed = @($results | Where-Object { -not $_.pass }).Count; total = $results.Count }
$out = [ordered]@{ schema = 'gytech-msix-verifier-tests.v1'; generatedAt = (Get-Date).ToUniversalTime().ToString('o'); testIdentity = 'TEST FIXTURE ONLY — not a production package'; summary = $summary; results = $results }
$outPath = Join-Path $root $OutJson; New-Item -ItemType Directory -Force -Path (Split-Path $outPath -Parent) | Out-Null
$out | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $outPath -Encoding UTF8
Write-Host "==== MSIX VERIFIER TESTS passed=$($summary.passed) failed=$($summary.failed) total=$($summary.total) ===="
if ($summary.failed -gt 0) { exit 1 }
exit 0
