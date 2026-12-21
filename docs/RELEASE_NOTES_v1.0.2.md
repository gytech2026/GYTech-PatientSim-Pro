# Release Notes — GYTech PatientSim Pro v1.0.2

**Status: PUBLISHED STABLE on GitHub Releases (2026-12-20); Microsoft Store: available now.**
**Version:** 1.0.2
**Tag:** `v1.0.2` — published on `main` at `b040c42315992ae88d8f143d6c7425162f75dc81`
**Release page:** <https://github.com/gytech2026/GYTech-PatientSim-Pro/releases/tag/v1.0.2>
**Microsoft Store:** <https://apps.microsoft.com/detail/9NQHGDWGPKBX>
**License:** Apache License 2.0 (`Apache-2.0`)  
**Platform:** Windows 11 x64 (tested); Windows 10 not verified; Linux and macOS not built or verified.

> **EDUCATIONAL SIMULATION ONLY.** This application is not a medical device and
> must not be used for real patient monitoring, medical diagnosis, treatment,
> emergency response, or clinical decision-making. All vital signs, ECG waveforms,
> alarms, AED, defibrillation, cardioversion, and pacing actions are simulated.
> The application delivers no electrical output and must not connect to or control
> real medical equipment.

---

## Summary

v1.0.2 is the current published stable GitHub release. It upgrades the desktop
runtime to **Electron 45.8.2** (Chromium 156), strengthens desktop IPC validation,
and adds the official **Microsoft Store MSIX** build, verification and WACK path
with branded AppX resources. The Microsoft Store listing is **live and available
now** at <https://apps.microsoft.com/detail/9NQHGDWGPKBX>.

---

## GitHub Release assets (published stable)

| Package | File | Bytes | SHA-256 (GitHub asset digest) |
|---|---|---|---|
| MSI package | `GYTech-PatientSim-Pro-x64-v1.0.2.msi` | 127,676,416 | `eb177da94dab179f732f21913058a8d76efc64c84ac1218691b874316b76f091` |
| Assisted Setup EXE | `GYTech-PatientSim-Pro-Setup-v1.0.2.exe` | 121,755,035 | `bcd3227594aa7ffe5632c8425ef4d189df918c75f0d7d0ca2e38faede4021b59` |
| Portable ZIP | `GYTech-PatientSim-Pro-Portable-v1.0.2.zip` | 153,687,719 | `c93a7e0a38ce695dd596fdc12c0cb7122fbfe058852fa6dea38e045fa564c363` |

The release also provides `SHA256SUMS.txt`. Verify each downloaded file against
these digests. These Windows x64 packages are the GitHub/direct-distribution
edition and are separate from the Microsoft Store MSIX.

**Code signing:** the published GitHub MSI, Setup EXE and Portable ZIP are
**unsigned**. Windows SmartScreen may warn. No trusted Authenticode certificate is
configured or claimed for these GitHub assets.

---

## Microsoft Store status — available now

Install directly from the official listing:
<https://apps.microsoft.com/detail/9NQHGDWGPKBX>.

The Microsoft Store edition is an x64 MSIX/AppX built with the official Microsoft
Store Developer CLI (`msstore init` / `msstore package`) from protected `main`.
The production workflow run `50646865440` completed all stages and produced:

- **Package:** `GYTech PatientSim Pro 1.0.2.appx`
- **Package identity:** `GYTechDigitalServicesSolu.GYTechPatientSimPro`
- **Publisher:** `CN=D2C9AE3F-0891-4B86-8DAB-2B57B876A9A9`
- **Manifest version:** `1.0.2.0`; **architecture:** x64
- **Package size:** 173,825,412 bytes
- **SHA-256:** `4039759c3252196f2a993f0c379392fdff646de2331eab78d0967a476f00210f`
- **Package validation:** 39 passed, 0 failed
- **AppX resources:** StoreLogo 50×50, Square44x44Logo 44×44, Square150x150Logo 150×150, Wide310x150Logo 310×150
- **WACK:** overall PASS; 23 tests passed, 1 optional test failed (`Blocked executables` — Electron/Chromium runtime findings, documented only; no suppression or bypass)

The workflows do not submit or publish to Microsoft Store. The listing is **live
and available now** at <https://apps.microsoft.com/detail/9NQHGDWGPKBX>.
Microsoft Store performs distribution signing; the GitHub MSI/Setup EXE/Portable
ZIP remain separate and unsigned.

---

## Highlights

- **Electron upgraded from end-of-life 34.1.1 to supported stable 45.8.2**
  (Chromium 156), with full regression and dependency audit completed.
- **Microsoft Store MSIX pipeline** using the official Partner Center identity
  and Microsoft Store Developer CLI Electron integration.
- **Branded AppX resources** generated from the official GYTech icon, with
  automated exact-dimension and packaged-resource validation.
- **Security hardening:** `contextIsolation: true`, `nodeIntegration: false`,
  `sandbox: true`, restrictive CSP, denied permissions, navigation/window
  restrictions and GitHub-only external allowlist; desktop IPC handlers reject
  requests from frames other than the `app://gytech/` application frame.
- **Reproducible Windows packaging:** MSI, assisted Setup EXE and Portable ZIP,
  with build manifest and SHA-256 checksums.
- Existing simulation features and user data format preserved.

---

## Installation

1. Install from the [Microsoft Store listing](https://apps.microsoft.com/detail/9NQHGDWGPKBX),
   or open the [v1.0.2 GitHub Release](https://github.com/gytech2026/GYTech-PatientSim-Pro/releases/tag/v1.0.2).
2. For GitHub packages, choose the MSI, Setup EXE or Portable ZIP and verify its
   SHA-256 digest.
3. Install or extract the package, then launch **GYTech PatientSim Pro**.

The MSI supports standard Windows Installer deployment; silent MSI install and
uninstall passed QA on Windows 11 x64. The assisted Setup EXE and Portable ZIP
are also available. Microsoft Store installation is available now at
<https://apps.microsoft.com/detail/9NQHGDWGPKBX>.

---

## Privacy and security

- No GYTech backend, accounts, telemetry, analytics, advertising, or remote
  runtime assets.
- Update checking is enabled by default against the official GitHub Releases
  API for `gytech2026/GYTech-PatientSim-Pro`. It sends no account, token, cookie,
  or simulation/patient data. Users can disable automatic checks in Settings.
- Update notifications open the official GitHub Releases page in the browser;
  no update is downloaded, executed, or installed automatically.
- Simulation data is stored locally; desktop profiles and logs live under
  `%APPDATA%\GYTech PatientSim Pro`. Do not enter real patient data.
- Uninstalling does not delete `%APPDATA%\GYTech PatientSim Pro`; export data
  first if you want a copy. See `PRIVACY.md` and `SECURITY.md`.

---

## Known limitations

- **Microsoft Store listing:** available now at
  <https://apps.microsoft.com/detail/9NQHGDWGPKBX>.
- The optional WACK `Blocked executables` finding remains documented for
  Electron/Chromium runtime components; WACK overall result is PASS.
- Windows 11 x64 is the only tested platform; Windows 10 and standard-user
  account installation were not verified.
- No accessibility compliance is claimed; no formal accessibility audit was run.
- The live GitHub update flow has not been exercised end-to-end against the
  published v1.0.2 release in this workspace.
- Linux/macOS packages were not built or verified for v1.0.2.
- GitHub MSI, Setup EXE and Portable ZIP are unsigned; Windows SmartScreen may
  warn. The NSIS Setup EXE uses an x86 bootstrapper/elevation helper while the
  preferred MSI contains x64 PE files only.
- macOS packages are unsigned and not notarised.

---

## License

Apache License, Version 2.0 (SPDX: `Apache-2.0`). See `LICENSE`, `NOTICE` and
`LICENSE-FAQ.md`.

---

Copyright © 2026 GYTech. All Rights Reserved.
