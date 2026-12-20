#requires -Version 5.1
<#
  Portable SHA-256 helper using .NET cryptography. Avoids depending on
  Get-FileHash cmdlet auto-loading, which is unavailable in some Windows
  PowerShell/CI module environments.
#>
function Get-Sha256Hex {
  param([Parameter(Mandatory = $true)][string]$Path)
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $stream = [System.IO.File]::OpenRead($Path)
    try { $bytes = $sha.ComputeHash($stream) } finally { $stream.Dispose() }
    return ([BitConverter]::ToString($bytes) -replace '-', '').ToLowerInvariant()
  } finally { $sha.Dispose() }
}
