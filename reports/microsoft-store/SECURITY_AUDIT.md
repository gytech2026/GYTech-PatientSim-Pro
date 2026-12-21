# Desktop Security Audit — GYTech PatientSim Pro v1.0.2

> **Historical pre-release audit — status superseded.** Current status: v1.0.2 is
> **published stable on GitHub Releases** and the Microsoft Store listing is
> **live and available now** at <https://apps.microsoft.com/detail/9NQHGDWGPKBX>. See
> [`POST_RELEASE_STATUS_UPDATE.md`](../remediation/POST_RELEASE_STATUS_UPDATE.md).

**Audit date:** 2026-12-20 (Asia/Singapore)
**Scope:** Electron desktop shell (`desktop/main.cjs`, `desktop/preload.cjs`,
`desktop/update-utils.cjs`, `desktop/update-config.json`), preload bridge, renderer
CSP/navigation, update checker, logging/local data, packaging config, and the
Windows v1.0.2 package.
**Method:** source review plus existing automated tests, packaged smoke launch,
and a local Windows 11 x64 install run. This was not a penetration test or a
formal certification.

> Overall application-security posture: **PASS for the reviewed controls, with
> one defense-in-depth fix applied in v1.0.2.** Microsoft Store submission is
> **BLOCKED by code signing and release gates, not by an identified critical
> application-code defect.** See the signing report for the release gate.

---

## 1. Security controls verified in source

| Control | Status | Evidence |
|---|---|---|
| `contextIsolation: true` | PASS | `createWindow()` webPreferences in `desktop/main.cjs` |
| `nodeIntegration: false` | PASS | same |
| `sandbox: true` for renderer | PASS | same; packaged smoke and installer QA launched the sandboxed app |
| `webSecurity: true`, `allowRunningInsecureContent: false` | PASS | same |
| DevTools disabled in packaged builds | PASS | `devTools: !app.isPackaged`; `before-input-event` blocks F12/Ctrl+Shift+I when packaged |
| Renderer served from custom `app://gytech` protocol | PASS | `protocol.handle(APP_SCHEME, ...)`; `handleAppProtocol` restricts host and allowed asset paths |
| Path traversal guard | PASS | protocol handler resolves path below `APP_ROOT` and rejects `..` traversal; URL-decoding failures return 400 |
| Content-Security-Policy | PASS | `default-src 'self'`, `script-src 'self'`, `style-src 'self' 'unsafe-inline'`, `img-src 'self' data:`, `connect-src 'self'`, `object-src 'none'`, `base-uri 'none'`, `frame-ancestors 'none'` |
| Additional headers | PASS | `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`, `X-Frame-Options: DENY`, `Permissions-Policy: camera=(), microphone=(), geolocation=(), usb=()` |
| Permission requests denied | PASS | `session.defaultSession.setPermissionRequestHandler(... callback(false))` and `setPermissionCheckHandler(() => false)` |
| Navigation restricted | PASS | `will-navigate` prevents all non-`app://gytech/` navigation; external open only for HTTPS `github.com`/`www.github.com` |
| New windows denied | PASS | `setWindowOpenHandler` returns `{ action: 'deny' }`; safe external URLs open in system browser |
| Remote content / webview blocked | PASS | `will-attach-webview` prevented; CSP `script-src 'self'`; no remote runtime assets in `index.html`; no CDN scripts/fonts |
| Least-privilege preload | PASS | `desktop/preload.cjs` freezes a bridge exposing only `getAppInfo`, `checkForUpdates`, `openExternal`, `openLogs`, `log`, `onShowAbout`, `onCheckUpdates`; no generic `ipcRenderer` or Node API |
| Explicit IPC channels | PASS | handlers: `gytech:get-app-info`, `gytech:check-updates`, `gytech:open-external`, `gytech:open-logs`, `gytech:log` |
| IPC sender validation | **PASS (hardened in v1.0.2)** | `assertTrustedIpcSender(event)` requires `event.sender === mainWindow.webContents` and `event.senderFrame.url` starting with `app://gytech/`; untrusted calls log a warning and throw |
| External URL allowlist | PASS | `isSafeExternalUrl`: HTTPS only, host `github.com` or `www.github.com`; preload `openExternal` passes through the same main-process check |
| Update metadata validation | PASS | `desktop/update-utils.cjs` `validateRelease`: non-draft, non-prerelease, stable semver tag, official HTTPS GitHub release URL; main process additionally limits response to 1 MiB and 15 s timeout |
| Update transport | PASS | main-process `net.fetch` only to `https://api.github.com/repos/gytech2026/GYTech-PatientSim-Pro/releases/latest`; no credentials/token sent; release page opened only after user action |
| No automatic update execution | PASS | no `electron-updater`, no auto-download/install; opens GitHub release page in default browser; Notify Then Download preserved |
| Update duplicate checks | PASS | renderer `this.checking` guard and main-process `updateCheckInFlight` single-flight; covered by desktop test |
| Secrets in logs / telemetry | PASS (reviewed) | no accounts/tokens/analytics; logs contain technical startup/update/renderer messages; no credential values logged; `gytech:log` message is length-limited by preload and sanitised for newlines by `appendLog` |
| Local data storage | PASS | localStorage profile + `%APPDATA%\GYTech PatientSim Pro`; local export/import via renderer; no cloud upload; documented in `PRIVACY.md` |
| Uninstall data retention | PASS | `deleteAppDataOnUninstall: false` (NSIS); MSI QA confirmed `%APPDATA%\GYTech PatientSim Pro` marker preserved across MSI uninstall and upgrade |
| Renderer crash handling | PASS | `render-process-gone` logged; load failures show an error dialog and app remains recoverable |
| Single instance | PASS | `app.requestSingleInstanceLock()`; second instance focuses existing window |

## 2. Change made in v1.0.2

- **IPC sender validation (defense in depth).** Previously `ipcMain.handle`
  callbacks accepted invocations without checking the sender frame. Although the
  renderer is sandboxed, served only from `app://gytech`, and cannot navigate to
  remote content, the handlers now call `assertTrustedIpcSender(event)`. This
  prevents any future frame from invoking external-URL, log, update or app-info
  channels. It does not relax any existing control.

## 3. Security findings and residual risk

| ID | Severity | Finding | Disposition |
|---|---|---|---|
| SEC-01 | INFO | No trusted code-signing certificate; v1.0.2 MSI/EXE/PE files unsigned. | **Release blocker for Microsoft Store** (see `SIGNATURE-REPORT.md`); not an app-code vulnerability. Do not bypass. |
| SEC-02 | LOW | `gytech:log` accepts renderer-supplied messages; renderer is local trusted content but could be a vector if compromised. | Messages are length-limited to 4000 chars by preload, level-filtered, newline-sanitised; sender validation added. No secrets are intentionally logged. Acceptable residual; avoid logging sensitive data in future. |
| SEC-03 | **RESOLVED (upgrade; residual dev-only moderate risk tracked)** | Electron was upgraded from end-of-life 34.1.1/Chromium 132 to supported stable **45.8.2 / Chromium 156** (bundled Node 24.22.0, EOL 2027-04-27). `npm audit` now reports **0 critical, 0 high, 12 moderate**, all in electron-builder build/packaging tooling (not shipped); the Electron runtime entry and `extract-zip` high findings are gone. A bounded dev-only `tar` override (8.1.10) removed the last high and was verified by full Windows rebuild. Production filter (`--omit=dev`) is 0, but Electron runtime is evaluated separately by `scripts/dependency-security-audit.mjs`. | Full regression (75 checks), desktop smoke, installer build and 72/72 installer QA pass on Electron 45. Remaining 12 moderate electron-builder-chain findings are tracked in `reports/remediation/DEPENDENCY_SECURITY_AUDIT.md`; no high/critical exception is used. No Microsoft signing/Store approval is claimed. |
| SEC-04 | INFO | No formal penetration test, threat model, or accessibility audit performed. | Do not claim certification; scope documented in QA report. |
| SEC-05 | INFO | Update API redirect handling uses `redirect: 'follow'` with no credentials; timeout/size limits apply. | No sensitive data is sent; GitHub API is the only metadata origin. Acceptable for public release metadata. |

**No unresolved critical application-code security defect was found in the
reviewed scope.** Microsoft Store submission remains blocked by the mandatory
code-signing gate, and the owner must decide how to handle the older Electron
runtime as a separate dependency-upgrade task.

---

## 4. Verification evidence

- `npm run validate` — 19 checks, 0 failed (includes desktop security invariants
  and JavaScript syntax).
- `npm run check:secrets` — pass (no common secret signatures).
- `npm test` — 75 checks pass: cold load, 21 interactive, 12 deep, 18 UI, 24
  desktop; no page errors/failed requests in cold load.
- `npm run desktop:smoke -- "release\win-unpacked\GYTech PatientSim Pro.exe"` passed
  through installed MSI/NSIS builds in installer QA (72/72 checks); the built
  application reports `updateStatus: "Stable-release update checks are enabled. No
  automatic installation will occur."` and launches with `sandbox: true`.
- No secret values were written into the repository, reports, or build manifest.
