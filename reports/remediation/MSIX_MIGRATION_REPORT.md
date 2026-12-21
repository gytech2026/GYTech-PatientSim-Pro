# MSIX Migration Report — GYTech PatientSim Pro v1.0.2

> **Historical pre-release snapshot — status superseded.** Current status:
> v1.0.2 is **published stable on GitHub Releases** and the Microsoft Store
> listing is **live and available now** at <https://apps.microsoft.com/detail/9NQHGDWGPKBX>. See
> [`POST_RELEASE_STATUS_UPDATE.md`](POST_RELEASE_STATUS_UPDATE.md).

> **UPDATE — identity handoff received.** The five official Partner Center identity values were supplied, mapped to the existing `MSSTORE_*` repository variables and passed the identity gate. See [`PARTNER_CENTER_IDENTITY_HANDOFF.md`](PARTNER_CENTER_IDENTITY_HANDOFF.md). All four required Partner Center encrypted secrets are still **missing**, so the manual workflow was **not dispatched**, production `msstore init`/`package` did not run, **no production MSIX exists**, WACK/artifact upload/Store submission did not occur. Statements below about identity being unsupplied refer to the earlier prep stage and are superseded by the handoff.

**Date:** 2026-12-20 (Asia/Singapore)
**Repository:** `gytech2026/GYTech-PatientSim-Pro`
**Source branch:** `release/microsoft-store-msix-v1.0.2` created from PR #7 head `cbaf7cc34015085dcf0c02b6d024a02ea93922ff` (PR #7 verified still at this head before branch creation; existing commits untouched).
**Overall status: BLOCKED — production MSIX requires owner-required Partner Center identity and credentials. Pipeline implementation and test-fixture validation are complete.**

---

## 1. Summary

| Item | Status | Evidence |
|---|---|---|
| Official Microsoft Store Developer CLI evaluated/installed | **PASS** | `msstore` v0.4.5 (`0.4.5.3+595c787574`) official `microsoft/msstore-cli` GitHub release; zip SHA-256 matched `a47aac4f…5060`; .NET 9 Desktop Runtime already present (`Microsoft.WindowsDesktop.App 9.0.23`) |
| Official `msstore init` / `msstore package` workflow implemented | **PASS (implementation)** | `scripts/msix/build-msix.ps1`: identity gate → msstore reconfigure → init → project identity verify → package → stage → verify |
| Production MSIX built | **BLOCKED** | Actual Partner Center Package Identity Name/Publisher/display name/Product ID and Partner Center automation secrets not supplied; no fake identity used |
| `msstore init`/`msstore package` actually executed locally | **NOT EXECUTED** | CLI requires Partner Center SellerId/auth; missing identity blocks; source inspected for exact behavior |
| Underlying Electron AppX route tested in temp fixture | **PASS** | `npx electron-builder build -w=appx --x64` (the exact command `msstore package` issues), test-only identity, real Electron app; `.appx` 169,331,878 bytes / 79 entries; not a production artifact and not published |
| Package verifier on real fixture package | **PASS 35/35** | `verify-msix.ps1` checked identity/version/arch/exe/assets/runFullTrust/unsigned/SHA-256 |
| MSIX verifier failure-condition fixtures | **PASS 20/20** | `scripts/msix/test-msix-verifier.ps1` |
| Identity validator fixtures | **PASS 11/11** | `scripts/msix/test-msix-identity.mjs` |
| Production/manual MSIX workflow dispatched | **NOT EXECUTED** | workflow is `workflow_dispatch` only; owner identity/secrets missing; no submission/publish action exists |
| Windows App Certification Kit (WACK) | **NOT EXECUTED locally (BLOCKED by elevation)** | `appcert.exe` requires administrator; local process not elevated; `run-wack.ps1` returns NOT EXECUTED, exit 2; workflow runs it on elevated Windows runner when identity is provided |
| Microsoft Store submission/publish | **NOT EXECUTED** | prohibited without explicit owner approval; no `msstore publish` or Store submission command in workflow/scripts |
| Store listing materials | **PARTIALLY COMPLETE — OWNER ACTION REQUIRED** | Draft in `STORE_LISTING_METADATA.md`; owner must review/upload logos/screenshots and answer Partner Center age-rating/listing fields |

---

## 2. Official route evaluation

Official docs fetched: <https://learn.microsoft.com/en-us/windows/apps/publish/msstore-dev-cli/commands>
- .NET 9 Desktop Runtime required for msstore. Local `dotnet --list-runtimes` shows `Microsoft.WindowsDesktop.App 9.0.23` installed.
- Official install instructions offer Microsoft Store or winget; direct official GitHub release zip pinned by SHA-256 was used locally (`microsoft/msstore-cli` v0.4.5, published 2026-12-08). `scripts/msix/install-msstore.ps1` reproduces this with version+digest pin for CI. (Local winget Store install did not progress; no impact on the pinned official zip.)
- Official docs: `msstore init <electron app>`, `msstore package <electron app>` with `--arch x64`; CI/CD requires `msstore reconfigure` with tenant/seller/client credentials. Source at tag v0.4.5 was inspected: `ElectronProjectConfigurator` writes actual Partner Center app identity into `package.json` (`build.appx`: applicationId `App`, displayName, publisher, publisherDisplayName, identityName; top-level `msstoreCliAppId`) and `msstore package` runs `npx electron-builder build -w=appx --x64`; electron-builder emits an **unsigned Store-only `.appx`**.
- No prerelease CLI: v0.4.5 is latest GitHub release (marked non-draft/non-prerelease). Docs label CLI as preview; this is Microsoft's official preview Electron route.

**Identity:** see [`MSIX_PACKAGE_IDENTITY_REPORT.md`](MSIX_PACKAGE_IDENTITY_REPORT.md). Required values are not present; repository variables/secrets APIs show none. No value was invented.

---

## 3. Implemented files

| File | Purpose |
|---|---|
| `.github/workflows/microsoft-store-msix.yml` | New manual-only Windows workflow: Node 24, .NET 9, npm ci, validate, secret scan, full tests, signing/QA/MSIX regression tests, pinned msstore install, identity gate, `build-msix.ps1`, WACK, final SHA-256 recheck, artifact upload. No publish job/action, no `continue-on-error`. |
| `scripts/msix/validate-msix-identity.mjs` | Fail-closed validation of five owner variables; writes sanitized `MSIX_IDENTITY_VALIDATION.json`. |
| `scripts/msix/validate-msstore-project.mjs` | Compares `msstore init`-written `package.json` build.appx fields + `msstoreCliAppId` with owner vars before packaging. |
| `scripts/msix/install-msstore.ps1` | Pinned official CLI v0.4.5 installer with exact SHA-256 and PATH/GITHUB_PATH handling. |
| `scripts/msix/build-msix.ps1` | Orchestrates Partner Center reconfigure (secrets via env, redacted output), `msstore init`, project identity consistency, `msstore package --arch x64`, staging and package verification. Restores package.json/package-lock and newly created appx assets in finally. Never calls publish/submission. |
| `scripts/msix/stage-msix.mjs` | Copies built package to `dist/microsoft-store-msix/v1.0.2/`, computes real SHA-256/bytes, writes `SHA256SUMS.txt` and `BUILD-MANIFEST.json` with identity/toolchain; local artifact remains unsigned Store-only. |
| `scripts/msix/verify-msix.ps1` | Dedicated package verifier: exists/non-empty, `.appx`/`.msix`, exact SHA-256, manifest identity match, version exactly `1.0.2.0`, architecture x64, Publisher Display Name exact, display name, `App` Id, executable path, app.asar, required assets and references, runFullTrust-only capability, Windows.Desktop, `Windows.FullTrustApplication`, no embedded `AppxSignature.p7x` development signature. Writes JSON report. |
| `scripts/msix/run-wack.ps1` | Elevated WACK runner (`appcert.exe test -appxpackagepath … -reportoutputpath …`); local non-elevated run writes NOT EXECUTED/BLOCKED, exit 2. |
| `scripts/msix/test-msix-verifier.ps1` | 20 synthetic package/manifest failure-condition fixtures. |
| `scripts/msix/test-msix-identity.mjs` | 11 identity validation fixtures. |
| `package.json` scripts | `test:signing-gates`, `test:msix`, `msix:install-cli`, `msix:validate-identity`, `msix:build`, `msix:verify`, `msix:stage`, `msix:wack`. |
| `.github/workflows/ci.yml` | Added Windows job `signing-and-msix-unit-tests` running all new regression fixtures; required by CI status job. |

No production renderer/simulation code was changed. No new runtime dependencies were added (msstore CLI is a CI build tool installed on the Windows runner; package.json dependency tree unchanged).

---

## 4. Separate Store signing vs GitHub signing

**Path A — Microsoft Store**

- Build via official `msstore` Electron route to x64 Store-only `.appx` (MSIX container family; Microsoft's Electron target emits `.appx`; it is not renamed). No owner CA-issued Authenticode certificate required for Store path; no development/self-signed package accepted; verifier rejects an embedded `AppxSignature.p7x`. Microsoft Store handles official distribution signing after owner submission.
- Manifest requires only `rescap:Capability Name="runFullTrust"` (plus TargetDeviceFamily Windows.Desktop); app data stays under Electron `%APPDATA%\GYTech PatientSim Pro` because the packaged desktop runs full trust with the same Electron user-data behavior.
- Workflow uploads validated MSIX/appx, manifest, checksums and evidence as artifacts only; **no publish/submit job, no `msstore publish`, no `continue-on-error`**.

**Path B — GitHub Releases**

- Existing `desktop:build:win`, MSI/NSIS/Setup/Portable ZIP, `verify-signatures.ps1`, `stage-microsoft-store.mjs` remain a separate Authenticode-gated direct-distribution path. `verify-signatures.ps1` and stage evidence binding were further hardened this remediation (see `AUTHENTICODE_GATE_REMEDIATION.md`). Store MSIX signing is not proof MSI/EXE is signed and is never used as such.
- Current MSI/Setup remaining unsigned (1 Microsoft DLL valid, 9 NotSigned); GitHub publish remains blocked.

---

## 5. Test and build evidence

| Test | Result | Notes |
|---|---|---|
| `npm ci`, `npm run validate`, `npm run check:secrets`, `npm test` | **PASS** (final run recorded in `FINAL_RELEASE_READINESS.md`) | Node 24.22.1, Electron 45.8.2; 75 automated checks |
| `node scripts/msix/validate-msix-identity.mjs` with missing env | **Expected FAIL, exit 1** | lists all five missing identity variables; no fabrication |
| `node scripts/msix/test-msix-identity.mjs` | **PASS 11/11** | missing each field, PDN mismatch, malformed Name/Publisher/Product ID, valid fixture |
| `powershell … scripts/msix/test-msix-verifier.ps1` | **PASS 20/20** | baseline synthetic package passes; every negative variant fails (missing/empty/wrong extension, version, arch, Name, Publisher, display name, PDN, capability missing/extra, EntryPoint, executable path/file, asset, dev signature, SHA mismatch, missing expected SHA, non-owner PDN) |
| Real Electron **test-only** fixture AppX through electron-builder AppX route (the command `msstore package` invokes) | **PASS build + 35/35 verifier** | temp copy; Electron 45.8.2 app; x64; manifest 1.0.2.0; 169,331,878 bytes; 79 entries; app.asar 6,618,258 bytes; exe 250,922,496 bytes; `runFullTrust` only; no embedded signature; test identity only |
| `msstore init` / `msstore package` actual local run | **NOT EXECUTED / BLOCKED** | missing actual Partner Center identity/secrets; `msstore info` fails SellerId not set; no fake run substituted |
| Production MSIX from owner identity | **BLOCKED** | owner must supply variables + secrets; workflow not dispatched |
| WACK local | **NOT EXECUTED — BLOCKED (elevation)** | `appcert.exe` installed at Windows Kits 10 path but requires Administrator; script exits 2 with NOT EXECUTED result; not claimed passed |
| WACK on GitHub Windows runner | **NOT EXECUTED** | workflow not dispatched; runner step included and fails closed if WACK fails |
| `.github/workflows/microsoft-store-msix.yml` YAML parse | **PASS** | parsed with js-yaml along with all 7 workflows; manual `workflow_dispatch` only; no `continue-on-error` |
| Manual workflow on GitHub Actions | **NOT EXECUTED** | no owner identity/secrets; no dispatch; no publish/submit |
| Microsoft Store submission/certification | **NOT EXECUTED** | prohibited; not submitted |

The temp fixture and its SHA-256 are test-only evidence and are never staged as a release artifact. Actual production package SHA-256 is pending.

---

## 6. Remaining limitations / blockers

1. **OWNER ACTION REQUIRED — Partner Center identity:** Package Identity Name, Package Identity Publisher, reserved display name, Product ID. No repo variables/secrets currently exist. Production MSIX **BLOCKED** until supplied and verified.
2. **OWNER ACTION REQUIRED — Partner Center automation credentials:** tenant ID, seller ID, client ID, client secret as encrypted GitHub secrets (least privilege). `msstore init`/`package` require authenticated CLI configuration. Never commit/print them.
3. **Production MSIX not built, WACK not executed, no Store certification/submission.** The manual workflow must be run after owner metadata; results must be reviewed; owner must not treat the test fixture as production.
4. **`.appx` vs `.msix` extension:** official electron-builder AppX target used by `msstore package` emits `.appx` (Store-only MSIX container); docs/scripts accept both `.appx`/`.msix`. Do not hand-rename or sign with a development certificate.
5. Store listing metadata/age rating/privacy/security contacts/canonical main policy URL remain owner review actions; no contacts/legal values invented.
6. Local WACK blocked by elevation; CI WACK result must be checked when run. Windows 10/standard-user/accessibility/live update tests remain not executed.
7. CLI is Microsoft's official **preview** Store Developer CLI v0.4.5; pinned and reviewed; re-evaluate before future upgrades.
