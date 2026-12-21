# Electron Runtime Upgrade Report — GYTech PatientSim Pro v1.0.2

> **Historical pre-release snapshot — status superseded.** Current status:
> v1.0.2 is **published stable on GitHub Releases**; its GitHub installers remain
> unsigned. The Microsoft Store listing is **live and available now** at <https://apps.microsoft.com/detail/9NQHGDWGPKBX>. See
> [`POST_RELEASE_STATUS_UPDATE.md`](POST_RELEASE_STATUS_UPDATE.md).

**Status:** PASS (Electron upgrade and compatibility validation complete; trusted signing and Store submission remain blocked by missing certificate)
**Date:** 2026-12-20 (Asia/Singapore)
**Branch:** `release/microsoft-store-v1.0.2` — PR #7
**Base preparation commit:** `47ae96ad53526d4b1f5c998d2c72163c02a31d81`
**Upgrade commit:** `ce463878adf1ed6e49e207c0e363cfc7a6b696b3`

---

## 1. Previous and new runtime

| Item | Before | After |
|---|---|---|
| Electron | **34.1.1** (end-of-life 2025-06-23) | **45.8.2** |
| Chromium | 132 | **156** |
| Bundled Node.js | 20.18.1 | **24.22.0** |
| Release publication | old, unsupported | **2026-12-18** (stable, not prerelease) |
| Support status | EOL; no longer among supported lines | **Stable**, supported until **2027-04-27** |
| Supported major lines at review | — | 43, 44, 45 (installed 45 is the latest stable line) |
| electron-builder | 26.18.1 | 26.18.1 (compatible; full Windows build passed) |
| Node.js build host | 24.22.1 / npm 11.12.1 | unchanged |

### Official sources consulted

- Electron release schedule (live, fetched by the audit script):
  <https://releases.electronjs.org/schedule.json> — 45.0.0 is `stable`,
  stableDate 2026-10-20, eolDate **2027-04-27**, Chromium 156, Node 24.22.0;
  34.0.0 is EOL (2025-06-23).
- Electron support timeline:
  <https://www.electronjs.org/docs/latest/tutorial/electron-timelines>
- Electron v45.8.2 release (published 2026-12-18T04:10:59Z, not draft/prerelease):
  <https://github.com/electron/electron/releases/tag/v45.8.2>
- Electron security guidance reviewed:
  <https://www.electronjs.org/docs/latest/tutorial/security>
- npm registry: `npm view electron version` returned **45.8.2** at
  implementation time; `npm view electron-builder version` returned 26.18.0
  while installed pin 26.18.1 was retained and validated by a real build.
- npm/GitHub Advisory Database via `npm audit --json` (live).

No prerelease, beta, nightly or EOL Electron was selected. Electron 34 was not
retained as a fallback to obtain passing tests, and no security check was
disabled to obtain a green result.

---

## 2. Files and Electron-dependent surfaces audited

- `package.json`, `package-lock.json` (exact Electron pin, lockfile v3, scripts,
  overrides).
- `electron-builder.yml` — Windows signing config (`signExts: [.exe, .dll]`,
  SHA-256, RFC 3161 timestamp), MSI/NSIS/portable targets and file inclusion.
- `desktop/main.cjs` — BrowserWindow/webPreferences, `app://` scheme registration
  and protocol handler, permission handlers, navigation/new-window/webview
  restrictions, external URL allowlist, IPC sender validation, update checker
  (`net.fetch`), logging and smoke path.
- `desktop/preload.cjs` — frozen least-privilege `contextBridge` API; no Node
  objects or unrestricted `ipcRenderer` exposed.
- `desktop/update-config.json`, `desktop/update-utils.cjs` — official repository,
  stable-release validation and version comparison.
- All Electron-dependent harnesses: `tests/electron-harness.js`,
  `interactive-harness.js`, `deep-tests.js`, `ui-harness.js`,
  `desktop-harness.js`, `tests/run-electron-test.mjs`, preload and smoke path.

### Security configuration preserved (verified in code and tests)

| Control | Verified state |
|---|---|
| `contextIsolation` | `true` |
| `nodeIntegration` | `false` |
| Renderer sandbox | `true` in production `BrowserWindow` (`desktop/main.cjs`); harnesses use `sandbox: false` only for test injection |
| `webSecurity` / insecure content | `webSecurity: true`; `allowRunningInsecureContent: false` |
| Preload | Frozen bridge exposing only app-info, update-check, allowlisted external-open, logs, logging and main→renderer event subscriptions |
| Protocol | Privileged `app://` scheme, host+path allowlists (`/index.html`, `/css/`, `/js/`, `/assets/`), `path.resolve` containment, no arbitrary filesystem reads; `X-Content-Type-Options`, `Referrer-Policy`, `X-Frame-Options: DENY`, restrictive CSP (`default-src 'self'`, `script-src 'self'`, `connect-src 'self'`, `object-src 'none'`, `frame-ancestors 'none'`) |
| Navigation / windows | `will-navigate` blocks non-app URLs; `setWindowOpenHandler` always returns `deny`; links open externally only for HTTPS `github.com`/`www.github.com`; `will-attach-webview` prevented |
| Permissions | All permission requests denied; permission check handler false; spellchecker disabled |
| IPC trust boundary | Every `ipcMain.handle` calls `assertTrustedIpcSender`: sender must be the main window's `webContents` and frame URL must start `app://gytech/`; untrusted requests logged and rejected |
| Update delivery | Notify-then-download only: main process GETs the official GitHub Releases API (15 s timeout, response size cap, stable semver validation), renderer shows notice, external links restricted to GitHub; no auto-download/execute/install |
| Update scheduling/rate limit | Single-flight main-process guard; renderer default-on six-hour schedule + manual check; 403/429 shows rate-limit message; 404/no-release, invalid JSON/metadata, timeout/offline are non-blocking |
| Network exposure | Only main-process GitHub API request (`Accept`, app User-Agent, `X-GitHub-Api-Version`) and user-initiated opening of GitHub HTTPS pages; renderer makes no remote requests (`connect-src 'self'`). No telemetry/account/token/patient data. Consistent with `PRIVACY.md` |

No application simulation-logic changes were required for Electron 45. The
production Electron security configuration was not weakened.

---

## 3. Dependencies changed

| Dependency | Before | After | Notes |
|---|---|---|---|
| `electron` (exact, devDependency but bundled runtime) | 34.1.1 | **45.8.2** | Removed Electron high advisory entry; removes `extract-zip` from tree |
| `extract-zip` | 2.0.1 (via Electron install) | removed | No longer present in `npm ls` / audit |
| `cross-spawn` (dev-only via electron-builder) | 7.0.6 | 7.1.2 (already in prior fix) | Critical/high findings removed |
| `tar` (dev-only via electron-builder/app-builder-lib/node-gyp) | 7.5.24 | **8.1.10** via exact `overrides` | Resolved the last high advisory; bounded dev-only major override validated by full `npm ci`, rebuild, smoke and QA. Not shipped in app. If upstream electron-builder compatibility changes, remove/re-evaluate override. |
| `electron-builder` | 26.18.1 | 26.18.1 | Kept; Windows build verified with Electron 45 and tar override |
| Other electron-builder transitives | — | unchanged | 12 moderate build-tooling advisories tracked; not shipped |

`package-lock.json` regenerated and `npm ci` reproduced the tree (305 packages
after upgrade/removal; `npm ls` verified Electron 45.8.2, electron-builder
26.18.1, tar 8.1.10, no extract-zip).

---

## 4. Breaking changes / incompatibilities encountered and fixed

All incompatibilities were **test-harness only**; no production renderer logic was
changed for compatibility.

1. **`capturePage()` requires a live display surface in Electron 45.** After the
   longer suites (or when another window covered the harness), screenshot capture
   threw `Current display surface not available for capture` (and once
   `UnknownVizError`). Fix: harness windows set `alwaysOnTop`, show/focus and
   disable native occlusion/background throttling; evidence screenshots still
   written. No screenshot assertion was removed.
2. **Slow rAF on this Windows host** (Chromium 156, software/limited GPU):
   diagnostics showed ~158 frames over the deep run (capped `dt` 0.1 s means
   charge/NIBP simulation-time waits ran far slower than real time) and the
   desktop harness read `--` before first paint. Fixes:
   - deep harness: smaller logic viewport, foreground/occlusion switches, bounded
     condition polling + deterministic stepping through the real
     `physiology.update`/`defibrillator.tick` functions for charge/NIBP/disarm/
     sepsis waits;
   - interactive harness: deterministic stepping via real
     `physiology.update`, `defibrillator.tick`, `waveform.generate`,
     `alarm.evaluate(true)` for simulation-time checks;
   - UI harness: deterministic physiology stepping + polling for the CPR modal
     count; foreground window;
   - desktop/load harness: poll for first rendered vitals instead of fixed sleeps.
   Assertions and expected outcomes are unchanged; all 75 checks pass.
3. **Electron 45 runtime payload changes.** MSI payload no longer contains
   `libEGL.dll`/`libGLESv2.dll`; it adds `dxcompiler.dll` and
   `GYTech PatientSim Pro_wer.dll`. `verify-signatures.ps1` discovers all packaged
   PE files (total remains 2 installers + 8 PE); reports/docs updated. No
   hard-coded obsolete DLL list remains in the gate.
4. **Artifact sizes changed** (expected due to Chromium 156). Final hashes are in
   `docs/RELEASE_NOTES_v1.0.2.md`, `PARTNER_CENTER_HANDOFF.md`, and the
   remediation final report. `electron-builder` still logged
   `no code signing certificate configured, signing is skipped` because no
   trusted certificate exists; this is recorded as a blocker, not worked around.
5. No change needed to `app.requestSingleInstanceLock`, `protocol.handle`,
   `net.fetch`, `session.setPermission*`, `shell.openExternal`, menu/tray,
   preload or update metadata behavior; desktop harness (24 checks), protocol/
   CSP tests and update checker scenarios pass on 45.8.2.

---

## 5. Compatibility and test results

| Check | Result | Evidence |
|---|---|---|
| `npm ci` | **PASS** | 305 packages installed from final lockfile with override; exit 0 |
| `npm run validate` | **PASS** | 19 checks passed, 0 failed, 0 warnings |
| `npm run check:secrets` | **PASS** | No common secret signatures in tracked text files |
| `npm test` | **PASS, exit 0** | Cold load (no page errors/failed requests), interactive **21/21**, deep **12/12**, UI **18/18**, desktop **24/24** = 75 checks |
| Desktop smoke (`npm run desktop:smoke -- release/win-unpacked/...`) | **PASS** | `aboutVersion 1.0.2`, no `bootError`, smoke `pass: true` |
| IPC sender validation / preload boundary | **PASS** | Desktop 24-check harness incl. untrusted/missing bridge, IPC rejection path; code inspection of `assertTrustedIpcSender` |
| Update checker tests (offline/up-to-date/no-release, synthetic bridge) | **PASS** | Desktop harness; no real GitHub release contacted |
| Protocol/CSP tests | **PASS** | Security/load harness + code inspection (`app://` containment, CSP, navigation/permissions) |
| Windows installer build (MSI, NSIS, ZIP) | **PASS** | `npm run desktop:build:win` exit 0; electron-builder 26.18.1 with Electron 45.8.2; unsigned local build |
| Windows installer QA | **PASS 72/72** | Final build after commit `ce46387`; see `reports/microsoft-store/QA_INSTALLER_RESULTS.json` |
| Complete dependency audit | **PASS** | 0 critical, 0 high, 12 moderate dev-only; Electron runtime supported and no Electron audit entry; no exceptions; see `DEPENDENCY_SECURITY_AUDIT.md` |

**Final artifact digests (final clean rebuild from `ce46387`):**

| Artifact | Bytes | SHA-256 |
|---|---:|---|
| `release/GYTech-PatientSim-Pro-x64-v1.0.2.msi` | 127,676,416 | `eb177da94dab179f732f21913058a8d76efc64c84ac1218691b874316b76f091` |
| `release/GYTech-PatientSim-Pro-Setup-v1.0.2.exe` | 121,755,035 | `bcd3227594aa7ffe5632c8425ef4d189df918c75f0d7d0ca2e38faede4021b59` |
| `release/GYTech-PatientSim-Pro-Portable-v1.0.2.zip` | 153,687,719 | `c93a7e0a38ce695dd596fdc12c0cb7122fbfe058852fa6dea38e045fa564c363` |

These artifacts are **unsigned**; no signed artifact was produced or claimed.

---

## 6. Remaining known limitations / risks

- **No trusted code-signing certificate** is available; signing, timestamp and
  chain validation on our own build are not exercised. Authenticode gate still
  reports **1 valid pre-signed Microsoft DLL / 9 NotSigned**; Store submission is
  **BLOCKED** pending trusted signing (not an Electron defect).
- **Windows 10** was not tested; only Windows 11 Home x64 (10.0.26300) was
  exercised. Standard-user separate-account install, accessibility audit,
  physical adapter disconnect and live published-release update flow were not
  executed.
- **12 moderate npm audit advisories** remain in electron-builder's dev/build
  tooling chain (`@electron/asar`, `@electron/universal`, `app-builder-lib`,
  `dmg-builder`, `electron-builder`, `electron-builder-squirrel-windows`,
  `electron-winstaller`, `glob`, `minimatch`, `rimraf`, `semver`, `temp`); none
  ship in the installed application, none are high/critical, and no exceptions are
  used for critical/high. Upstream remediation depends on electron-builder
  releases; do not force downgrades. Re-run the audit gate each release.
- The dev-only `tar` 8.1.10 override is outside electron-builder 26.18.1's
  declared `^7.5.7` range. It was verified by install, build, smoke and QA; keep
  it under review when upgrading electron-builder.
- Linux/macOS v1.0.2 packages were not built/verified. Electron 45 EOL is
  2027-04-27; schedule a future upgrade before then.
- No Microsoft Store certification/approval or production readiness is claimed.

---

## 7. Conclusion

**PASS** for the Electron runtime upgrade objective. Electron is on a verified,
supported stable release (45.8.2), the old EOL runtime findings are removed, all
mandatory local tests and Windows installer QA pass, and no safeguard was
weakened. Signing remains **BLOCKED** separately.
