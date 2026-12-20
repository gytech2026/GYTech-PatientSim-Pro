# Partner Center Handoff — GYTech PatientSim Pro v1.0.2 (Windows x64, MSI/EXE)

> **Historical MSI/EXE handoff — status superseded.** Current status:
> v1.0.2 is **published stable on GitHub Releases**, the Store target is the
> validated MSIX package, and the Microsoft Store submission is **pending
> verification**. `main` now includes the merged v1.0.2 policy and release
> state, so the canonical `main` URLs are current. See
> [`POST_RELEASE_STATUS_UPDATE.md`](../remediation/POST_RELEASE_STATUS_UPDATE.md).

> **MSIX migration update — this MSI/EXE Store handoff is superseded for the Store
> submission path.** The Microsoft Store target is now an **MSIX/AppX** built with
> the official Microsoft Store Developer CLI Electron integration; see
> [`reports/remediation/MSIX_MIGRATION_REPORT.md`](../remediation/MSIX_MIGRATION_REPORT.md)
> and [`MICROSOFT_STORE_READINESS.md`](../remediation/MICROSOFT_STORE_READINESS.md).
> The production MSIX is **BLOCKED pending the actual Partner Center Product
> Identity values**; none were supplied or invented. Do **not** submit the
> MSI/EXE below to Microsoft Store. MSI/NSIS/Portable ZIP remain separate
> GitHub-Releases/direct-distribution artifacts and still require their own
> trusted Authenticode signing; Store MSIX signing does not sign them. The
> MSI/EXE details below are retained for that separate direct-distribution path.

**Status: BLOCKED — DO NOT SUBMIT YET.** Trusted Authenticode code signing is
missing, and no v1.0.2 GitHub Release/tag exists. This document gives exact values
for a manual Partner Center submission **after** the owner completes signing,
release publication and the manual actions at the end.

> No Partner Center account was accessed, no legal agreement accepted, no package
> uploaded and no Store listing modified. Microsoft has not certified or approved
> anything. Do not claim Store readiness until signing and publication gates pass.

---

## 1. Package information (as built and tested)

| Field | Value |
|---|---|
| Product name | **GYTech PatientSim Pro** |
| Application/package version | **1.0.2** |
| MSI ProductVersion | **1.0.2.0** |
| Architecture | **x64** |
| Package type (primary) | **MSI** (`GYTech-PatientSim-Pro-x64-v1.0.2.msi`) |
| Package type (secondary, optional) | **EXE** NSIS Setup (`GYTech-PatientSim-Pro-Setup-v1.0.2.exe`) — x86 bootstrapper installing x64 app; not preferred for Store |
| MSI size | 127,676,416 bytes |
| Setup EXE size | 121,755,035 bytes |
| Portable ZIP (not a Store package) | 153,687,719 bytes — do not submit as Store package |
| MSI SHA-256 | `eb177da94dab179f732f21913058a8d76efc64c84ac1218691b874316b76f091` |
| Setup EXE SHA-256 | `bcd3227594aa7ffe5632c8425ef4d189df918c75f0d7d0ca2e38faede4021b59` |
| Portable ZIP SHA-256 | `c93a7e0a38ce695dd596fdc12c0cb7122fbfe058852fa6dea38e045fa564c363` |
| MSI ProductCode | `{3FF4BD56-E425-4EC4-B045-21E26B3C43E9}` |
| MSI UpgradeCode | `{04227E65-D441-46F3-98D8-6F48B3E94590}` |
| Installer parameters (verified silent) | MSI invocation: `msiexec /i "GYTech-PatientSim-Pro-x64-v1.0.2.msi" /qn /norestart` → Partner Center installer parameters field: **`/qn /norestart`** (standard Windows Installer silent switches). NSIS: `/S`. Uninstall: `msiexec /x "<msi>" /qn /norestart`. |
| Direct HTTPS package URL | **PENDING — NOT PUBLISHED.** No v1.0.2 release asset URL exists. Do not enter an invented URL. After signed publication, copy the actual versioned asset URL from the GitHub Release page; expected pattern (pending, verify before use): `https://github.com/gytech2026/GYTech-PatientSim-Pro/releases/download/v1.0.2/GYTech-PatientSim-Pro-x64-v1.0.2.msi`. v1.0.1 URLs must not be reused or overwritten. |
| Supported languages | **English (United States) — en-US / MSI language 1033.** UI is English; Chromium locale pak files are bundled but app UI is not translated. Submit only language(s) actually supported. |
| Digital signature status | **UNSIGNED — FAILED GATE.** SignTool: MSI, Setup EXE, app EXE and 6 bundled PE files `NotSigned` (9 of 10 checked files); only Microsoft `d3dcompiler_47.dll` is validly signed. No trusted certificate available. Must become validly signed with CA-trusted certificate + timestamp before submission. See `SIGNATURE-REPORT.md`. |
| Offline installer | **Yes** — MSI embeds full payload; no download/script custom actions. |
| Store primary recommendation | **MSI** (x64-only PE payload; no x86 elevate.exe). |

Artifacts are staged locally at `dist/microsoft-store/v1.0.2/` (git-ignored) with
`SHA256SUMS.txt`, `BUILD-MANIFEST.json`, `SIGNATURE-REPORT.md`, `QA_REPORT.md`,
`STORE-COMPATIBILITY.md`, `COMPLETE-RELEASE-CHECKLIST.md`, this handoff,
`RELEASE-NOTES.md`, and `INSTALLATION.md`. They are **not published**.

---

## 2. Application information

| Field | Value (actual / no invention) |
|---|---|
| Application name | **GYTech PatientSim Pro** |
| Full title | Advanced Patient Vital Signs Monitor & Defibrillator Simulator |
| Publisher identity as configured | **GYTech** (`package.json.author.name`, `electron-builder.yml` productName/publisher metadata, MSI Manufacturer `GYTech`). Partner Center publisher identity/account is not verified here — owner must ensure certificate and Store account identity align. |
| Application ID | `com.gytech.patientsimpro` (stable, unchanged) |
| Description (from package.json) | Advanced Patient Vital Signs Monitor & Defibrillator Simulator. Professional browser-based educational simulation with a native desktop shell. |
| Short Store description suggestion | Educational patient-monitor and defibrillator simulator for training. Not a medical device; simulation only. |
| Supported Windows versions (test evidence) | **Windows 11 x64 only** (Windows 11 Home, 10.0.26300 x64). Windows 10 was **not verified**; do not claim Windows 10. |
| Actual system requirements | Windows 11 x64 (tested); x64 desktop display (1920×1080 or 1600×900 recommended; smaller supported); no Node.js required by end users (Electron bundled); no camera/microphone/geolocation/USB required; no admin elevation for per-user MSI install. No hardware requirements invented. |
| Privacy policy URL | **Pre-merge URL (actually published on the release branch):** <https://github.com/gytech2026/GYTech-PatientSim-Pro/blob/release/microsoft-store-v1.0.2/PRIVACY.md> — v1.0.2 policy. **Canonical post-merge URL:** <https://github.com/gytech2026/GYTech-PatientSim-Pro/blob/main/PRIVACY.md>. **Do not enter the main URL until the release branch is merged:** as of this remediation `main` still shows the older v1.0.1 policy stating the update channel is not configured. The canonical main URL is the intended stable Store URL after merge. |
| Support website / help | <https://github.com/gytech2026/GYTech-PatientSim-Pro> and issues <https://github.com/gytech2026/GYTech-PatientSim-Pro/issues>; user docs `docs/USER_GUIDE.md`, `INSTALLATION.md`, `docs/TROUBLESHOOTING.md` |
| Support contact availability | **No verified support email/phone/postal address supplied; do not invent.** Public GitHub Issues is available. Partner Center contact fields must be completed by owner with verified details. Security contact placeholder: `[GYTECH_SECURITY_CONTACT]` in `SECURITY.md`. Privacy contact placeholder: `[GYTECH_PRIVACY_CONTACT]`. |
| License | Apache License 2.0 (`Apache-2.0`); Store listing "Applicable license terms" owner must enter actual terms (may reference Apache-2.0; do not invent extra terms). |
| Copyright | Copyright © 2026 GYTech. All Rights Reserved. |
| Age rating / pricing / markets / category | **Owner action** in Partner Center; not decided/invented here. Educational software; no clinical claims. |
| Educational simulation disclaimer | **EDUCATIONAL SIMULATION ONLY. This application is not a medical device and is not clinically validated. It must not be used for real patient monitoring, medical diagnosis, treatment, emergency response, or clinical decision-making. It delivers no electrical output and must not connect to or control real medical equipment.** |
| Data / network disclosure | No GYTech accounts/telemetry/backend; localStorage + `%APPDATA%\GYTech PatientSim Pro` local data/logs; update check contacts GitHub API for public release metadata (enabled by default, disableable, no token/patient data); notify opens browser page only; no auto-install; uninstall preserves `%APPDATA%` data. Do not enter real patient data. |
| Known technical limitations | Unsigned (blocker); Windows 11 x64 only verified; Windows 10 not verified; no accessibility certification; live update flow not end-to-end tested against published release; NSIS is x86 bootstrapper with x86 elevate helper (MSI is primary x64); Linux/macOS not built/verified. Electron is supported stable 45.8.2 (EOL 2027-04-27); 12 moderate dev-only electron-builder audit findings tracked, no high/critical. |

---

## 3. Exact manual actions required before Store submission

1. **Provide a trusted code-signing certificate.** Obtain a certificate from a CA in
   the Microsoft Trusted Root Program (or Microsoft Azure Trusted Signing/Artifact
   Signing as applicable). Self-signed certificates are **not** acceptable for the
   Store MSI/EXE flow. Do not commit certificate/private key/password.
2. Add GitHub Actions repository secrets `WINDOWS_CSC_LINK` and
   `WINDOWS_CSC_KEY_PASSWORD` (or equivalent org/release-environment secret).
   Trigger the **Microsoft Store Windows Release** workflow manually with
   `publish_release=false` first. Confirm build, signature verification and staged
   manifest show `signing.verified=true`.
3. Re-run/verify Authenticode on all packages and PE files, including chain and
   timestamp. Update `SIGNATURE-REPORT.md`/JSON from the actual signed result. If
   any file is unsigned/invalid, do not submit.
4. Decide whether to publish the GitHub Release. Only after signed artifacts pass,
   the owner may approve creating the `v1.0.2` tag at the release commit (do not
   move v1.0.0/v1.0.1) and manually run the workflow with `publish_release=true`.
   Never overwrite v1.0.1 assets. Until publication, treat package URL as pending.
5. Verify the v1.0.2 MSI and all PE files are signed; optionally repeat MSI
   install/upgrade/uninstall QA on a clean Windows 11 x64 system and standard
   user account. (v1.0.2 unsigned QA already passed 72/72 on this host.)
6. In Partner Center manually: reserve/confirm app name; create MSI/EXE submission;
   Packages page enter the actual published v1.0.2 MSI HTTPS URL, architecture
   x64, installer parameters `/qn /norestart`, language English (United States),
   app type MSI; complete Availability, Properties (category, support info,
   privacy policy URL (only after the release branch is merged to `main` and the
   canonical main URL actually serves this v1.0.2 policy; until then the branch URL
   is the published v1.0.2 policy), system requirements, declarations), Age ratings, Store
   listing (description, screenshots — at least 1; 1:1 box art; license terms).
   Supply verified support/privacy contact details. Do not mark accessibility
   tested; do not claim Windows 10 compatibility. This task did not access Partner
   Center.
7. Submit only when owner approves; Microsoft certification is separate and may
   fail; no approval is claimed.

---

## 4. Verification status summary

- Automated tests: 75/75 pass. `npm run validate`: 19/19. Secret scan: pass.
- Installer QA: 72/72 pass on Windows 11 x64 (MSI silent install/uninstall/
  reinstall, MSI 1.0.1→1.0.2 upgrade, NSIS `/S`, shortcuts, identity, smoke launch,
  user-data preservation).
- Signing: **FAILED — 9 of 10 checked files NotSigned**. Store gate blocked.
- GitHub Release v1.0.2: **NOT PUBLISHED — no tag created**. Existing v1.0.1 and
  v1.0.0 releases/tags untouched.
- Partner Center: **NOT SUBMITTED.** No Microsoft approval claimed.
