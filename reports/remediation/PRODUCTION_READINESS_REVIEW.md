# Production Readiness Review — GYTech PatientSim Pro v1.0.2 / PR #7

> **Historical pre-release review — status superseded.** Current status: v1.0.2 is
> **published stable on GitHub Releases** and the Microsoft Store listing is
> **live and available now** at <https://apps.microsoft.com/detail/9NQHGDWGPKBX>. See
> [`POST_RELEASE_STATUS_UPDATE.md`](POST_RELEASE_STATUS_UPDATE.md).

**Date:** 2026-12-20 (Asia/Singapore)
**Scope:** targeted security/readiness review of the Electron desktop shell,
installer preparation, update mechanism, privacy behavior and medical-safety
messaging after the Electron 45.8.2 upgrade.
**Overall:** **PARTIALLY COMPLETE** — engineering controls and local tests pass;
trusted signing, publication, Partner Center certification and several
platform/accessibility tests are **BLOCKED / NOT EXECUTED**. This is not a
"production ready" claim.

---

## A. Electron security

| Area | Evidence / finding | Status |
|---|---|---|
| BrowserWindow isolation | `contextIsolation: true`, `nodeIntegration: false`, `sandbox: true`, `webSecurity: true`, `allowRunningInsecureContent: false`; preload path fixed to `desktop/preload.cjs` | PASS |
| Preload exposure | Frozen `contextBridge` bridge exposes only `getAppInfo`, `checkForUpdates`, `openExternal`, `openLogs`, `log` and main→renderer `onShowAbout`/`onCheckUpdates`; no `ipcRenderer`, `require`, `fs`, `child_process` or generic channel API | PASS |
| IPC trust boundaries | All `ipcMain.handle` handlers (`get-app-info`, `check-updates`, `open-external`, `open-logs`, `log`) call `assertTrustedIpcSender`; requires `event.sender === mainWindow.webContents` and `event.senderFrame.url` prefix `app://gytech/`; rejects/logs otherwise. Throwing on untrusted sender is fail-closed. | PASS |
| Local protocol | `app://gytech/` registered privileged; host must match; path allowlist only `/index.html`, `/css/`, `/js/`, `/assets/`; `decodeURIComponent` errors handled; resolved path must stay under `APP_ROOT`; no directory listing; CSP/nosniff/referrer/frame headers added | PASS |
| Renderer isolation | CSP: `default-src 'self'`, `script-src 'self'`, `connect-src 'self'`, `object-src 'none'`, `base-uri 'none'`, `frame-ancestors 'none'`; renderer makes no remote runtime requests | PASS |
| Navigation / windows / webviews | `will-navigate` allows only same app origin; other URLs cancelled; `setWindowOpenHandler` always denies new windows; `will-attach-webview` prevented; external links opened only if `https:` and hostname in `github.com`/`www.github.com` | PASS |
| External URL handling | `isSafeExternalUrl` checks parsed protocol + hostname allowlist; renderer cannot pass arbitrary schemes/hosts; denials logged and returned as non-fatal result | PASS |
| Permissions | Request handler logs and denies all; check handler false; spellchecker disabled; CSP Permissions-Policy additionally restricts camera/mic/geolocation/USB | PASS |
| Electron 45 hardening review | Current Electron docs recommendations reviewed: context isolation, no Node in renderer, sandbox, CSP, permission denial, navigation restrictions, no remote content, validate sender, no shell injection in `openExternal`, no `webSecurity` disable, no remote module; all aligned. No security setting was weakened to obtain tests/CI. | PASS |
| Residual | This is a self-review, not an independent penetration test. No certificate exists so signed-build tamper/integrity behavior is unverified. Electron 45.8.2 support ends 2027-04-27 and needs future upgrade planning. | PARTIALLY COMPLETE |

Electron was upgraded from EOL 34.1.1 to supported **45.8.2** (Chromium 156);
details/test evidence in [`ELECTRON_UPGRADE_REPORT.md`](ELECTRON_UPGRADE_REPORT.md).

---

## B. Installer security

- **Format:** primary MSI (WiX, per-user, x64; Summary Template `x64;1033`) and
  secondary NSIS Setup EXE (x86 bootstrapper installing x64 app, with x86
  `elevate.exe` helper). Portable ZIP is not a Store package.
- **Payload discovery:** MSI File table inspected (73 rows) — x64 PE only:
  `GYTech PatientSim Pro.exe` (FileVersion 1.0.2.0), `d3dcompiler_47.dll`,
  `dxcompiler.dll`, `ffmpeg.dll`, `GYTech PatientSim Pro_wer.dll`,
  `vk_swiftshader.dll`, `vulkan-1.dll`; `elevate.exe` not in MSI.
- **Silent install/uninstall:** real `msiexec /i … /qn /norestart` and `/x … /qn
  /norestart`; NSIS `/S` install/uninstall; all passed in final QA (72/72).
- **Upgrade:** MSI 1.0.1 → 1.0.2 single ARP entry at `1.0.2.0`, upgraded EXE
  version correct, user-data marker preserved, smoke launch passes.
- **Per-user operation:** ARP entry under current user; MSI properties
  `ALLUSERS=2`, `MSIINSTALLPERUSER=1`, `WixPerUserFolder`; no elevation prompt
  observed in silent per-user QA.
- **User data preservation:** marker under `%APPDATA%` survives MSI uninstall,
  reinstall, NSIS uninstall; QA removes marker and leaves user-data directory.
- **Untrusted installer rejection:** Authenticode gate refuses unsigned artifacts
  (`verify-signatures.ps1 -RequireSigned` exit 1, stage `--require-signed` exit 1,
  release gate rejects hash-consistent unsigned manifest). However **trusted
  signing is missing**, so the final installer is not yet acceptable for Store.
- **Startup persistence:** QA found no Windows services and no Run-key entries;
  no startup registration added. User-initiated launch only (aside from
  installer's normal shortcut creation).
- **Custom actions:** structurally inspected MSI CustomAction table contains only
  UI/`runAfterFinish` entries; no download/script custom action. Offline
  capability is structural; physical adapter disconnect not tested.
- **Residual:** unsigned MSI/EXE; SmartScreen may warn; Windows 10, separate
  standard-user account, elevated/enterprise deployment and Windows Installer
  repair were not exercised. **PARTIALLY COMPLETE / BLOCKED on signing.**

---

## C. Update mechanism

| Requirement | Implementation / finding | Status |
|---|---|---|
| Official repository | `desktop/update-config.json`: `gytech2026/GYTech-PatientSim-Pro`; configured endpoint `https://api.github.com/repos/gytech2026/GYTech-PatientSim-Pro/releases/latest` | PASS |
| Transport | Main process `net.fetch` HTTPS GET, 15 s AbortController timeout, JSON body size cap 1 MiB, redirect `follow`; no renderer fetch | PASS (residual: follows GitHub redirects under `net.fetch`; no cert pinning — standard OS TLS trust) |
| Headers/data sent | `Accept: application/vnd.github+json`, `User-Agent: GYTech-PatientSim-Pro/<version>`, `X-GitHub-Api-Version: 2022-11-28`; no account/token/cookie/patient data | PASS; matches `PRIVACY.md` |
| Error/rate-limit handling | 404 → no-release message; 403/429 → temporary rate-limit message; other HTTP/network/timeout/invalid JSON/oversize → non-blocking error; app remains usable; single-flight prevents concurrent checks | PASS |
| Metadata validation | `validateRelease` verifies stable semver release, required fields, official GitHub HTTPS release URL, release notes truncation to config max; draft/prerelease/invalid versions rejected | PASS (unit/desktop harness scenarios) |
| Version comparison | `compareVersions` semver comparison; up-to-date/update-available/no-release/offline scenarios tested with synthetic bridge | PASS |
| User confirmation | Update modal shows version/notes; no silent installation; notify-then-download | PASS |
| No automatic execution/installation | No auto-download of installer or `shell.openPath`/spawn of downloaded file; actions only open GitHub release page via allowlisted `shell.openExternal` after user action | PASS |
| Scheduling | Enabled by default; initial check after short delay, every 6 hours while enabled, manual Check Now; disable option stops automatic checks (manual still available); 24 h Remind Later; persisted setting | PASS by code + desktop tests/UI; live published-release flow NOT EXECUTED (no v1.0.2 release) |
| Residual | Official GitHub endpoint availability/rate limits are external; live update flow against a published v1.0.2 release untested (cannot publish). | NOT EXECUTED for live release |

---

## D. Privacy

`PRIVACY.md` was verified against implementation:

- **Network:** renderer is local-only (`connect-src 'self'`, no remote assets).
  The only automatic network request is the main-process GitHub Releases API GET
  described above; only after user action are official GitHub HTTPS pages opened
  in the default browser. No telemetry, analytics, ads, remote fonts/runtime
  scripts, accounts or GYTech backend exist in the inspected code.
- **Data sent:** standard GitHub API headers and app version User-Agent only; no
  simulation/patient data, account or token. GitHub independently may log IP,
  request time, headers/path under its own policy; GYTech does not receive those
  logs. This matches the policy text.
- **Local data:** settings, history, scenarios, custom patients, window state and
  logs are stored under the app user-data directory (`%APPDATA%\GYTech PatientSim
  Pro`); logs at userData/logs. Export/import is user-initiated local files.
  No telemetry uploads.
- **Disclosure clarity:** policy states default-on update checking, six-hour
  interval, manual Check Now, disable behavior, exact endpoint/headers,
  non-transmitted data, GitHub independent logging and notify-then-download.
- **Publication:** v1.0.2 policy is publicly available on the release branch and
  was fetched HTTP 200; public `main` still serves the older v1.0.1 policy.
  Owner must merge/publish and verify the canonical main URL before Partner
  Center entry. Contact placeholders (`[GYTECH_PRIVACY_CONTACT]`,
  `[GYTECH_SECURITY_CONTACT]`) remain and no contact was invented.
- **Status:** content/implementation consistency **PASS on branch**; canonical
  publication **PARTIALLY COMPLETE / owner action**; no claim that `main` is
  already updated.

---

## E. Medical safety disclaimer

- Existing educational simulation disclaimer is preserved and no simulation
  behavior was altered except Electron compatibility/test harness changes.
- Source headers and project docs continue to identify the product as
  educational simulation software only; it does not claim to be a medical device
  or a substitute for clinical training, professional judgment or real emergency
  equipment. No new clinical claims were introduced in this remediation.
- **Status:** PASS (reviewed preserved content; not a regulatory/legal
  certification).

---

## F. Additional production-readiness findings

1. **Release workflow bug found and fixed (high, non-security):** publish step's
   release-notes path used `$tag` leading to `RELEASE_NOTES_vv1.0.2.md`; corrected
   to `$version`. See [`MICROSOFT_STORE_WORKFLOW_AUDIT.md`](MICROSOFT_STORE_WORKFLOW_AUDIT.md).
2. **No tag/release created; v1.0.1 untouched:** owner actions remain; v1.0.2 is
   unpublished.
3. **Dependency audit redesign:** Security workflow no longer uses `|| true`;
   complete tree + production + Electron runtime gates now fail closed, evidence
   uploaded. Current audit: 0 critical / 0 high / 12 moderate dev-only; Electron
   audits clean. See [`DEPENDENCY_SECURITY_AUDIT.md`](DEPENDENCY_SECURITY_AUDIT.md).
4. **Signing status:** still **BLOCKED** — 1 Microsoft DLL valid, 9 unsigned
   (final artifact list in `reports/microsoft-store/SIGNATURE-REPORT.md`).
5. **Tests not executed:** Windows 10, separate standard-user account installer
   QA, physical offline adapter disconnect, accessibility audit, real signed
   build verification, live v1.0.2 update flow, Microsoft Partner Center
   certification, Windows Store actual submission.

---

## G. Readiness summary

| Area | Status |
|---|---|
| Electron security controls | PASS (reviewed; not independent audit) |
| Electron runtime support/security | PASS — 45.8.2 supported, no Electron audit advisories |
| Installer QA local | PASS — 72/72 on final build |
| Installer trusted signing | **BLOCKED** — no certificate |
| Update mechanism | PASS for local/tested behavior; live release flow NOT EXECUTED |
| Privacy branch consistency | PASS; canonical main publication pending owner |
| Medical-safety disclaimer | PASS preserved |
| Windows 10 / standard-user / accessibility | NOT EXECUTED |
| Microsoft Store certification | NOT EXECUTED — blocked on signing/owner |
