# GYTech PatientSim Pro — Initial Microsoft Store Release Audit

> **Historical baseline.** This initial audit describes the pre-upgrade state
> (Electron 34.1.1, unsigned artifacts). Electron was subsequently upgraded to
> 45.8.2 in the remediation pass; current evidence is under
> [`reports/remediation/`](../remediation/) and the updated files in this
> directory. Do not treat baseline findings as current status.

**Audit date:** 2026-12-20 (Asia/Singapore)
**Repository:** https://github.com/gytech2026/GYTech-PatientSim-Pro
**Target release:** v1.0.2 (Windows x64, Microsoft Store MSI/EXE submission)
**Baseline release:** v1.0.1
**Auditor:** release-engineering audit pass (Codex Harness)

> This audit records the repository state **before** the v1.0.2 preparation work.
> Microsoft has not reviewed, certified, or approved any build described here.

---

## 1. Repository baseline

| Item | Evidence |
|---|---|
| Actual repository root | Repository root containing `package.json`, `electron-builder.yml`, `desktop/`, `.github/` |
| Working tree at audit start | Clean (`git status --porcelain` empty) |
| Branch at audit start | `main`, tracking `origin/main` |
| Latest commit | `80300b0 docs: update user-facing version references to v1.0.1 (#6)` |
| Recent history | `52a4a68` v1.0.1 release; `bd26493` license/docs; `0f78b97` initial upload; `d9a1018` CI Node 24; `797fe38` lockfile; `10faae4` restored tests |
| Tags | `v1.0.0`, `v1.0.1` |
| Current package version | `1.0.1` (`package.json`, `package-lock.json`, `js/state.js`, `index.html`, `CITATION.cff`) |
| Application ID | `com.gytech.patientsimpro` (`electron-builder.yml`) |
| Product name | `GYTech PatientSim Pro` |
| Publisher metadata | `GYTech` (`package.json.author.name`; MSI `Manufacturer=GYTech`) |
| License | Apache-2.0 (`LICENSE`, `package.json`) |

Release branch created for this work: `release/microsoft-store-v1.0.2`, based on `main` at `80300b0`.
Existing tags/releases are treated as immutable.

---

## 2. Existing v1.0.1 GitHub Release (inspected, not modified)

- Tag `v1.0.1`, release title `GYTech PatientSim Pro v1.0.1 — Windows Desktop`
- Published `2026-11-09T16:42:55Z`, not draft, not prerelease
- Assets (3): `GYTech-PatientSim-Pro-Portable-v1.0.1.zip`,
  `GYTech-PatientSim-Pro-Setup-v1.0.1.exe`,
  `GYTech-PatientSim-Pro-x64-v1.0.1.msi`
- GitHub asset digests recorded in the v1.0.1 release notes.
- `v1.0.0` is a published **prerelease**; `v1.0.1` is the current stable release.
- Local `release/` contains v1.0.1 build outputs and older win-unpacked outputs; these are
  build artifacts, not the published GitHub release assets.

---

## 3. Existing build configuration

`electron-builder.yml`:

- Electron `34.1.1`, electron-builder `26.18.1` (exact devDependencies; lockfile present).
- Windows targets for x64 only: `nsis` (assisted installer), `msi`, `zip`.
- MSI output `GYTech-PatientSim-Pro-x64-v${version}.msi`; NSIS
  `GYTech-PatientSim-Pro-Setup-v${version}.exe`; portable ZIP renamed by
  `scripts/finalize-desktop-release.mjs`.
- `appId: com.gytech.patientsimpro`, `productName: GYTech PatientSim Pro`,
  `requestedExecutionLevel: asInvoker`.
- MSI: per-user (`oneClick: false`, `perMachine: false`), `upgradeCode`
  `{04227E65-D441-46F3-98D8-6F48B3E94590}`, desktop + Start Menu shortcuts,
  `runAfterFinish: true`.
- NSIS: assisted per-user, `deleteAppDataOnUninstall: false`, desktop + Start Menu shortcuts.
- `publish: null`; no electron-updater/latest.yml metadata. The app does not auto-install updates.
- **No code-signing configuration beyond default electron-builder behavior; no `signDlls` setting.**

### MSI metadata inspected from the existing v1.0.1 MSI (Windows Installer COM)

| Property | Value |
|---|---|
| `ProductName` | `GYTech PatientSim Pro` |
| `Manufacturer` | `GYTech` |
| `ProductVersion` | `1.0.1.0` |
| `ProductLanguage` | `1033` (en-US) |
| `ProductCode` | `{58757651-A551-469F-B621-D82922AC85E9}` (v1.0.1) |
| `UpgradeCode` | `{04227E65-D441-46F3-98D8-6F48B3E94590}` |
| `ALLUSERS` / `MSIINSTALLPERUSER` | `2` / `1` (per-user) |
| `WixAppFolder` | `WixPerUserFolder` |
| Shortcuts | Start Menu `GYTech PatientSim Pro`; Desktop `GYTech PatientSim Pro` |
| `ARPNOMODIFY` | `1` |

This confirms the v1.0.1 MSI is a real WiX MSI with product metadata and shortcuts. Silent
behavior, upgrade, and uninstall remain to be exercised for v1.0.2 (see QA report).

---

## 4. Findings

| ID | Severity | Finding | Evidence | Remediation requirement |
|---|---|---|---|---|
| F-01 | **BLOCKER** | No Authenticode signatures. The v1.0.1 MSI, NSIS EXE, and packaged app EXE are `NotSigned`. | `Get-AuthenticodeSignature` on `release/GYTech-PatientSim-Pro-x64-v1.0.1.msi`, `release/GYTech-PatientSim-Pro-Setup-v1.0.1.exe`, `release/win-unpacked/GYTech PatientSim Pro.exe` => `NotSigned`. | Microsoft requires the installer and all PE files to be signed by a certificate chaining to a CA in the Microsoft Trusted Root Program. Acquire a trusted code-signing certificate and sign all PE files and installers. Do not claim a self-signed certificate is trusted. |
| F-02 | HIGH | No code-signing certificate is available to this environment. | `Cert:\CurrentUser\My` and `Cert:\LocalMachine\My` code-signing certificates: none returned. No `CSC_*`, `PFX`, `CSR`, or Azure signing environment variables present. | Owner must supply a CA-issued code-signing certificate (PFX in the certificate store or Azure Trusted Signing / Artifact Signing) via secure CI secrets. Until then, release is **not** Store-submission ready. |
| F-03 | HIGH | Signing pipeline is absent from GitHub Actions. `desktop-release.yml` builds unsigned packages for all platforms and has no `CSC_*` secret wiring, no signature verification, and no signing gate. | `.github/workflows/desktop-release.yml`; no `CSC_LINK`/`CSC_KEY_PASSWORD`/signtool steps. | Add a Windows-only Store release workflow that requires signing secrets, signs all PE files and installers, verifies signatures, and refuses to publish unsigned artifacts. |
| F-04 | HIGH | Version metadata is 1.0.1 throughout; target is 1.0.2. | `package.json`, `package-lock.json`, `js/state.js` `APP_VERSION`, `index.html`, `CITATION.cff`, docs. | Bump package/app/installer metadata and current-version docs to 1.0.2; keep v1.0.0/v1.0.1 history immutable. |
| F-05 | MEDIUM | Documentation is stale about update behavior and repository status. | `PRIVACY.md` says update channel is "optional" and "live channel is not configured"; `desktop/update-config.json` already configures `gytech2026/GYTech-PatientSim-Pro`, and the main process checks `releases/latest` automatically after startup when enabled. `SUPPORT.md` still says repository URL is unconfirmed and no stable release published. | Synchronize privacy/support/security/update docs with actual runtime configuration and published v1.0.1 release; keep v1.0.2 status truthful while unpublished. |
| F-06 | MEDIUM | No verified privacy/security/support contact details. | `SECURITY.md` uses `[GYTECH_SECURITY_CONTACT]` placeholder; `SUPPORT.md` says no confirmed URL/contact; no official email/phone/address invented. | Owner supplies verified contact details before Partner Center submission; do not fabricate. |
| F-07 | MEDIUM | IPC handlers do not explicitly validate the sender frame. | `desktop/main.cjs` `registerIpcHandlers()` accepts `gytech:*` invokes without checking `event.senderFrame.url`; renderer is sandboxed and only loads `app://gytech/`. | Add sender-origin validation as defense in depth; preserve sandbox/contextIsolation/nodeIntegration off. |
| F-08 | LOW | No automated Windows installer QA script exists in the repository. | `scripts/` has desktop smoke/checksum/validation scripts; MSI/NSIS install/upgrade/uninstall tests were historical manual work. | Add and run a reproducible Windows QA script; record actual results and limitations. |
| F-09 | INFO | Update system is notify-only (no auto-install / no electron-updater). | `desktop/main.cjs` `fetchLatestRelease()` uses GitHub Releases API; `desktop/update-utils.cjs`; no `electron-updater` dependency; `publish: null`; `docs/UPDATE_SYSTEM.md`. | Keep Notify Then Download policy; do not add automatic installation. Store MSI/EXE updates are manual. |
| F-10 | INFO | Architecture is Windows x64 only in build config; Linux/macOS targets exist but are unbuilt/unverified. | `electron-builder.yml`; `README.md`; prior test evidence. | Build and verify Windows x64 only for Store; do not claim Linux/macOS/Windows 10/accessibility compliance. |
| F-11 | INFO | Existing v1.0.1 tests are synthetic update tests, not live channel tests; a live GitHub Release update flow has not been end-to-end exercised. | `docs/UPDATE_SYSTEM.md`, `tests/desktop-harness.js`, `TESTING_REPORT.md`. | Document limitation; only exercise live channel against a published release when available. |
| F-12 | INFO | `dist/` and `release/` are git-ignored build outputs. | `.gitignore`; existing `dist/`, `release/`. | Stage v1.0.2 submission artifacts under `dist/microsoft-store/v1.0.2/` locally; do not commit binaries. |

---

## 5. Application security baseline (observed before changes)

`desktop/main.cjs`:

- `contextIsolation: true`, `nodeIntegration: false`, `sandbox: true`,
  `webSecurity: true`, `allowRunningInsecureContent: false` on the BrowserWindow.
- Renderer served from custom `app://gytech` protocol with path allowlist and CSP:
  `default-src 'self'`, `script-src 'self'`, `object-src 'none'`, `base-uri 'none'`,
  `frame-ancestors 'none'`, `connect-src 'self'`.
- `setPermissionRequestHandler` denies requests and `setPermissionCheckHandler` returns false;
  `Permissions-Policy` header denies camera/microphone/geolocation/USB.
- `will-navigate` blocks non-`app://gytech` navigation; `setWindowOpenHandler` denies new
  windows; external links are opened only for HTTPS `github.com`/`www.github.com`.
- Preload exposes frozen least-privilege bridge (`getAppInfo`, `checkForUpdates`,
  `openExternal`, `openLogs`, `log`, two IPC event subscriptions).
- Update metadata fetched only from `https://api.github.com/repos/gytech2026/GYTech-PatientSim-Pro/releases/latest`,
  limited to 1 MiB, 15 s timeout, stable semver / non-draft / non-prerelease validation,
  official HTTPS GitHub release-page URL required. No auto-download/execute.
- Logs: `%APPDATA%\GYTech PatientSim Pro\logs\patientsim-pro.log`; technical lines only;
  renderer log messages are length-limited (4000 chars) and level-filtered.
- No telemetry, analytics, GYTech backend, accounts, or remote runtime assets.
- Pre-existing simulator functionality, data model, deterministic security settings are to be preserved.

**Residual risks to verify during security audit:** IPC sender validation (F-07), log
redaction/limiting, update redirect handling, absence of remote content, file path handling,
and that packaging changes do not relax any setting.

---

## 6. Microsoft Store requirements checked against current official documentation

Sources fetched 2026-12-20 (Learn pages last updated 2026-08-24, plus publish guide 2026-12-04):

- [Publish your first Windows app](https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/publish-first-app)
  — MSI/EXE Store submissions still require signing the installer and its PE files with a
  certificate chaining to a CA in the Microsoft Trusted Root Program; self-signed certificates
  are not acceptable. Store MSI/EXE updates are manual (Store does not push updates for
  MSI/EXE apps).
- [App package requirements for MSI/EXE app](https://learn.microsoft.com/en-us/windows/apps/publish/publish-your-app/msi/app-package-requirements)
  — installer binary must be `.msi` or `.exe`; binary and all PE files digitally signed with a
  CA-trusted certificate; versioned download URL that must not change after submission;
  silent install required (UAC allowed); standalone/offline installer, not a downloader.
- [The app certification process for MSI/EXE app](https://learn.microsoft.com/en-us/windows/apps/publish/publish-your-app/msi/app-certification-process)
  — HTTPS package URL; immutable versioned package URL; malware scan; silent install without
  UI; standard user install; Start Menu/Add-Remove Programs metadata; clean uninstall;
  standalone/offline installer; no bundleware; declare non-Microsoft drivers/NT services;
  privacy policy URL where required; do not declare accessibility without testing.
- [Create an app submission for your MSI/EXE app](https://learn.microsoft.com/en-us/windows/apps/publish/publish-your-app/msi/create-app-submission)
  — Package URL, architecture, silent installer parameters, language, and EXE/MSI app type are
  required on the Packages page; Store listing requires description, >=1 screenshot, 1:1 box art,
  license terms; support/contact fields dependent on account type.

> The three URLs in the original task brief currently return HTTP 404 on Microsoft Learn. The
> active canonical pages above were used instead; the requirements are the same and current.

---

## 7. Audit conclusion

**Status at audit start: BLOCKED for Microsoft Store submission.**

- The most important hard gate is **F-01/F-02: no trusted code-signing certificate**, therefore
  v1.0.1 artifacts and any locally produced v1.0.2 artifacts cannot satisfy the Store's
  mandatory signing requirement.
- Engineering work for v1.0.2 (version sync, packaging, QA automation, documentation,
  security hardening, signing pipeline, handoff documents) can proceed and must be completed
  before requesting the certificate/owner action.
- No Microsoft Partner Center account was accessed, no Store submission was made, and no
  Microsoft approval is claimed.
