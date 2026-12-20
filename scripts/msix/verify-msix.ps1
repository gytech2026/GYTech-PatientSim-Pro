#requires -Version 5.1
<#
.SYNOPSIS
  Validates a built Microsoft Store MSIX/AppX package against owner-provided
  Partner Center identity and the v1.0.2 package requirements.
.DESCRIPTION
  Inspects the package zip, manifest, identity, architecture, version, executable,
  application assets, runFullTrust capability, absence of a development signature
  and optional exact SHA-256 binding. Fails closed; never signs, installs or
  publishes the package.
#>
param(
  [Parameter(Mandatory = $true)][string]$PackagePath,
  [string]$Version = '1.0.2.0',
  [string]$Architecture = 'x64',
  [string]$ExpectedExecutable = 'app\GYTech PatientSim Pro.exe',
  [string]$IdentityName = $env:MSSTORE_PACKAGE_IDENTITY_NAME,
  [string]$IdentityPublisher = $env:MSSTORE_PACKAGE_IDENTITY_PUBLISHER,
  [string]$DisplayName = $env:MSSTORE_PACKAGE_DISPLAY_NAME,
  [string]$PublisherDisplayName = $env:MSSTORE_PUBLISHER_DISPLAY_NAME,
  [string]$ExpectedSha256 = '',
  [string]$ReportPath = 'reports\remediation\MSIX_PACKAGE_VALIDATION.json'
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
Set-Location $root
. (Join-Path $PSScriptRoot '..\lib\sha256.ps1')
$expectedPdn = 'GYTech | Digital Services Solutions'
$checks = @()
function Add-Check([string]$name, [bool]$pass, [string]$detail = '') {
  $script:checks += [pscustomobject]@{ name = $name; pass = [bool]$pass; detail = [string]$detail }
  Write-Host ("{0}  {1}  :: {2}" -f $(if ($pass) { 'PASS' } else { 'FAIL' }), $name, $detail)
}
function Find-Entry($zip, [string]$manifestPath) {
  if (-not $manifestPath) { return $null }
  $wanted = ($manifestPath -replace '\\', '/').TrimStart('/')
  foreach ($entry in $zip.Entries) {
    $decoded = ([Uri]::UnescapeDataString($entry.FullName) -replace '\\', '/').TrimStart('/')
    if ($decoded.Equals($wanted, [StringComparison]::OrdinalIgnoreCase)) { return $entry }
  }
  return $null
}
function Get-EntryLength($zip, [string]$manifestPath) {
  $e = Find-Entry $zip $manifestPath
  if (-not $e) { return -1 }
  return [int64]$e.Length
}
function Get-ZipImageDimensions($zip, [string]$manifestPath) {
  $e = Find-Entry $zip $manifestPath
  if (-not $e) { return $null }
  $stream = $e.Open()
  try {
    $image = [System.Drawing.Image]::FromStream($stream)
    try { return @([int]$image.Width, [int]$image.Height) } finally { $image.Dispose() }
  } catch { return $null } finally { $stream.Dispose() }
}

$report = [ordered]@{
  schema = 'gytech-msix-package-validation.v1'
  generatedAt = (Get-Date).ToUniversalTime().ToString('o')
  packagePath = if (Test-Path -LiteralPath $PackagePath) { (Resolve-Path -LiteralPath $PackagePath).Path } else { $PackagePath }
  expected = [ordered]@{ version = $Version; architecture = $Architecture; identityName = $IdentityName; publisher = $IdentityPublisher; displayName = $DisplayName; publisherDisplayName = $PublisherDisplayName; expectedPublisherDisplayName = $expectedPdn; executable = $ExpectedExecutable }
  package = $null; manifest = $null; summary = $null; results = $checks
}
$zip = $null
try {
  $exists = Test-Path -LiteralPath $PackagePath -PathType Leaf
  Add-Check 'Package exists' $exists $PackagePath
  if (-not $exists) { throw 'Package missing' }
  $item = Get-Item -LiteralPath $PackagePath
  Add-Check 'Package is not empty' ($item.Length -gt 0) "bytes=$($item.Length)"
  Add-Check 'Package is an .msix/.appx package file' ($item.Extension -ieq '.msix' -or $item.Extension -ieq '.appx') "extension=$($item.Extension)"
  $sha256 = Get-Sha256Hex -Path $item.FullName
  Add-Check 'SHA-256 computed' ($sha256 -match '^[0-9a-f]{64}$') "sha256=$sha256"
  if ($ExpectedSha256) {
    Add-Check 'SHA-256 matches expected final package digest' ($sha256 -eq $ExpectedSha256.ToLowerInvariant()) "expected=$($ExpectedSha256.ToLowerInvariant()) actual=$sha256"
  } else {
    Add-Check 'Expected SHA-256 supplied for final digest binding' $false 'No -ExpectedSha256 supplied; stage-msix passes the computed digest explicitly.'
  }
  foreach ($pair in @(@('MSIX_PACKAGE_IDENTITY_NAME',$IdentityName), @('MSIX_PACKAGE_IDENTITY_PUBLISHER',$IdentityPublisher), @('MSIX_PACKAGE_DISPLAY_NAME',$DisplayName), @('MSSTORE_PUBLISHER_DISPLAY_NAME',$PublisherDisplayName))) {
    Add-Check "Owner-provided identity variable $($pair[0]) is present" ([bool]$pair[1]) ''
  }
  Add-Check 'Publisher Display Name is the exact owner-approved value' ($PublisherDisplayName -eq $expectedPdn) "expected=$expectedPdn; got=$PublisherDisplayName"
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  Add-Type -AssemblyName System.Drawing
  $zip = [System.IO.Compression.ZipFile]::OpenRead($item.FullName)
  $manifestEntry = Find-Entry $zip 'AppxManifest.xml'
  Add-Check 'AppxManifest.xml is included' ([bool]$manifestEntry) ''
  if (-not $manifestEntry) { throw 'Manifest missing' }
  $reader = New-Object System.IO.StreamReader($manifestEntry.Open())
  try { $manifestXml = $reader.ReadToEnd() } finally { $reader.Dispose() }
  Add-Check 'Package contains the real application asar' ((Get-EntryLength $zip 'app/resources/app.asar') -gt 1048576) "app.asar bytes=$(Get-EntryLength $zip 'app/resources/app.asar')"
  Add-Check 'Expected application executable is included' ((Get-EntryLength $zip $ExpectedExecutable) -gt 1048576) "executable=$ExpectedExecutable bytes=$(Get-EntryLength $zip $ExpectedExecutable)"
  $sigEntry = $zip.Entries | Where-Object { $_.FullName -ieq 'AppxSignature.p7x' } | Select-Object -First 1
  Add-Check 'No development certificate/signature is embedded (unsigned Store-only artifact expected)' (-not $sigEntry) "AppxSignature.p7x present=$([bool]$sigEntry)"
  Add-Check 'Package contains no nested production signing claim' (-not $sigEntry) 'Microsoft Store performs official distribution signing; local artifact must remain unsigned.'

  [xml]$xml = $manifestXml
  $ns = New-Object System.Xml.XmlNamespaceManager($xml.NameTable)
  $ns.AddNamespace('m', 'http://schemas.microsoft.com/appx/manifest/foundation/windows10')
  $ns.AddNamespace('uap', 'http://schemas.microsoft.com/appx/manifest/uap/windows10')
  $ns.AddNamespace('rescap', 'http://schemas.microsoft.com/appx/manifest/foundation/windows10/restrictedcapabilities')
  $identity = $xml.SelectSingleNode('/m:Package/m:Identity', $ns)
  $props = $xml.SelectSingleNode('/m:Package/m:Properties', $ns)
  $app = $xml.SelectSingleNode('/m:Package/m:Applications/m:Application', $ns)
  $visual = $xml.SelectSingleNode('/m:Package/m:Applications/m:Application/uap:VisualElements', $ns)
  $defaultTile = $xml.SelectSingleNode('/m:Package/m:Applications/m:Application/uap:VisualElements/uap:DefaultTile', $ns)
  if (-not $identity -or -not $props -or -not $app -or -not $visual) { Add-Check 'Required manifest nodes exist' $false 'Identity/Properties/Application/VisualElements missing'; throw 'Manifest nodes missing' }
  $report.manifest = [ordered]@{
    identity = [ordered]@{ Name = $identity.GetAttribute('Name'); Publisher = $identity.GetAttribute('Publisher'); Version = $identity.GetAttribute('Version'); ProcessorArchitecture = $identity.GetAttribute('ProcessorArchitecture') }
    properties = [ordered]@{ DisplayName = $props.DisplayName; PublisherDisplayName = $props.PublisherDisplayName; Description = $props.Description; Logo = $props.Logo }
    application = [ordered]@{ Id = $app.GetAttribute('Id'); Executable = $app.GetAttribute('Executable'); EntryPoint = $app.GetAttribute('EntryPoint') }
    visualElements = [ordered]@{ DisplayName = $visual.GetAttribute('DisplayName'); Description = $visual.GetAttribute('Description'); BackgroundColor = $visual.GetAttribute('BackgroundColor'); Square150x150Logo = $visual.GetAttribute('Square150x150Logo'); Square44x44Logo = $visual.GetAttribute('Square44x44Logo'); Wide310x150Logo = if ($defaultTile) { $defaultTile.GetAttribute('Wide310x150Logo') } else { '' } }
  }
  Add-Check 'Manifest Identity.Name matches owner-provided Package Identity Name' ($identity.GetAttribute('Name') -eq $IdentityName) "manifest=$($identity.GetAttribute('Name')); expected=$IdentityName"
  Add-Check 'Manifest Identity.Publisher matches owner-provided Package Identity Publisher' ($identity.GetAttribute('Publisher') -eq $IdentityPublisher) "manifest=$($identity.GetAttribute('Publisher')); expected=$IdentityPublisher"
  Add-Check 'Manifest Identity.Version is exactly 1.0.2.0' ($identity.GetAttribute('Version') -eq $Version) "got=$($identity.GetAttribute('Version')); expected=$Version"
  Add-Check 'Manifest ProcessorArchitecture is x64' ($identity.GetAttribute('ProcessorArchitecture') -eq $Architecture) "got=$($identity.GetAttribute('ProcessorArchitecture')); expected=$Architecture"
  Add-Check 'Manifest Properties.DisplayName matches owner-provided display name' ($props.DisplayName -eq $DisplayName) "manifest=$($props.DisplayName); expected=$DisplayName"
  Add-Check 'Manifest Properties.PublisherDisplayName matches owner Publisher Display Name' ($props.PublisherDisplayName -eq $expectedPdn) "manifest=$($props.PublisherDisplayName); expected=$expectedPdn"
  Add-Check 'Manifest Application Id is App' ($app.GetAttribute('Id') -eq 'App') "got=$($app.GetAttribute('Id'))"
  Add-Check 'Manifest executable path is the expected Electron app executable' ($app.GetAttribute('Executable') -eq $ExpectedExecutable) "got=$($app.GetAttribute('Executable')); expected=$ExpectedExecutable"
  Add-Check 'Manifest EntryPoint is Windows.FullTrustApplication' ($app.GetAttribute('EntryPoint') -eq 'Windows.FullTrustApplication') "got=$($app.GetAttribute('EntryPoint'))"

  $capNodes = @($xml.SelectNodes('/m:Package/m:Capabilities/*', $ns))
  $names = @($capNodes | ForEach-Object { "$($_.LocalName):$($_.GetAttribute('Name'))" })
  Add-Check 'Required runFullTrust restricted capability is declared' ($names -contains 'Capability:runFullTrust') ($names -join ', ')
  Add-Check 'Only runFullTrust capability is declared (no unnecessary capabilities)' ($capNodes.Count -eq 1 -and $names[0] -eq 'Capability:runFullTrust') ($names -join ', ')

  $dep = $xml.SelectSingleNode('/m:Package/m:Dependencies/m:TargetDeviceFamily', $ns)
  Add-Check 'Target device family is Windows.Desktop' ($dep -and $dep.GetAttribute('Name') -eq 'Windows.Desktop') $(if ($dep) { $dep.GetAttribute('Name') } else { 'missing' })

  $assetPaths = New-Object System.Collections.Generic.List[string]
  foreach ($value in @($props.Logo, $visual.Square150x150Logo, $visual.Square44x44Logo, $defaultTile.Wide310x150Logo)) { if ($value -and -not $assetPaths.Contains($value)) { [void]$assetPaths.Add($value) } }
  foreach ($requiredAsset in @('assets\StoreLogo.png', 'assets\Square150x150Logo.png', 'assets\Square44x44Logo.png', 'assets\Wide310x150Logo.png')) {
    Add-Check "Required asset $requiredAsset is included" ((Get-EntryLength $zip $requiredAsset) -gt 0) "bytes=$(Get-EntryLength $zip $requiredAsset)"
  }
  $assetDimensions = [ordered]@{}
  foreach ($dimensionSpec in @(
      @{ path = 'assets\Square150x150Logo.png'; width = 150; height = 150 },
      @{ path = 'assets\Wide310x150Logo.png'; width = 310; height = 150 },
      @{ path = 'assets\StoreLogo.png'; width = 50; height = 50 },
      @{ path = 'assets\Square44x44Logo.png'; width = 44; height = 44 }
    )) {
    $dims = Get-ZipImageDimensions $zip $dimensionSpec.path
    $ok = ($dims -and $dims[0] -eq $dimensionSpec.width -and $dims[1] -eq $dimensionSpec.height)
    $actual = if ($dims) { "$($dims[0])x$($dims[1])" } else { 'missing/unreadable' }
    $assetDimensions[$dimensionSpec.path] = $actual
    Add-Check "Packaged asset $($dimensionSpec.path) is exactly $($dimensionSpec.width) x $($dimensionSpec.height)" $ok "actual=$actual expected=$($dimensionSpec.width)x$($dimensionSpec.height)"
  }
  foreach ($asset in $assetPaths) { Add-Check "Manifest asset reference $asset resolves in package" ((Get-EntryLength $zip $asset) -gt 0) "bytes=$(Get-EntryLength $zip $asset)" }

  $report.package = [ordered]@{
    name = $item.Name; bytes = $item.Length; sha256 = $sha256; extension = $item.Extension
    entryCount = $zip.Entries.Count; hasAppxSignature = [bool]$sigEntry; unsignedStoreOnlyArtifact = (-not $sigEntry)
    appAsarBytes = Get-EntryLength $zip 'app/resources/app.asar'; executableBytes = Get-EntryLength $zip $ExpectedExecutable
    assetDimensions = $assetDimensions
  }
} catch {
  Add-Check 'MSIX validation completed without exception' $false $_.Exception.Message
} finally {
  if ($zip) { try { $zip.Dispose() } catch { } }
}
$summary = [ordered]@{ passed = @($checks | Where-Object { $_.pass }).Count; failed = @($checks | Where-Object { -not $_.pass }).Count; total = $checks.Count }
$report.summary = $summary
$report.results = @($checks)
$outFull = if ([IO.Path]::IsPathRooted($ReportPath)) { $ReportPath } else { Join-Path $root $ReportPath }
New-Item -ItemType Directory -Force -Path (Split-Path $outFull -Parent) | Out-Null
$report | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $outFull -Encoding UTF8
Write-Host "==== MSIX VALIDATION passed=$($summary.passed) failed=$($summary.failed) total=$($summary.total) ===="
if ($summary.failed -gt 0) { exit 1 }
exit 0
