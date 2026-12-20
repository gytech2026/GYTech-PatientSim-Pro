# Authenticode Signature Report — GYTech PatientSim Pro v1.0.2

**Status: FAILED — UNSIGNED. Microsoft Store submission is BLOCKED.**
**Generated:** 2026-12-20 (Asia/Singapore) from the local Windows 11 x64 build.
**Tool:** Windows SDK `signtool.exe` 10.0.26100.0 (x64) and
`Get-AuthenticodeSignature`; machine-readable evidence:
[`SIGNATURE-REPORT.json`](SIGNATURE-REPORT.json).

> Microsoft Store MSI/EXE requirements (official docs, fetched 2026-12-20):
> the installer binary **and all of its Portable Executable (PE) files** must be
> digitally signed with a code-signing certificate that chains to a certificate
> issued by a CA in the Microsoft Trusted Root Program. Self-signed certificates
> are not acceptable. See
> <https://learn.microsoft.com/en-us/windows/apps/publish/publish-your-app/msi/app-package-requirements>
> and
> <https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/publish-first-app>.

## Summary

| Metric | Result |
|---|---|
| Files checked | 10 (2 installer packages + 8 packaged PE files) |
| Valid signature (trusted chain, timestamped, SignTool `/pa /all /v` exit 0) | **1** — `d3dcompiler_47.dll`, Microsoft Corporation (pre-existing Chromium component) |
| `NotSigned` | **9** |
| Invalid / untrusted | 0 |
| Missing | 0 |
| All required files validly signed | **NO** |
| Signing certificate available in CurrentUser/LocalMachine code-signing stores | **None** |
| `CSC_LINK` / `CSC_KEY_PASSWORD` or Azure signing secrets available locally | **None** |

## File-by-file result

| File | Kind | Status | Signer | Timestamp |
|---|---|---|---|---|
| `release/GYTech-PatientSim-Pro-x64-v1.0.2.msi` | Installer (preferred Store package) | **NotSigned** | — | none |
| `release/GYTech-PatientSim-Pro-Setup-v1.0.2.exe` | Installer (NSIS) | **NotSigned** | — | none |
| `release/win-unpacked/GYTech PatientSim Pro.exe` | Application PE | **NotSigned** | — | none |
| `release/win-unpacked/ffmpeg.dll` | Electron runtime PE | **NotSigned** | — | none |
| `release/win-unpacked/libEGL.dll` | Electron runtime PE | **NotSigned** | — | none |
| `release/win-unpacked/libGLESv2.dll` | Electron runtime PE | **NotSigned** | — | none |
| `release/win-unpacked/vk_swiftshader.dll` | Electron runtime PE | **NotSigned** | — | none |
| `release/win-unpacked/vulkan-1.dll` | Electron runtime PE | **NotSigned** | — | none |
| `release/win-unpacked/resources/elevate.exe` | NSIS elevation helper (x86; not in the MSI file table) | **NotSigned** | — | none |
| `release/win-unpacked/d3dcompiler_47.dll` | Microsoft runtime DLL (pre-signed) | **Valid** | `CN=Microsoft Corporation, O=Microsoft Corporation, L=Redmond, S=Washington, C=US` | Present |

The portable ZIP is not an Authenticode-signed format and is not a Store
submission package; its unsigned contents are the same unsigned PE files listed
above. It is staged as a secondary direct-download artifact only.

## MSI vs NSIS PE content

- **MSI (primary):** the File table contains x64 PE files only —
  `GYTech PatientSim Pro.exe` (FileVersion 1.0.2.0), `d3dcompiler_47.dll`,
  `ffmpeg.dll`, `libEGL.dll`, `libGLESv2.dll`, `vk_swiftshader.dll`,
  `vulkan-1.dll`. It does **not** contain `elevate.exe`. MSI Summary Information
  Template = `x64;1033`.
- **NSIS Setup EXE (secondary):** an x86 NSIS bootstrapper that installs the x64
  application and carries an x86 `elevate.exe` helper. It is not offered as the
  Microsoft Store primary package. Signing all packaged PE files is still required
  for this installer if it is ever submitted or distributed as signed.

`electron-builder.yml` was updated to request signing of all packaged `.exe` and
`.dll` files (`signExts`), SHA-256 digest, and an RFC 3161 timestamp
(`http://timestamp.digicert.com`) **when a certificate is supplied**. No
certificate was supplied for this local build, so electron-builder logged
`no code signing certificate configured, signing is skipped` for each file. No
self-signed or fake certificate was created or used.

## Required remediation (owner action)

1. Obtain a code-signing certificate whose chain reaches a CA in the Microsoft
   Trusted Root Program (for example an OV/EV code-signing certificate from a
   commercial CA, or Microsoft Azure Trusted Signing / Artifact Signing if
   eligible). Store submissions must not rely on a self-signed certificate.
2. Store the certificate securely in GitHub Actions secrets, never in the
   repository:
   - `WINDOWS_CSC_LINK` — base64-encoded PFX or secure URL/file path accepted by
     electron-builder `CSC_LINK`;
   - `WINDOWS_CSC_KEY_PASSWORD` — its password.
   Do not paste secret values into logs, reports, issues, or chat.
3. Run the manual **Microsoft Store Windows Release** workflow
   (`.github/workflows/microsoft-store-release.yml`). It refuses to build/store
   without both secrets, signs packaged `.exe`/`.dll` files and the MSI/NSIS
   installers through electron-builder, then runs `scripts/verify-signatures.ps1
   -RequireSigned` and refuses to stage or publish unless every package and PE
   file verifies as `Valid` with SignTool `/pa /all /v`.
4. Re-run signature verification on the signed artifacts and update this report
   with real signer subject, thumbprint, chain status and timestamp. Do not claim
   signed status until `valid == total` and the Store signing gate passes.

## v1.0.1 and immutability

Existing v1.0.1 published assets are also unsigned. They were not modified,
deleted, re-signed, or replaced. v1.0.2, when eventually signed and approved,
must use new versioned URLs; the published v1.0.1 binaries must remain unchanged.
