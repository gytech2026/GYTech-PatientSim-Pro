# Release Notes — GYTech PatientSim Pro v1.0.2

**Status: UNPUBLISHED — MICROSOFT STORE SUBMISSION BLOCKED PENDING TRUSTED CODE SIGNING.**  
**Version:** 1.0.2  
**Tag:** `v1.0.2` is **not created** by this preparation.  
**Channel:** Windows x64 Microsoft Store release preparation (manual MSI/EXE submission)  
**License:** Apache License 2.0 (`Apache-2.0`)  
**Platform:** Windows 11 x64 (tested on this host); Windows 10 not verified; Linux and macOS not built or verified.

> **EDUCATIONAL SIMULATION ONLY.** This application is not a medical device and
> must not be used for real patient monitoring, medical diagnosis, treatment,
> emergency response, or clinical decision-making. All vital signs, ECG waveforms,
> alarms, AED, defibrillation, cardioversion, and pacing actions are simulated.
> The application delivers no electrical output and must not connect to or control
> real medical equipment.

---

## Summary

v1.0.2 prepares GYTech PatientSim Pro for Microsoft Store MSI/EXE submission. It
bumps application/installer metadata to 1.0.2, adds a signing-gated Store release
workflow, installer QA automation, Authenticode verification, build manifest and
Store handoff documents, hardens IPC sender validation, and synchronizes privacy and
support documentation with the actual update behavior.

**No Microsoft certification, Store approval, or trusted signing is claimed.**
The built installers are unsigned and must not be submitted to Partner Center until
signed with a certificate chaining to a CA in the Microsoft Trusted Root Program.

---

## Artifacts (built and tested locally; not published)

| Package | File | Bytes | SHA-256 |
|---|---|---|---|
| MSI (preferred Store package) | `GYTech-PatientSim-Pro-x64-v1.0.2.msi` | 93,249,536 | `cbfb019c839a5710aae9ed1793d12bb4741110eeb945b91c874b6240e48855d3` |
| Assisted Setup EXE (secondary) | `GYTech-PatientSim-Pro-Setup-v1.0.2.exe` | 88,338,554 | `b655a4f765d1134a8c7f1628f082651f1134b3e1ed8c42dcec59e6f5896d442f` |
| Portable ZIP (not a Store package) | `GYTech-PatientSim-Pro-Portable-v1.0.2.zip` | 112,537,082 | `58b0a7c8d8c6467e01b2d0859d154d763010529a8e9d9b0d4df2f5070e8c996c` |

Staged files live in `dist/microsoft-store/v1.0.2/` (git-ignored build output)
with `SHA256SUMS.txt`, `BUILD-MANIFEST.json`, `SIGNATURE-REPORT.md`, `QA_REPORT.md`,
`STORE-COMPATIBILITY.md`, `PARTNER-CENTER-HANDOFF.md` and
`COMPLETE-RELEASE-CHECKLIST.md`. **No v1.0.2 GitHub Release or tag exists.**

---

## Highlights

- Microsoft Store MSI/EXE submission preparation for Windows x64.
- MSI: `ProductName` GYTech PatientSim Pro, `Manufacturer` GYTech,
  `ProductVersion` 1.0.2.0, `ProductLanguage` 1033, per-user install, Start Menu and
  Desktop shortcuts, fixed `UpgradeCode` `{04227E65-D441-46F3-98D8-6F48B3E94590}`.
- Silent install `msiexec /i "<msi>" /qn /norestart`; silent uninstall
  `msiexec /x "<msi>" /qn /norestart`; NSIS `/S`.
- Installer QA on Windows 11 x64: **72/72 checks passed** — fresh silent install,
  silent uninstall, reinstall, MSI 1.0.1 → 1.0.2 upgrade, NSIS `/S`
  install/uninstall, shortcuts, publisher/version metadata, no services or startup
  registration, user-data preservation, installed-app smoke launch.
- Automated suite: **75 checks passed, 0 failed** (21 interactive, 12 deep, 18 UI,
  24 desktop) plus repository validation and secret scan.
- Security: `contextIsolation: true`, `nodeIntegration: false`, `sandbox: true`,
  restrictive CSP, denied permissions, navigation/window restrictions, GitHub-only
  external allowlist; added IPC sender-frame validation.
- Documentation synchronized for actual update behavior (enabled-by-default
  Notify-Then-Download check against the official GitHub repository; no telemetry;
  manual download only) and privacy/support statements.
- Preserved existing simulation features and user data format.

---

## Installation (local v1.0.2 test artifacts only)

1. Verify the SHA-256 digest above.
2. Run `msiexec /i "GYTech-PatientSim-Pro-x64-v1.0.2.msi" /qn /norestart`, or run
   the assisted Setup EXE manually.
3. Launch **GYTech PatientSim Pro** from the Start Menu.
4. Uninstall via Windows Apps & Features or `msiexec /x "<msi>" /qn /norestart`.
   User data under `%APPDATA%\GYTech PatientSim Pro` is not deleted by uninstall.

Installation is offline: the MSI embeds all payload and has no download or
arbitrary-script custom actions. See `INSTALLATION.md` and the QA report.

---

## Code signing status

**UNSIGNED — release gate FAILED.** SignTool verification of the built artifacts:
2 installer packages and 7 unsigned packaged PE files are `NotSigned`; 1 Electron
runtime DLL (`d3dcompiler_47.dll`) is already validly signed by Microsoft. No
trusted code-signing certificate was available in this environment. Self-signed
certificates are not acceptable for Microsoft Store MSI/EXE submissions.

The manual Microsoft Store release workflow requires `WINDOWS_CSC_LINK` and
`WINDOWS_CSC_KEY_PASSWORD` secrets, signs packaged `.exe`/`.dll` files and
installers via electron-builder with SHA-256 and an RFC 3161 timestamp, verifies
all signatures with SignTool, and refuses to stage or publish unsigned artifacts.
See `reports/microsoft-store/SIGNATURE-REPORT.md` and `PARTNER_CENTER_HANDOFF.md`.

---

## Privacy and security

- No GYTech backend, accounts, telemetry, analytics, advertising, or remote runtime
  assets.
- Update checking is enabled by default: it requests
  `https://api.github.com/repos/gytech2026/GYTech-PatientSim-Pro/releases/latest`
  after a short startup delay, every six hours while enabled, and on manual
  **Check Now**. The user can disable automatic checks in Settings; no account,
  token, cookie, or simulation/patient data is sent. GitHub independently logs
  standard API requests (for example IP address, time and User-Agent) under its
  own privacy policy; GYTech does not receive those logs.
- The policy is updated on the release branch. Public `main` still carries the
  earlier v1.0.1 policy until the owner merges the release branch; see the
  Partner Center handoff for the currently published URL and the pending
  canonical main URL.
- Simulation data is stored locally in `localStorage`; desktop profile and logs are
  under `%APPDATA%\GYTech PatientSim Pro`. Do not enter real patient data.
- Update checks query only the official GitHub Releases API for
  `gytech2026/GYTech-PatientSim-Pro`, after a short startup delay, every six hours
  while enabled, and manually. No token or patient data is sent.
- Update notifications open the official GitHub Releases page in the browser; no
  update is downloaded, executed, or installed automatically.
- Uninstalling does not delete `%APPDATA%\GYTech PatientSim Pro`; export data first
  if you want a copy. See `PRIVACY.md` and `SECURITY.md`.

---

## Known limitations

- **Microsoft Store submission is blocked pending trusted Authenticode code
  signing.** The v1.0.2 build is not Store-ready and is not published.
- Windows 11 x64 is the only tested platform; Windows 10 and standard-user account
  installation were not verified.
- No accessibility compliance is claimed; no formal accessibility audit was run.
- The live GitHub update flow has not been exercised end-to-end against a published
  release; the latest published stable release remains v1.0.1.
- Linux/macOS packages were not built or verified for v1.0.2.
- The NSIS Setup EXE is an x86 bootstrapper that installs the x64 application and
  includes an x86 elevation helper; the preferred MSI contains x64 PE files only.
- Binaries are unsigned; Windows SmartScreen may warn.

---

## License

Apache License, Version 2.0 (SPDX: `Apache-2.0`). See `LICENSE`, `NOTICE` and
`LICENSE-FAQ.md`.

---

Copyright © 2026 GYTech. All Rights Reserved.
