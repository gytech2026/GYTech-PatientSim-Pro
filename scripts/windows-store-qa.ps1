#requires -Version 5.1
<#
.SYNOPSIS
  Exercises the real Windows v1.0.2 installers on this machine.
.DESCRIPTION
  Requires a clean state (no GYTech PatientSim Pro installation present).
  Performs silent MSI fresh install, smoke launch, shortcut/identity checks,
  silent uninstall, user-data preservation, reinstall, MSI 1.0.1 -> 1.0.2 upgrade,
  and silent NSIS Setup EXE install/uninstall. Writes machine-readable results.
  User data is never deleted by this script; only its own marker file is removed.
#>
param(
  [string]$MsiPath = 'release\GYTech-PatientSim-Pro-x64-v1.0.2.msi',
  [string]$ExePath = 'release\GYTech-PatientSim-Pro-Setup-v1.0.2.exe',
  [string]$PreviousMsiPath = '',
  [string]$OutJson = 'reports\microsoft-store\QA_INSTALLER_RESULTS.json',
  [string]$LogDirectory = 'reports\microsoft-store\installer-logs'
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $root
. (Join-Path $PSScriptRoot 'lib\qa-marker.ps1')
function Resolve-File([string]$p) {
  if (-not $p) { return '' }
  return (Resolve-Path -LiteralPath $p).Path
}
$msi = Resolve-File $MsiPath
$exeInstaller = Resolve-File $ExePath
$prevMsi = if ($PreviousMsiPath) { Resolve-File $PreviousMsiPath } else { '' }
$outFull = if ([IO.Path]::IsPathRooted($OutJson)) { $OutJson } else { Join-Path $root $OutJson }
$logDirFull = if ([IO.Path]::IsPathRooted($LogDirectory)) { $LogDirectory } else { Join-Path $root $LogDirectory }
New-Item -ItemType Directory -Force -Path $logDirFull, (Split-Path $outFull -Parent) | Out-Null

$script:results = @()
function Add-Result([string]$name, [bool]$pass, [string]$details) {
  $script:results += [pscustomobject]@{ name = $name; pass = $pass; details = $details }
  Write-Host ("{0}  {1}  :: {2}" -f $(if ($pass) { 'PASS' } else { 'FAIL' }), $name, $details)
}
function Get-GytechApps {
  $paths = @(
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
  )
  return @(Get-ItemProperty -Path $paths -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -eq 'GYTech PatientSim Pro' })
}
function Get-AppsText { return ((Get-GytechApps | ForEach-Object { "$($_.DisplayVersion) [$($_.UninstallString)]" }) -join '; ') }
function Invoke-Msi([string]$action, [string]$package, [string]$logName) {
  $log = Join-Path $logDirFull $logName
  $argLine = "/$action `"$package`" /qn /norestart /l*v `"$log`""
  $p = Start-Process -FilePath 'msiexec.exe' -ArgumentList $argLine -PassThru -Wait
  return $p.ExitCode
}
function Wait-ForApps([bool]$present, [int]$timeoutSeconds = 45) {
  $deadline = (Get-Date).AddSeconds($timeoutSeconds)
  do {
    $count = @(Get-GytechApps).Count
    if (($present -and $count -gt 0) -or ((-not $present) -and $count -eq 0)) { return $true }
    Start-Sleep -Milliseconds 500
  } while ((Get-Date) -lt $deadline)
  return $false
}
function Find-InstalledExe {
  $candidates = @(
    (Join-Path $env:LOCALAPPDATA 'Programs\GYTech PatientSim Pro\GYTech PatientSim Pro.exe'),
    (Join-Path $env:LOCALAPPDATA 'Programs\gytech-patientsim-pro\GYTech PatientSim Pro.exe'),
    (Join-Path $env:ProgramFiles 'GYTech PatientSim Pro\GYTech PatientSim Pro.exe')
  )
  foreach ($c in $candidates) { if (Test-Path -LiteralPath $c) { return $c } }
  $loc = (Get-GytechApps | Select-Object -First 1).InstallLocation
  if ($loc) {
    $c = Join-Path $loc 'GYTech PatientSim Pro.exe'
    if (Test-Path -LiteralPath $c) { return $c }
  }
  return $null
}
function Get-Shortcut([string]$path) {
  if (-not (Test-Path -LiteralPath $path)) { return $null }
  $shell = New-Object -ComObject WScript.Shell
  $link = $shell.CreateShortcut($path)
  return [pscustomobject]@{ path = $path; target = $link.TargetPath }
}
function Test-Shortcuts([string]$exeFile) {
  $desktop = Get-Shortcut (Join-Path ([Environment]::GetFolderPath('Desktop')) 'GYTech PatientSim Pro.lnk')
  $startMenu = Get-Shortcut (Join-Path ([Environment]::GetFolderPath('Programs')) 'GYTech PatientSim Pro.lnk')
  $details = "desktop=$(if ($desktop) { $desktop.target } else { 'missing' }); startMenu=$(if ($startMenu) { $startMenu.target } else { 'missing' })"
  $ok = $desktop -and $startMenu -and ((Resolve-Path $desktop.target).Path -ieq (Resolve-Path $exeFile).Path) -and ((Resolve-Path $startMenu.target).Path -ieq (Resolve-Path $exeFile).Path)
  return @{ ok = [bool]$ok; details = $details }
}
function Invoke-Smoke([string]$exeFile) {
  $output = & node scripts/desktop-smoke.mjs $exeFile 2>&1 | Out-String
  return @{ ok = ($LASTEXITCODE -eq 0 -and $output -match 'Desktop smoke test passed'); details = (($output -split "`r?`n" | Where-Object { $_ -match 'pass|smoke|updateStatus' }) -join ' | ').Trim() }
}
function Test-InstallState([string]$expectedPrefix, [string]$label) {
  $apps = @(Get-GytechApps)
  Add-Result "$label — exactly one Add/Remove Programs entry" ($apps.Count -eq 1) "count=$($apps.Count): $(Get-AppsText)"
  if ($apps.Count -ne 1) { return }
  $app = $apps[0]
  Add-Result "$label — DisplayVersion $expectedPrefix" ($app.DisplayVersion -like "$expectedPrefix*") "DisplayVersion=$($app.DisplayVersion); Publisher=$($app.Publisher); DisplayName=$($app.DisplayName)"
  Add-Result "$label — Publisher is GYTech" ($app.Publisher -eq 'GYTech') "Publisher=$($app.Publisher)"
  $installedExe = Find-InstalledExe
  Add-Result "$label — installed executable exists" ([bool]$installedExe) "exe=$installedExe"
  if ($installedExe) {
    $fv = (Get-Item -LiteralPath $installedExe).VersionInfo.FileVersion
    Add-Result "$label — installed executable FileVersion $expectedPrefix" ($fv -like "$expectedPrefix*") "FileVersion=$fv; ProductVersion=$((Get-Item -LiteralPath $installedExe).VersionInfo.ProductVersion)"
    $sc = Test-Shortcuts $installedExe
    Add-Result "$label — Start Menu and Desktop shortcuts point to the installed EXE" $sc.ok $sc.details
    $smoke = Invoke-Smoke $installedExe
    Add-Result "$label — installed app smoke launch" $smoke.ok $smoke.details
  }
  $services = @(Get-Service -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'gytech|patientSim' -or $_.DisplayName -match 'GYTech|PatientSim' })
  Add-Result "$label — no Windows service installed" ($services.Count -eq 0) "serviceCount=$($services.Count)"
  $runKeys = @()
  foreach ($rk in @('HKCU:\Software\Microsoft\Windows\CurrentVersion\Run','HKLM:\Software\Microsoft\Windows\CurrentVersion\Run')) {
    if (Test-Path $rk) {
      $props = (Get-ItemProperty $rk).PSObject.Properties | Where-Object { $_.Name -notmatch '^PS' }
      $runKeys += @($props | Where-Object { $_.Value -match 'GYTech PatientSim Pro|gytech-patientsim-pro' })
    }
  }
  Add-Result "$label — no automatic startup registration" ($runKeys.Count -eq 0) "runEntries=$($runKeys.Count)"
}
function Test-CleanState([string]$label) {
  $apps = @(Get-GytechApps)
  Add-Result "$label — no install remains in Add/Remove Programs" ($apps.Count -eq 0) "count=$($apps.Count): $(Get-AppsText)"
  $installedExe = Join-Path $env:LOCALAPPDATA 'Programs\GYTech PatientSim Pro\GYTech PatientSim Pro.exe'
  Add-Result "$label — installed executable removed" (-not (Test-Path -LiteralPath $installedExe)) "checked=$installedExe"
  $d = Get-Shortcut (Join-Path ([Environment]::GetFolderPath('Desktop')) 'GYTech PatientSim Pro.lnk')
  $s = Get-Shortcut (Join-Path ([Environment]::GetFolderPath('Programs')) 'GYTech PatientSim Pro.lnk')
  Add-Result "$label — shortcuts removed" (-not $d -and -not $s) "desktopExists=$([bool]$d); startMenuExists=$([bool]$s)"
}

if (@(Get-GytechApps).Count -gt 0) {
  Write-Error "QA requires no existing GYTech PatientSim Pro installation. Found: $(Get-AppsText)"
  exit 2
}
if (-not (Test-Path $msi) -or -not (Test-Path $exeInstaller)) { Write-Error 'Installer path missing.'; exit 2 }

# Seed user data that must survive uninstall/upgrade (never touches real user files).
$userData = Join-Path $env:APPDATA 'GYTech PatientSim Pro'
$qaMarker = $null
try {
# Create a unique, exclusively-created marker. Existing user data and any
# pre-existing marker (including the legacy fixed-name marker) are untouched.
$qaMarker = New-QaMarker -UserDataPath $userData
$marker = $qaMarker.Path
$markerContent = $qaMarker.Content
Add-Result 'User-data marker seeded before installation' ((Get-Content -LiteralPath $marker -Raw).Trim() -eq $markerContent) "marker=$marker"

# 1. Fresh silent MSI install of v1.0.2
$code = Invoke-Msi 'i' $msi '01-msi-fresh-install.log'
Add-Result 'Fresh MSI silent install (/qn) exits 0' ($code -eq 0) "msiexec exit=$code"
[void](Wait-ForApps $true)
Test-InstallState '1.0.2' 'Fresh MSI v1.0.2'
Add-Result 'User-data marker present after MSI install' (Test-Path -LiteralPath $marker) "markerExists=$(Test-Path -LiteralPath $marker)"

# 2. Silent MSI uninstall
$code = Invoke-Msi 'x' $msi '02-msi-uninstall.log'
Add-Result 'MSI silent uninstall (/qn) exits 0' ($code -eq 0) "msiexec exit=$code"
[void](Wait-ForApps $false)
Test-CleanState 'After MSI uninstall'
Add-Result 'User-data marker preserved after MSI uninstall' ((Test-Path -LiteralPath $marker) -and ((Get-Content -LiteralPath $marker -Raw).Trim() -eq $markerContent)) "markerExists=$(Test-Path -LiteralPath $marker)"

# 3. Reinstall after uninstall
$code = Invoke-Msi 'i' $msi '03-msi-reinstall.log'
Add-Result 'MSI silent reinstall exits 0' ($code -eq 0) "msiexec exit=$code"
[void](Wait-ForApps $true)
Test-InstallState '1.0.2' 'Reinstalled MSI v1.0.2'
$code = Invoke-Msi 'x' $msi '04-msi-uninstall-after-reinstall.log'
Add-Result 'MSI silent uninstall after reinstall exits 0' ($code -eq 0) "msiexec exit=$code"
[void](Wait-ForApps $false)

# 4. Upgrade v1.0.1 MSI -> v1.0.2 MSI
if ($prevMsi) {
  $code = Invoke-Msi 'i' $prevMsi '05-msi-1.0.1-install.log'
  Add-Result 'Previous v1.0.1 MSI silent install exits 0' ($code -eq 0) "msiexec exit=$code"
  [void](Wait-ForApps $true)
  Test-InstallState '1.0.1' 'Baseline MSI v1.0.1'
  $code = Invoke-Msi 'i' $msi '06-msi-upgrade-1.0.1-to-1.0.2.log'
  Add-Result 'Upgrade install v1.0.2 over v1.0.1 exits 0' ($code -eq 0) "msiexec exit=$code"
  [void](Wait-ForApps $true)
  Test-InstallState '1.0.2' 'Upgraded MSI v1.0.2'
  Add-Result 'User-data marker preserved across MSI upgrade' ((Test-Path -LiteralPath $marker) -and ((Get-Content -LiteralPath $marker -Raw).Trim() -eq $markerContent)) "markerExists=$(Test-Path -LiteralPath $marker)"
  $code = Invoke-Msi 'x' $msi '07-msi-uninstall-after-upgrade.log'
  Add-Result 'MSI uninstall after upgrade exits 0' ($code -eq 0) "msiexec exit=$code"
  [void](Wait-ForApps $false)
  Test-CleanState 'After upgraded MSI uninstall'
  Add-Result 'User-data marker preserved after upgraded MSI uninstall' ((Test-Path -LiteralPath $marker) -and ((Get-Content -LiteralPath $marker -Raw).Trim() -eq $markerContent)) "markerExists=$(Test-Path -LiteralPath $marker)"
} else {
  Add-Result 'Upgrade test skipped' $false 'No previous MSI path supplied'
}

# 5. NSIS Setup EXE silent install/uninstall (/S)
$p = Start-Process -FilePath $exeInstaller -ArgumentList '/S' -PassThru -Wait
Add-Result 'NSIS Setup EXE silent install (/S) exits 0' ($p.ExitCode -eq 0) "setup exit=$($p.ExitCode)"
[void](Wait-ForApps $true)
Test-InstallState '1.0.2' 'NSIS v1.0.2'
Add-Result 'User-data marker present after NSIS install' ((Test-Path -LiteralPath $marker) -and ((Get-Content -LiteralPath $marker -Raw).Trim() -eq $markerContent)) "markerExists=$(Test-Path -LiteralPath $marker)"
$app = Get-GytechApps | Select-Object -First 1
$uninstaller = $null
if ($app -and $app.UninstallString) {
  if ($app.UninstallString -match '^"([^"]+)"') { $uninstaller = $Matches[1] } else { $uninstaller = ($app.UninstallString -split ' /')[0] }
}
Add-Result 'NSIS uninstaller found from Add/Remove Programs' ([bool]$uninstaller -and (Test-Path -LiteralPath $uninstaller)) "uninstaller=$uninstaller"
if ($uninstaller -and (Test-Path -LiteralPath $uninstaller)) {
  $up = Start-Process -FilePath $uninstaller -ArgumentList '/S','/currentuser' -PassThru -Wait
  $gone = Wait-ForApps $false 60
  Add-Result 'NSIS silent uninstall (/S) removes registration' ($up.ExitCode -eq 0 -and $gone) "uninstaller exit=$($up.ExitCode); gone=$gone"
  Start-Sleep -Seconds 2
  Test-CleanState 'After NSIS uninstall'
  Add-Result 'User-data marker preserved after NSIS uninstall' ((Test-Path -LiteralPath $marker) -and ((Get-Content -LiteralPath $marker -Raw).Trim() -eq $markerContent)) "markerExists=$(Test-Path -LiteralPath $marker)"
}

# Clean up only our unique QA marker file; the user-data directory is preserved.
[void](Remove-QaMarker $qaMarker)
Add-Result 'QA marker file removed; user-data directory left intact' ((Test-Path -LiteralPath $userData) -and -not (Test-Path -LiteralPath $marker)) "userDataDirExists=$(Test-Path -LiteralPath $userData)"

function Sanitize-Text([string]$text) {
  if (-not $text) { return $text }
  $pairs = @(
    @($root, '<repo>'),
    @($env:APPDATA, '%APPDATA%'),
    @($env:LOCALAPPDATA, '%LOCALAPPDATA%'),
    @($env:USERPROFILE, '%USERPROFILE%')
  )
  foreach ($pair in $pairs) { if ($pair[0]) { $text = $text.Replace($pair[0], $pair[1]) } }
  return $text
}
$sanitizedResults = @($script:results | ForEach-Object { [pscustomobject]@{ name = $_.name; pass = $_.pass; details = (Sanitize-Text $_.details) } })
$summary = [ordered]@{
  passed = @($script:results | Where-Object { $_.pass }).Count
  failed = @($script:results | Where-Object { -not $_.pass }).Count
  total = @($script:results).Count
}
$report = [ordered]@{
  schema = 'gytech-patientsim-installer-qa.v1'
  generatedAt = (Get-Date).ToUniversalTime().ToString('o')
  machine = [ordered]@{
    os = (Get-CimInstance Win32_OperatingSystem).Caption
    osVersion = (Get-CimInstance Win32_OperatingSystem).Version
    osBuild = (Get-CimInstance Win32_OperatingSystem).BuildNumber
    architecture = $env:PROCESSOR_ARCHITECTURE
    powershell = $PSVersionTable.PSVersion.ToString()
  }
  installers = [ordered]@{
    msi = (Sanitize-Text $msi)
    exe = (Sanitize-Text $exeInstaller)
    previousMsi = (Sanitize-Text $prevMsi)
  }
  silentParameters = [ordered]@{
    msiInstall = 'msiexec /i "<msi>" /qn /norestart'
    msiUninstall = 'msiexec /x "<msi>" /qn /norestart'
    nsisInstall = '"<Setup.exe>" /S'
    nsisUninstall = '"<Uninstall GYTech PatientSim Pro.exe>" /S'
  }
  summary = $summary
  results = $sanitizedResults
  userDataPreserved = (Test-Path -LiteralPath $userData)
  finalInstalledApps = (Get-AppsText)
  logs = (Sanitize-Text $logDirFull)
}
$report | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $outFull -Encoding UTF8
} finally {
  # Exception-safe cleanup: only our unique marker can be removed here. The
  # helper refuses paths outside userData and never deletes the directory.
  [void](Remove-QaMarker $qaMarker)
}
Write-Host "==== QA SUMMARY passed=$($summary.passed) failed=$($summary.failed) total=$($summary.total) ===="
if ($summary.failed -gt 0) { exit 1 }
exit 0
