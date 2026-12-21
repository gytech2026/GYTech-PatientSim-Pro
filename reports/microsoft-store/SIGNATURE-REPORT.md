# Authenticode Signature Report — GYTech PatientSim Pro v1.0.2

> **Historical pre-release signing snapshot — status superseded.** Current status:
> v1.0.2 is **published stable on GitHub Releases**; its GitHub installers remain
> unsigned. The Microsoft Store listing is **live and available now** at <https://apps.microsoft.com/detail/9NQHGDWGPKBX>. See
> [`POST_RELEASE_STATUS_UPDATE.md`](../remediation/POST_RELEASE_STATUS_UPDATE.md).

**Status: FAILED — UNSIGNED. Microsoft Store submission is BLOCKED.**
**Generated:** 2026-12-20 (Asia/Singapore) from the local Windows 11 x64 Electron 45.8.2 build.
**Tool:** Windows SDK `signtool.exe` 10.0.26100.0 (x64) and
`Get-AuthenticodeSignature`; machine-readable evidence:
[`SIGNATURE-REPORT.json`](SIGNATURE-REPORT.json).

> Microsoft Store MSI/EXE requirements: the installer binary **and all of its
> Portable Executable (PE) files** must be digitally signed with a code-signing
> certificate that chains to a certificate issued by a CA in the Microsoft
> Trusted Root Program. Self-signed certificates are not acceptable.

## Summary

| Metric | Result |
|---|---|
| Files checked | 10 (2 installer packages + 8 packaged PE files) |
| Valid signature (trusted chain, timestamp, code-signing EKU, SignTool `/pa /all /v` exit 0) | **1** — `d3dcompiler_47.dll`, Microsoft Corporation (pre-existing runtime component) |
| `NotSigned` | **9** |
| Invalid / untrusted | 0 |
| Missing | 0 |
| All required files validly signed | **NO** (`allValid=false`, `allTimestamped=false`) |
| Signing certificate available in CurrentUser/LocalMachine code-signing stores | **None** |
| `CSC_LINK` / `CSC_KEY_PASSWORD` or Azure signing secrets available locally | **None** |

Verification policy (`scripts/verify-signatures.ps1`): every entry must have
`Status=Valid` (trusted chain; validity/timestamp policy evaluated by Windows
Authenticode), SignTool exit 0, `TimeStamperCertificate` present, and a
code-signing EKU (`1.3.6.1.5.5.7.3.3`). The report records each file's SHA-256,
signer, thumbprint, NotAfter, timestamp time and signer-currently-valid flag.
A timestamped signature remains valid after certificate expiry under Authenticode
rules, so current signer expiry is reported but is not by itself a failure.

## File-by-file result

| File | Kind | Status | Signer | Timestamp |
|---|---|---|---|---|
| `release/GYTech-PatientSim-Pro-x64-v1.0.2.msi` | Installer (preferred Store package) | **NotSigned** | — | none |
| `release/GYTech-PatientSim-Pro-Setup-v1.0.2.exe` | Installer (NSIS) | **NotSigned** | — | none |
| `release/win-unpacked/GYTech PatientSim Pro.exe` | Application PE | **NotSigned** | — | none |
| `release/win-unpacked/dxcompiler.dll` | Electron runtime PE | **NotSigned** | — | none |
| `release/win-unpacked/ffmpeg.dll` | Electron runtime PE | **NotSigned** | — | none |
| `release/win-unpacked/GYTech PatientSim Pro_wer.dll` | App WER PE | **NotSigned** | — | none |
| `release/win-unpacked/vk_swiftshader.dll` | Electron runtime PE | **NotSigned** | — | none |
| `release/win-unpacked/vulkan-1.dll` | Electron runtime PE | **NotSigned** | — | none |
| `release/win-unpacked/resources/elevate.exe` | NSIS elevation helper (x86; not in the MSI file table) | **NotSigned** | — | none |
| `release/win-unpacked/d3dcompiler_47.dll` | Microsoft runtime DLL (pre-signed) | **Valid** | Microsoft Corporation | Present and verified |

The portable ZIP is not an Authenticode-signed format and is not a Store
submission package; its contents include the same unsigned PE files listed above.
It is staged as a secondary direct-download artifact only.

## MSI vs NSIS PE content (Electron 45.8.2)

- **MSI (primary):** the File table contains x64 PE files only —
  `GYTech PatientSim Pro.exe` (FileVersion 1.0.2.0), `d3dcompiler_47.dll`,
  `dxcompiler.dll`, `ffmpeg.dll`, `GYTech PatientSim Pro_wer.dll`,
  `vk_swiftshader.dll`, `vulkan-1.dll`. It does **not** contain `elevate.exe`.
  MSI Summary Information Template = `x64;1033`.
- **NSIS Setup EXE (secondary):** an x86 NSIS bootstrapper that installs the x64
  application and carries an x86 `elevate.exe` helper. It is not offered as the
  Microsoft Store primary package.
- Electron 45's runtime payload no longer contains `libEGL.dll` /
  `libGLESv2.dll`; it adds `dxcompiler.dll` and the app WER DLL. All are listed
  and verified by the signing gate.

`electron-builder.yml` requests signing of all packaged `.exe` and `.dll` files
(`signExts`), SHA-256 digest, and an RFC 3161 timestamp
(`http://timestamp.digicert.com`) **when a certificate is supplied**. The manual
workflow also uses `-c.forceCodeSigning=true`. No certificate was supplied for
this local build, so electron-builder logged
`no code signing certificate configured, signing is skipped` for each file. No
self-signed or fake certificate was created or used.

## Required remediation (owner action)

1. Obtain a code-signing certificate whose chain reaches a CA in the Microsoft
   Trusted Root Program (or Microsoft Azure Trusted Signing if eligible). Store
   submissions must not rely on a self-signed certificate.
2. Store the certificate securely in GitHub Actions secrets, never in the
   repository: `WINDOWS_CSC_LINK` (PFX/base64/secure URL accepted by electron-builder
   `CSC_LINK`) and `WINDOWS_CSC_KEY_PASSWORD`. Do not paste secret values into
   logs, reports, issues, or chat.
3. Run the manual **Microsoft Store Windows Release** workflow. It refuses to
   build/store without both secrets (`scripts/assert-signing-secrets.ps1`), signs
   through electron-builder with `forceCodeSigning=true`, then runs
   `scripts/verify-signatures.ps1 -RequireSigned` and refuses to stage or publish
   unless every package/PE file passes the trusted-chain/EKU/timestamp gate.
4. Re-run signature verification on the signed artifacts and update this report
   with real signer subject, thumbprint, chain status and timestamp. Do not claim
   signed status until `valid == total` and the Store signing gate passes.
   `scripts/test-release-gates.ps1` covers failure-closed paths (missing secrets,
   missing tag, manifest commit/hash mismatch, SHA mismatch, unsigned manifest)
   without creating a tag or signing.

## v1.0.1 and immutability

Existing v1.0.1 published assets remain untouched (same release/tag/assets).
v1.0.2, when eventually signed and approved, must use new versioned URLs; the
published v1.0.1 binaries must remain unchanged.
