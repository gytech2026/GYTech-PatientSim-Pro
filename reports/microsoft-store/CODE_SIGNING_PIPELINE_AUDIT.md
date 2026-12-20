# Code-Signing Pipeline Audit — GYTech PatientSim Pro v1.0.2

**Date:** 2026-12-20 (Asia/Singapore)  
**Scope:** `electron-builder.yml`, `.github/workflows/microsoft-store-release.yml`,
`scripts/verify-signatures.ps1`, `scripts/stage-microsoft-store.mjs`, plus release
overwrite protection in `.github/workflows/desktop-release.yml`.  
**Result:** pipeline hardened and **static-validation passed**; no certificate is
available, so a real signed build and real certificate-chain verification could
not be demonstrated. **No signing success is claimed.**

---

## 1. Controls verified / hardened

| Control | Status | Evidence |
|---|---|---|
| Sign all packaged `.exe` and `.dll` (Electron runtime PE files included) | PASS (configuration) | `electron-builder.yml` `win.signExts: [.exe, .dll]`; build log with no cert shows electron-builder attempting each packaged DLL/EXE (signing skipped only because no certificate configured) |
| MSI and NSIS Setup EXE signing | PASS (configuration) | electron-builder Windows signing path covers installers when `CSC_LINK`/`CSC_KEY_PASSWORD` are set; build log shows MSI and Setup EXE signing attempts |
| SHA-256 digest | PASS (configuration) | `win.signtoolOptions.signingHashAlgorithms: [sha256]` |
| RFC 3161 timestamp | PASS (configuration + verification requirement) | `win.signtoolOptions.rfc3161TimeStampServer: http://timestamp.digicert.com`; `verify-signatures.ps1` now requires a verified timestamp on every entry (Signature `Status=Valid`, SignTool exit 0, `TimeStamperCertificate` present) |
| Trusted chain validation | PASS (inspection logic) | `Get-AuthenticodeSignature` + Windows SDK `signtool.exe verify /pa /all /v`; status `Valid` means trusted chain on Windows; `-RequireSigned` exits non-zero if any package/PE is not valid |
| Signing failure stops workflow | PASS | workflow step requires both secrets and fails before build; build uses `desktop:build:store:signed` → `electron-builder ... -c.forceCodeSigning=true`; CI build log cannot silently skip signing; subsequent `verify-signatures.ps1 -RequireSigned` fails on any NotSigned/invalid/untrusted/untimestamped file |
| Unsigned artifacts cannot be staged as Store-ready | PASS | `stage-microsoft-store.mjs --require-signed` requires signature report version match, `summary.allValid`, `summary.allTimestamped`, `valid == total > 0`, and each MSI/Setup EXE's SHA-256 matches the signature report entry; otherwise exits 1. Local staging without the flag records `submissionReady=false`, `signing.verified=false` — never Store-ready |
| Published releases cannot be overwritten | PASS | manual Store workflow checks existing release via `gh release view` and errors; creates with `gh release create` (no `--clobber`); legacy `desktop-release.yml` `--clobber` branch removed and now refuses existing releases too |
| Publish only signed, tagged, approved artifacts | PASS | publish job requires `inputs.publish_release == true`, existing tag at checked-out commit, manifest commit/hash match, `signing.verified` + `submissionReady` true, real file SHA-256 checks, and release absence; manual dispatch only (no push trigger) |
| Secrets handling | PASS | certificate/password come only from `${{ secrets.WINDOWS_CSC_LINK }}` and `${{ secrets.WINDOWS_CSC_KEY_PASSWORD }}` mapped to `CSC_LINK`/`CSC_KEY_PASSWORD`; workflow prints only presence/absence, never values; no certificate files/private keys/passwords in repository |
| No fake signing | PASS | no self-signed certificate generated; current local verification truthfully reports 1 valid pre-signed Microsoft DLL and 9 NotSigned; `SIGNATURE-REPORT.md/json` state `allValid=false`, `submissionReady=false` |

## 2. Improvements made in this remediation

1. `scripts/verify-signatures.ps1`
   - adds SHA-256 of every checked file to the report;
   - a valid entry now requires `Status=Valid` **and** successful SignTool
     verification **and** a verified timestamp;
   - summary adds `timestamped`, `allTimestamped`, and requires all timestamped
     for `allValid`/`signed-verified`;
   - retains `-RequireSigned` non-zero exit on any unsigned/invalid/untimestamped
     or missing file.
2. `scripts/stage-microsoft-store.mjs`
   - `--require-signed` now requires signature report version = package version,
     `total > 0`, `valid == total`, `allValid`, `allTimestamped`, and a matching
     hash/Valid/SignTool/timestamp evidence entry for each built MSI and Setup EXE;
   - prevents stale or mismatched signature reports from satisfying the gate.
3. `package.json` / manual workflow
   - new `desktop:build:store:signed` script passes
     `-c.forceCodeSigning=true`; Store workflow uses it so electron-builder fails
     if signing cannot be completed.
4. `.github/workflows/desktop-release.yml`
   - removed `gh release upload --clobber`; any existing release now causes the
     legacy publish job to fail rather than overwrite published assets. Existing
     v1.0.1 assets remain untouched.
5. Verified the code-signing settings do not weaken app sandbox/CSP/navigation;
   no application security settings were relaxed for packaging.

## 3. Current signing evidence (must remain truthful)

`SIGNATURE-REPORT.json` from `verify-signatures.ps1` on the local unsigned build:

- total 10 files (2 installers + 8 packaged PE), **valid 1**, **NotSigned 9**,
  invalid 0, missing 0, allValid **false**, allTimestamped **false**;
- only `release/win-unpacked/d3dcompiler_47.dll` is `Valid` (Microsoft
  Corporation, timestamped, code-signing EKU); MSI, NSIS Setup EXE, app EXE,
  `dxcompiler.dll`, `ffmpeg.dll`, `GYTech PatientSim Pro_wer.dll`,
  `vk_swiftshader.dll`, `vulkan-1.dll` are `NotSigned`;
- `release/win-unpacked/resources/elevate.exe` is an x86 NSIS helper not present
  in the MSI; MSI File table contains x64 PE files only.
- Electron 45.8.2 replaced `libEGL.dll`/`libGLESv2.dll` with `dxcompiler.dll` and
  the application WER DLL; the verification gate enumerates the packaged files
  dynamically and reports the same total (2 installers + 8 PE).
- `verify-signatures.ps1` now also requires a code-signing EKU
  (`1.3.6.1.5.5.7.3.3`) and records timestamp signer validity; the actual trust,
  timestamp and certificate-validity decision is made by Windows Authenticode
  (`Status=Valid`) plus SignTool `/pa /all /v` exit 0, so a timestamped Microsoft
  DLL with an expired signer certificate remains correctly accepted.
- `scripts/assert-signing-secrets.ps1` (presence only early gate),
  `scripts/verify-release-gates.ps1` (tag/commit/manifest/checksum/signing gate),
  and `scripts/test-release-gates.ps1` (9/9 failure-path fixtures) support the
  workflow. Presence of secrets is never treated as proof of a valid certificate.

## 4. Static validation

- All workflow YAML parsed successfully with the bundled `js-yaml` parser (6 files).
  **actionlint 1.7.12** reports zero findings on
  `.github/workflows/microsoft-store-release.yml` and only the pre-existing
  `ubuntu-26.04` unknown-label warning on `ci.yml` (the linter's label data is
  older than the current runner-images label list). `scripts/stage-microsoft-store.mjs`
  passes repository syntax validation.
- `verify-signatures.ps1` executed locally on the unsigned artifacts (writes the
  10-entry report with SHA-256/timestamp fields). `verify-signatures.ps1
  -RequireSigned` exited **1**; `node scripts/stage-microsoft-store.mjs
  --require-signed` exited **1** with "Refusing to stage: Authenticode
  verification is not valid...". Plain `stage-microsoft-store.mjs` (no flag)
  stages with `signing.verified=false` and `submissionReady=false`.
- Store workflow is `workflow_dispatch` only; not triggered; no signing secrets
  present in this environment.

## 5. Residual limitations

- Without a real trusted certificate, end-to-end signing, timestamp, chain and
  `CSC_LINK` secret wiring cannot be exercised in this environment. Do not claim
  they passed; only static/configuration verification and unsigned-gate tests were
  performed.
- RFC 3161 timestamp type is requested via electron-builder's configured server;
  SignTool verification output on Microsoft's pre-signed DLL reports a verified
  timestamp. Actual RFC 3161 response validation on our build will occur when a
  real certificate signs it.
- Existing legacy `desktop-release.yml` still builds/publishes multi-platform
  unsigned packages on tag push/workflow_dispatch; it is not the Store pipeline
  and must not be used for the Store release. It now refuses to overwrite an
  existing release, but it does not enforce signing.
