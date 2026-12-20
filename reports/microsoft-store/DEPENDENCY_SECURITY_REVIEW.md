# Dependency Security Review — GYTech PatientSim Pro v1.0.2 (pre-signing)

> **SUPERSEDED — historical pre-upgrade review.** This document analyses Electron
> 34.1.1. Electron was subsequently upgraded to supported stable **45.8.2**
> (Chromium 156) and the current gate is the generated
> [`reports/remediation/DEPENDENCY_SECURITY_AUDIT.md`](../remediation/DEPENDENCY_SECURITY_AUDIT.md).
> The upgrade removed the Electron and `extract-zip` high findings and the
> dev-only `tar` high was resolved with a tested 8.1.10 override. Current audit:
> 0 critical, 0 high, 12 moderate dev-tooling findings. Do not act on the
> "recommended upgrade" text below as if it were still outstanding.

**Date:** 2026-12-20 (Asia/Singapore)  
**Scope:** runtime desktop shell, Electron/Chromium, development/build tooling, and
transitive npm dependencies.  
**Method:** `npm audit`, `npm ls`, official Electron support policy and schedule
(<https://www.electronjs.org/docs/latest/tutorial/electron-timelines>,
<https://releases.electronjs.org/schedule.json> fetched 2026-12-20), advisory
ranges from npm/GitHub Advisory Database.

> No blind major dependency upgrade was performed. One non-breaking lockfile-only
> security fix was applied; Electron remains 34.1.1 and is an **end-of-life
> residual risk** requiring a controlled upgrade decision. No Microsoft approval
> is claimed.

---

## 1. Audit results

### After remediation (current lockfile)

`npm audit`:

| Severity | Count |
|---|---:|
| Critical | **0** (was 1) |
| High | **3** |
| Moderate | 12 |
| Low / info | 0 |
| **Total** | **15** (was 16) |

`npm audit --omit=dev --audit-level=high`: **found 0 vulnerabilities** — all
direct dependencies are declared as `devDependencies`; the browser app has no
runtime npm dependencies. **Caveat:** Electron is declared as a devDependency but
is bundled into the desktop package, so the `--omit=dev` result does **not** mean
the shipped Electron runtime is vulnerability-free.

### Non-breaking remediation applied

`npm audit fix --package-lock-only --ignore-scripts` updated only two transitive
dev-tooling packages in `package-lock.json` (no `package.json` version changed, no
major upgrade, no `--force`):

| Package | Before | After | Scope | Result |
|---|---|---|---|---|
| `cross-spawn` | 7.0.6 | **7.1.2** | dev-only, transitive via `electron-builder` → `app-builder-lib`/`builder-util` | Resolved **critical** GHSA-ghv9-86vm-4v8m and related high advisories; no critical audit findings remain |
| `tar` | 7.5.22 | **7.5.24** | dev-only, transitive via `electron-builder` → `app-builder-lib` → `node-gyp` | Updated within 7.x; **high advisories remain** because fixes require tar 8.x (major, not forced) |

Full regression (`npm test`) and installer QA must be re-run against the updated
lockfile; see the QA report/remediation note. Artifacts were rebuilt after the
lockfile change so the shipped binaries match the final commit.

---

## 2. Classification and applicability

### A. Shipped runtime: Electron 34.1.1 / Chromium 132 / Node 20.18.1 (bundled)

- `electron` is a **direct** dependency (high in npm audit; many advisories).
- **Electron 34 is end-of-life:** official schedule shows 34.0.0 stable
  `2025-01-14`, **EOL `2025-06-23`**. As of this review the supported stable lines
  are **43, 44, 45** (43 EOL 2027-01-05, 44 EOL 2027-03-02, 45 EOL 2027-04-27);
  latest stable npm version is **45.8.2** (Chromium 156 / Node 24.22). The app is
  about 11 major versions behind.
- Advisory classes reported for `<39/41/42` include: use-after-free in permission
  callbacks, offscreen paint, download save dialog, PowerMonitor; context
  isolation bypass via `Function.prototype.bind`; sandboxed iframe/pop-up and
  protocol-handler origin issues; `nodeIntegrationInWorker` scoping; custom
  protocol header/cross-origin issues; parent-process code-sign check spoofing;
  HID/USB permission attribution; SameSite cookie; certificate mitigation, etc.
  Exact advisory list is in the `npm audit --json` output captured in the session
  log; headline Electron advisories include GHSA-h7rp-cf8h-j98x (context-isolation
  bypass, high), GHSA-j84w-jfhq-vhvj (protocol handler cross-origin reads, high),
  GHSA-9qh4-3jw8-366w (webview worker nodeIntegration, high), GHSA-9c8v-cfp5-9885
  and family (use-after-free, high), GHSA-vmqv-hx8q-j7mg (ASAR integrity bypass,
  moderate), GHSA-5rqw-r77c-jp79 (AppleScript injection on macOS, moderate).

**Actual applicability / mitigating controls in this app:**

| Area | App exposure | Residual assessment |
|---|---|---|
| Remote/untrusted web content | No remote pages; renderer served from `app://gytech` local allowlist; CSP `script-src 'self'`, `connect-src 'self'`, no frames/objects; no webviews; no remote runtime assets | Eliminates most iframe/webview/popup/navigation attack paths; context-isolation and protocol-handler advisories still matter if renderer code is compromised |
| Permissions (camera/microphone/geolocation/USB/HID) | All permission requests and checks denied; Permissions-Policy denies them | Permission-callback use-after-free advisories are largely unreachable; USB/HID APIs not used |
| Offscreen rendering / download save dialog / fullscreen callbacks | Offscreen rendering not used; no in-app download manager or `will-download` save dialog; fullscreen is native window toggle | Those specific UAF advisories are not directly reachable; others in the runtime remain |
| AppleScript / macOS-specific items | Windows x64 target only | Not applicable to this release |
| `setAsDefaultProtocolClient`, login item settings, `shell.openPath` with untrusted input, extension APIs, DevTools | Not used; logs path is fixed internal path; DevTools disabled in packaged builds | Advisories for these features are not directly applicable |
| ASAR integrity / local attacker | ASAR packaged; ASAR integrity bypass requires local file modification; code signing/Store delivery would mitigate tampering | Still a reason to prefer a supported runtime |
| Chromium engine | 132 is far behind current Chromium 156 | General browser-engine vulnerabilities are not individually triaged here; unsupported runtime receives no security fixes |

**Conclusion:** Many Electron advisories are not directly reachable because this
app is an offline, local-only simulation with strict CSP/permissions/no webviews/
no remote content, and macOS-only items do not apply to Windows x64. However
**Electron 34.1.1 is unsupported and unpatched since 2025-06-23**, and the
context-isolation/protocol-handler/UAF classes are relevant enough that a
Store-bound release should not ignore them. Treat this as a HIGH residual
dependency risk requiring owner decision and a controlled upgrade before or
alongside signing; do not describe the runtime as current/secure merely because
the app-level controls are strong.

### B. Shipped transitive dependency: `extract-zip` 2.0.1 (high)

- Path: `electron@34.1.1` → `extract-zip@2.0.1` (dev-dependency install script).
- Advisories: symlink path traversal / arbitrary file writes
  (GHSA-jmr9-qjv8-65gv, GHSA-7pqw-9j4j-h8q3).
- **Scope:** used at `npm install`/postinstall time by Electron's install script
  to extract the Electron zip; it is not imported by the application or shipped
  as a runtime module, but a malicious Electron archive could abuse it.
- **Remediation:** comes with Electron upgrade (`npm audit fix --force` proposes
  electron 45.8.2, a semver-major direct upgrade; not forced here). Fetch
  Electron only from the official npm registry with integrity hashes and lockfile.

### C. Development-only tooling / build-time transitive findings

These are **not packaged into the shipped application**:

| Advisory target | Severity | Path / scope | Applicability / note |
|---|---|---|---|
| `tar` 7.5.24 | high (multiple archive extraction/symlink/PAX advisories; fixes need 8.x) | `electron-builder@26.18.1` → `app-builder-lib` → `node-gyp`/direct use | Build-time; operates on dependency archives and build tooling inputs, not untrusted user uploads. Still a build-chain supply-chain risk; monitor for electron-builder compatibility with tar 8.x |
| `@electron/asar`, `@electron/universal`, `app-builder-lib`, `dmg-builder`, `electron-builder`, `electron-builder-squirrel-windows`, `electron-winstaller`, `glob`, `minimatch`, `rimraf`, `semver`, `temp` | moderate | `electron-builder`/`app-builder-lib` dependency tree | Build-time only; `npm audit fix --force` would downgrade/move electron-builder to 25.1.0 (semver-major, not justified); monitor upstream updates rather than forcing |
| `cross-spawn` | **critical (fixed)** | dev build tooling | Updated to 7.1.2; no remaining critical audit finding |

---

## 3. Remediation recommendations (not blindly forced)

1. **Recommended controlled Electron upgrade (owner decision):** move from
   pinned `electron` 34.1.1 to a currently supported stable line — latest stable
   **45.8.2** at this review — or the oldest currently supported line 43.x if a
   smaller jump is preferred, then validate the latest patch for that line. This
   is a semver-major jump across 11 majors and Chromium 132 → 156; it requires:
   - branch and lockfile update only (`electron` exact version to a supported
     patch, `npm install --package-lock-only`, then `npm ci`);
   - full `npm test` (75 checks), `npm run validate`, secret scan;
   - `npm run desktop:build:win` / `desktop:build:store` fresh build;
   - 72-check Windows installer QA (`scripts/windows-store-qa.ps1`) including
     silent MSI install/uninstall/reinstall/upgrade and NSIS `/S`, smoke launch;
   - manual check of CSP, custom `app://` protocol with Electron 45 behavior,
     `session.setPermission*`, preload/sandbox and update flow;
   - artifacts checksums/manifest/signature report regenerated, then trusted
     signing. Do not combine the Electron upgrade with signing experiments.
2. Optional build-tooling hygiene: await electron-builder release compatible with
   tar 8.x / updated minimatch/semver, or pin overrides only after build tests;
   do not force major downgrades to 25.1.0. Dev findings are not shipped app
   vulnerabilities but are supply-chain risk for the build.
3. Re-run `npm audit` before each release and record results; keep `package-lock`
   committed and use `npm ci`.
4. Until an Electron upgrade is approved and verified, do not describe the shipped
   Electron 34 runtime as supported or free of known advisories.

---

## 4. Audit commands and exact outcomes

- `npm audit --json` before fix: 1 critical, 3 high, 12 moderate (16 total).
- `npm audit fix --package-lock-only --ignore-scripts`: changed only
  `cross-spawn` 7.0.6 → 7.1.2 and `tar` 7.5.22 → 7.5.24 in the lockfile.
- `npm audit --json` after fix: **0 critical, 3 high, 12 moderate (15 total)**;
  remaining high = `electron` (direct, shipped runtime), `extract-zip`
  (Electron install-time transitive), `tar` (dev build tooling).
- `npm audit --omit=dev --audit-level=high`: **0 vulnerabilities** (all direct
  deps are devDependencies; Electron is still bundled at runtime — caveat above).
- `npm ls cross-spawn tar extract-zip electron`: confirms paths and versions.
- Electron schedule: 34 EOL `2025-06-23`; supported stable 43/44/45; latest
  `45.8.2`.
