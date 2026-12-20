#requires -Version 5.1
<#
  QA marker lifecycle helpers. The helper never deletes the user-data directory
  and never overwrites an existing file. Each run creates a unique marker file
  with FileMode.CreateNew. Callers are responsible for removing only the marker
  they created; cleanup is idempotent and safe to call from finally.
#>

function New-QaMarker {
  param(
    [Parameter(Mandatory = $true)][string]$UserDataPath,
    [string]$MarkerName = ''
  )
  if (-not $MarkerName) {
    $MarkerName = "microsoft-store-qa-marker.$([guid]::NewGuid().ToString('N')).txt"
  }
  if ($MarkerName -notmatch '^microsoft-store-qa-marker\.[A-Za-z0-9-]+\.txt$') {
    throw "Refusing unsafe QA marker name: $MarkerName"
  }
  if (-not (Test-Path -LiteralPath $UserDataPath -PathType Container)) {
    New-Item -ItemType Directory -Force -Path $UserDataPath | Out-Null
  }
  $markerPath = Join-Path $UserDataPath $MarkerName
  $fullUserData = [IO.Path]::GetFullPath($UserDataPath).TrimEnd('\') + '\'
  $fullMarker = [IO.Path]::GetFullPath($markerPath)
  if (-not $fullMarker.StartsWith($fullUserData, [StringComparison]::OrdinalIgnoreCase)) {
    throw "Refusing QA marker outside userData: $fullMarker"
  }
  $content = "Microsoft Store QA user-data marker $((Get-Date).ToUniversalTime().ToString('o'))"
  $created = $false
  try {
    $stream = [IO.File]::Open($fullMarker, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
    $created = $true
    $writer = New-Object IO.StreamWriter($stream, (New-Object Text.UTF8Encoding($false)))
    try { $writer.Write($content) } finally { $writer.Dispose(); $stream.Dispose() }
  } catch {
    if ($created) { try { Remove-Item -LiteralPath $fullMarker -Force -ErrorAction SilentlyContinue } catch { } }
    throw
  }
  return [pscustomobject]@{ Path = $fullMarker; Name = $MarkerName; Content = $content; UserDataPath = [IO.Path]::GetFullPath($UserDataPath) }
}

function Remove-QaMarker {
  param([Parameter(Mandatory = $true)]$Marker)
  if (-not $Marker -or -not $Marker.Path) { return $false }
  try {
    $fullMarker = [IO.Path]::GetFullPath([string]$Marker.Path)
    $fullUserData = [IO.Path]::GetFullPath([string]$Marker.UserDataPath).TrimEnd('\') + '\'
    if (-not $fullMarker.StartsWith($fullUserData, [StringComparison]::OrdinalIgnoreCase)) { return $false }
    if (Test-Path -LiteralPath $fullMarker -PathType Leaf) {
      Remove-Item -LiteralPath $fullMarker -Force
      return $true
    }
  } catch { }
  return $false
}
