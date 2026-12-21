# Final Remediation Report — GYTech PatientSim Pro v1.0.2 / PR #7

> **Historical pre-release snapshot — status superseded.** Current status:
> v1.0.2 is **published stable on GitHub Releases** and the Microsoft Store
> listing is **live and available now** at <https://apps.microsoft.com/detail/9NQHGDWGPKBX>. See
> [`POST_RELEASE_STATUS_UPDATE.md`](POST_RELEASE_STATUS_UPDATE.md).

**Date:** 2026-12-20 (Asia/Singapore)
**Branch:** `release/microsoft-store-v1.0.2` → `main`
**PR:** <https://github.com/gytech2026/GYTech-PatientSim-Pro/pull/7> (open, not merged)
**Base preparation commit:** `47ae96ad53526d4b1f5c998d2c72163c02a31d81`
**Prior pre-signing remediation commit:** `e81f1ff822e564ae5d2d7988b3faa1a37f8b8a24`
**Electron/security implementation commit:** `ce463878adf1ed6e49e207c0e363cfc7a6b696b3`
**Report/docs commit:** `726dca23df80a4a0f2d3f0a1aca68b5e6c5fcdac`

---

## 1. Executive summary

The PR was remediated around four engineering gaps: the EOL Electron runtime,
the incomplete dependency-audit workflow, incomplete fail-closed signing gates,
and stale documentation/PR evidence.

- **Electron was upgraded from end-of-life 34.1.1 to supported stable 45.8.2**
  (Chromium 156, bundled Node 24.22.0, EOL 2027-04-27). A complete local rebuild,
  smoke test, full suite and 72-check Windows installer QA pass on the upgraded
  runtime.
- **Complete dependency audit rebuilt:** `npm audit` now reports **0 critical,
  0 high, 12 moderate**; all 12 are dev-only electron-builder-chain findings.
  The shipped Electron runtime is supported, has no npm audit Electron entry, and
  is evaluated separately by `scripts/dependency-security-audit.mjs`. No
  critical/high exception is used. The Security workflow no longer contains
  `|| true` and passed in CI.
- **Signing pipeline hardened and failure-tested:** SHA-256/timestamp/EKU checks,
  per-artifact signing evidence, testable secret presence, tag/commit/manifest/
  SHA-256 publish gate and 9/9 failure-closed fixtures. One workflow bug
  (double-`v` release-notes path) was found and corrected.
- **PR #7 description replaced** with this engineering report; docs synchronized
  to Electron 45 and final artifacts. `v1.0.1` remains the latest published
  stable; **v1.0.2 is unpublished, untagged, unsigned and not submitted to
  Microsoft Store**.

**Overall classification:** **PARTIALLY COMPLETE** — engineering scope completed
and verified; trusted code signing, publication and Store submission are
**BLOCKED** by missing certificate/owner actions; several platform/accessibility/
live-release tests are **NOT EXECUTED**.

---

## 2. Initial findings

| Finding | Severity | Initial state |
|---|---|---|
| Electron 34.1.1 EOL 2025-06-23 with published advisories | HIGH | Runtime shipped in desktop package despite `--omit=dev` reporting 0 |
| Old Security workflow concealed full-tree failures with `npm audit --audit-level=high \|\| true` | HIGH (process) | Could be green with known runtime/build vulns |
| `cross-spawn` 7.0.6 critical/high (dev tooling) | CRITICAL (build) | Fixed to 7.1.2 in earlier commit |
| `tar` high / `extract-zip` high | HIGH (dev/install-time) | tar 7.5.24 remained high; extract-zip came via Electron 34 |
| Signing gate did not require timestamp/EKU/hash binding | HIGH (release integrity) | Hardened earlier, further hardened here |
| Publish tag/manifest/checksum logic inline and untested | MEDIUM | Failure paths not fixture-tested |
| Store workflow release-notes path used `$tag` with `v` prefix → `RELEASE_NOTES_vv1.0.2.md` | HIGH (publish would fail after signing) | Found in this audit; fixed |
| Docs/reports referenced Electron 34.1.1 and old artifact digests | MEDIUM | Synchronized |
| PR description was default template | MEDIUM | Replaced via GitHub API |
| Trusted code-signing certificate absent | BLOCKER | Remains blocked; no cert purchased/faked |
| Windows 10, standard-user, accessibility, live update, Store certification | NOT EXECUTED | Documented limitations |

---

## 3. Changes implemented

### Electron / dependency changes

- `package.json`: `"electron": "45.8.2"` exact; added
  `"overrides": {"tar": "8.1.10"}` (dev-only, verified); added `audit:dependencies`
  script. `package-lock.json` regenerated; `extract-zip` removed with Electron 34.
- Electron 45 harness compatibility in `tests/*` (foreground/occlusion switches,
  condition-based waits and deterministic stepping using real simulation update
  functions); **all original assertions retained**.
- No production simulation-behavior changes.

### Security / CI / workflow

- New `scripts/dependency-security-audit.mjs`, `security/electron-runtime-policy.json`,
  `security/dependency-audit-exceptions.json` (empty, no exceptions).
- `.github/workflows/security.yml`: full-tree + production + Electron runtime
  gate; no `|| true`; JSON/Markdown evidence uploaded as artifact.
- New `scripts/assert-signing-secrets.ps1`, `scripts/verify-release-gates.ps1`,
  `scripts/test-release-gates.ps1`; workflow wired to them.
- `scripts/verify-signatures.ps1`: SHA-256 per file; Valid + SignTool exit 0 +
  timestamp + code-signing EKU; timestamp/signer-validity reporting; remains
  fail-closed for unsigned/invalid/untimestamped files.
- `.github/workflows/microsoft-store-release.yml`: uses secret/gate scripts;
  release-notes path bug fixed; remains manual-only, least privilege, no overwrite.
- Prior `.github/workflows/desktop-release.yml` no longer uses `--clobber`
  (from earlier commit `e81f1ff`).

### Installer / release preparation / QA

- Rebuilt MSI, NSIS Setup EXE and Portable ZIP with Electron 45.8.2 using
  electron-builder 26.18.1; final QA 72/72; unsigned evidence truthful
  (1 Microsoft DLL valid, 9 NotSigned).
- Updated artifact digests/sizes in release notes, handoff, checklist, QA report,
  signature report and final reports.
- All binaries remain git-ignored build outputs; no artifacts or secrets committed.

### Documentation / PR

- Synchronized README, CHANGELOG, INSTALLATION, SECURITY, TESTING_REPORT,
  THIRD_PARTY_NOTICES, ROADMAP, docs/* and reports/microsoft-store/* to Electron
  45.8.2 / current evidence; superseded notices on historical Electron-34 reports.
- Added remediation reports under `reports/remediation/`.
- **PR #7 body replaced** via GitHub REST API with the full engineering report
  (summary, changes, validation, security assessment, release status, limitations).

---

## 4. Electron upgrade details

| Item | Result |
|---|---|
| Previous | Electron 34.1.1, Chromium 132, Node 20.18.1, EOL 2025-06-23 |
| New | **Electron 45.8.2**, Chromium **156**, Node **24.22.0**; stable release 2026-12-18; supported until **2027-04-27** |
| Sources | Official release schedule (live check), Electron release tag v45.8.2, Electron security guidance, npm registry/advisory DB |
| Version selection | Latest stable at implementation time; not prerelease/beta/nightly/EOL; supported major lines 43–45 |
| Compatibility | No production code changes needed for API compatibility; harness-only fixes for Electron 45 display capture/occlusion/frame-rate behavior |
| Security configuration | contextIsolation true, nodeIntegration false, sandbox true, preload least privilege, app:// protocol allowlist, IPC sender check, navigation/webview/external URL restrictions, CSP, permission denial preserved |
| Tests | npm ci PASS; npm test **75/75**; desktop smoke PASS; build PASS; installer QA **72/72**; audit PASS |
| Limitations | No real signed build; Windows 10/standard-user/accessibility live release untested; 12 moderate dev tooling advisories; tar override to watch |

Full detail: [`ELECTRON_UPGRADE_REPORT.md`](ELECTRON_UPGRADE_REPORT.md).

---

## 5. Dependency security findings

**Current live audit (generated in [`DEPENDENCY_SECURITY_AUDIT.json`](DEPENDENCY_SECURITY_AUDIT.json)):**

| Scope | Critical | High | Moderate | Low | Total |
|---|---:|---:|---:|---:|---:|
| Complete tree | **0** | **0** | 12 | 0 | 12 |
| Production filter (`--omit=dev`) | 0 | 0 | 0 | 0 | 0 |

- `electron@45.8.2`: supported stable; **no Electron audit entry**.
- `extract-zip@2.0.1`: removed with Electron upgrade.
- `cross-spawn`: 7.1.2 (critical/high resolved).
- `tar`: 8.1.10 via dev-only override; last high resolved and build verified.
- 12 moderate findings are **electron-packaging-build-tooling only**:
  `@electron/asar`, `@electron/universal`, `app-builder-lib`, `dmg-builder`,
  `electron-builder`, `electron-builder-squirrel-windows`, `electron-winstaller`,
  `glob`, `minimatch`, `rimraf`, `semver`, `temp`.
- **No exceptions:** `security/dependency-audit-exceptions.json` is empty.
- Complete classification/runtime evidence: [`DEPENDENCY_SECURITY_AUDIT.md`](DEPENDENCY_SECURITY_AUDIT.md).
- Historical pre-upgrade review retained with SUPERSEDED notice.

---

## 6. Security workflow changes

`.github/workflows/security.yml` now:

1. installs locked dependencies with `npm ci`;
2. runs `npm run audit:dependencies` — **complete** `npm audit`, production
   `npm audit --omit=dev`, classification and explicit Electron runtime policy +
   live official schedule check;
3. fails on unresolved critical/high anywhere in the complete tree, on
   critical/high production findings, on any Electron advisory, or unsupported
   Electron major (unless a valid explicit time-limited approved exception
   exists); moderate/low/info are reported, not hidden;
4. uploads `reports/remediation/DEPENDENCY_SECURITY_AUDIT.{json,md}` as artifact
   (`if: always()`);
5. runs `npm run check:secrets` and `npm run validate`;
6. contains **no `|| true`** audit bypass.

CI result on `ce46387`: **success** — run
<https://github.com/gytech2026/GYTech-PatientSim-Pro/actions/runs/50626908562>;
artifact `dependency-security-audit` present (4,401 bytes).

---

## 7. Microsoft Store workflow validation

- Manual-only `workflow_dispatch`; `publish_release` default false; no push/tag
  trigger; least privilege (default read; publish job write + release environment).
- YAML parsed; actionlint 1.7.12 zero findings for this workflow (only known
  stale-label notice for pre-existing `ubuntu-26.04` in `ci.yml`).
- Local build + smoke + QA pass; actual signing/publish **NOT EXECUTED**
  (no trusted cert; no tag; manual workflow not dispatched).
- Failure-closed tests **9/9 PASS** (`scripts/test-release-gates.ps1`): missing
  secrets; secret-presence dummy values not printed; unsigned verification;
  unsigned staging; missing tag (no tag created); manifest commit mismatch;
  SHA256SUMS mismatch; manifest artifact hash mismatch; unsigned manifest
  rejected by publish gate. Evidence: [`WORKFLOW_GATE_TESTS.json`](WORKFLOW_GATE_TESTS.json).
- Fixed release-notes path bug. Real certificate validity/chain/EKU/timestamp on
  our build remain **BLOCKED**.
- Full details: [`MICROSOFT_STORE_WORKFLOW_AUDIT.md`](MICROSOFT_STORE_WORKFLOW_AUDIT.md).

---

## 8. Installer and application QA

- Final artifacts built from committed source `ce46387`; Electron 45.8.2.
- Desktop smoke: **PASS** (`aboutVersion 1.0.2`, no boot error).
- Windows installer QA: **PASS 72/72**, exit 0 on Windows 11 Home x64 (10.0.26300):
  fresh silent MSI install/uninstall/reinstall, MSI 1.0.1→1.0.2 upgrade with
  single ARP entry and user-data preserved, NSIS `/S` install/uninstall,
  shortcuts, metadata/versions, no services/startup entries, installed smoke
  launch, marker cleanup/user-data directory retained.
- MSI File table 73 rows; x64 PE only; `elevate.exe` x86 NSIS helper is not in MSI.
- **NOT EXECUTED:** Windows 10, separate standard-user account, physical adapter
  disconnect, accessibility audit, live published-release update flow.
- **BLOCKED:** signed installer verification; Microsoft Store certification.
- Final hashes/sizes:

| Artifact | Bytes | SHA-256 |
|---|---:|---|
| MSI | 127,676,416 | `eb177da94dab179f732f21913058a8d76efc64c84ac1218691b874316b76f091` |
| NSIS Setup EXE | 121,755,035 | `bcd3227594aa7ffe5632c8425ef4d189df918c75f0d7d0ca2e38faede4021b59` |
| Portable ZIP | 153,687,719 | `c93a7e0a38ce695dd596fdc12c0cb7122fbfe058852fa6dea38e045fa564c363` |

These are **unsigned**; no signed artifact claim.

---

## 9. Documentation changes

- Runtime/version references updated to Electron 45.8.2/Chromium 156 in README,
  INSTALLATION, CHANGELOG, SECURITY, TESTING_REPORT, THIRD_PARTY_NOTICES, ROADMAP,
  docs/ARCHITECTURE.md, docs/CROSS_PLATFORM_BUILD.md, docs/DESKTOP_APPLICATION.md.
- v1.0.2 release notes, Store handoff, checklist, QA report, security audit,
  store compatibility, code-signing audit and signature report updated to final
  Electron 45 artifacts/audit results; initial audit and old dependency review
  marked historical/superseded.
- New `reports/remediation/` reports listed in section 10/12.
- Privacy/security contact placeholders remain; **no fabricated contacts were
  added**. Privacy policy publication on `main` still owner action.
- PR #7 description replaced via GitHub API; `v1.0.2` never described as published.

---

## 10. Exact test commands and results

Run on Windows 11 Home x64, Node v24.22.1, npm 11.12.1, final Electron 45.8.2 code:

| Command | Result |
|---|---|
| `npm ci --no-audit --no-fund` | **PASS** — exit 0, 305 packages installed from lockfile |
| `npm run validate` | **PASS** — 19 checks passed, 0 failed, 0 warnings |
| `npm run check:secrets` | **PASS** — no common secret signatures in tracked text files |
| `npm test` | **PASS — exit 0, 75 checks**: cold load clean (no page errors/failed requests); interactive 21/21; deep 12/12; UI 18/18; desktop 24/24 |
| `npm run desktop:smoke -- "release\\win-unpacked\\GYTech PatientSim Pro.exe"` | **PASS** — pass true, aboutVersion 1.0.2, bootError null |
| `npm run desktop:build:win` | **PASS** — exit 0; MSI/NSIS/ZIP built unsigned; expected “no code signing certificate configured, signing is skipped” logs |
| `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\\windows-store-qa.ps1 -PreviousMsiPath 'release\\GYTech-PatientSim-Pro-x64-v1.0.1.msi'` | **PASS — 72/72** |
| `npm run audit:dependencies` | **PASS** — 0 critical, 0 high, 12 moderate dev-only; production 0; Electron 45.8.2 supported/no audit entry; no exceptions |
| `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\\test-release-gates.ps1` | **PASS — 9/9 failure-closed fixtures**, no tag/signing/publication |
| `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\\verify-signatures.ps1` | Completed; report truthful **valid 1 / NotSigned 9 / invalid 0 / missing 0**, `allValid=false` |
| `... verify-signatures.ps1 -RequireSigned` | **Exit 1 — expected rejection of unsigned build** |
| `node scripts\\stage-microsoft-store.mjs --require-signed` | **Exit 1 — expected refusal** |
| YAML parse (all 6 workflows with js-yaml) + actionlint 1.7.12 | **PASS** for this workflow; one pre-existing `ubuntu-26.04` label notice in `ci.yml` |
| GitHub Actions on `ce46387` | **PASS** — Security 50626908562 success; Code quality 50626908574 success; CI 50626908567 success; all check-runs success |

**Passed:** 75 automated checks + 72 installer checks + 9 gate tests + audit + YAML.
**Not executed / blocked:** signed build, actual workflow dispatch/publish, Windows
10, standard-user, accessibility, live update, Partner Center certification.

---

## 11. Remaining risks

1. **Unsigned release (BLOCKER):** 9 of 10 files NotSigned; only Microsoft
   `d3dcompiler_47.dll` is valid/timestamped. Store submission blocked.
2. **No real signed-build verification:** certificate chain/EKU/timestamp gate is
   implemented and partially exercised only with Microsoft's pre-signed DLL.
3. **12 moderate dev-only advisories** in electron-builder chain; no high/critical;
   not shipped; track upstream/removal of obsolete transitive packages.
4. **tar 8.1.10 override** is outside electron-builder 26.18.1 declared range;
   regression-check when upgrading electron-builder.
5. **Microsoft Store / Windows 10 / standard-user / accessibility / live update**
   not verified.
6. Electron 45.8.2 supported only until **2027-04-27**; schedule next upgrade.
7. Privacy policy on public `main` remains stale until owner merge; verified
   privacy/security contact placeholders unresolved; Store/legal fields not set.
8. Local Electron 45 rendering on this host is slow (~1 fps rAF under software/
   limited GPU); harnesses adapted deterministically without changing assertions,
   but end-user performance across hardware/Windows 10 not measured. This is a
   testing/environment observation, not a production performance certification.

---

## 12. Blocked / not executed tasks

| Task | Classification | Reason / next owner action |
|---|---|---|
| Trusted Authenticode signing of MSI/EXE/PE | **BLOCKED** | No trusted certificate; obtain eligible cert; configure GitHub secrets; never self-sign |
| Actual signed build verification/timestamp chain on our artifacts | **BLOCKED** | Depends on trusted signing |
| Publish v1.0.2 GitHub Release / Microsoft Store submission | **BLOCKED** | Do not publish until signed; no tag; prohibited |
| Canonical privacy policy on `main` | **BLOCKED (owner action)** | Merge/publish v1.0.2 policy; verify URL; no main write forced by task constraints |
| Verified privacy/security/support contacts | **BLOCKED (owner action)** | Placeholders must not be fabricated |
| Windows 10 compatibility | **NOT EXECUTED** | Only Windows 11 x64 available |
| Separate standard-user install account QA | **NOT EXECUTED** | Not performed in this environment |
| Accessibility audit | **NOT EXECUTED** | No dedicated audit tooling/evidence in this pass |
| Live update flow against published v1.0.2 | **NOT EXECUTED** | v1.0.2 not published |
| Microsoft Partner Center certification | **NOT EXECUTED** | Prohibited; no submission/account action |
| Real Store workflow execution/publish | **NOT EXECUTED** | Manual-only, requires cert/tag/owner action; fixtures used instead |
| Windows runner actionlint | **NOT EXECUTED** (static only) | actionlint is local static; hosted Windows runner not triggered for Store workflow |

---

## 13. Commit hashes

| Commit | Description |
|---|---|
| `47ae96ad53526d4b1f5c998d2c72163c02a31d81` | Base v1.0.2 Store preparation (existing PR state) |
| `e81f1ff822e564ae5d2d7988b3faa1a37f8b8a24` | Prior pre-signing audit/privacy/signing-gate remediation |
| `ce463878adf1ed6e49e207c0e363cfc7a6b696b3` | **Electron 34.1.1 → 45.8.2, dependency audit redesign, security/workflow hardening, Electron 45 harness compatibility, docs/evidence** |
| `726dca23df80a4a0f2d3f0a1aca68b5e6c5fcdac` | Adds the four remediation reports and final synchronized docs/digests; includes the workflow notes-path fix |

No force-push, no history rewrite, no merge, no tag/release creation.

---

## 14. GitHub Actions run links

For `ce463878adf1ed6e49e207c0e363cfc7a6b696b3` (all completed **success**):

- CI — <https://github.com/gytech2026/GYTech-PatientSim-Pro/actions/runs/50626908567>
- Security (new complete dependency audit + artifact) —
  <https://github.com/gytech2026/GYTech-PatientSim-Pro/actions/runs/50626908562>
- Code quality — <https://github.com/gytech2026/GYTech-PatientSim-Pro/actions/runs/50626908574>

Check-runs all success: CI result, Chromium simulation tests, Ubuntu 26.04
compatibility (non-blocking), Repository validation, Structure/syntax/links/
screenshots, Dependency audit and secret review.
The **Microsoft Store Windows Release** workflow was **not dispatched**
(manual-only; missing trusted cert; no tag). The report/docs commit triggers
normal CI/Security/Code-quality checks separately; see PR checks for its result.

---

## 15. Current PR status

- PR #7 **open**, base `main`, head `release/microsoft-store-v1.0.2`, **not merged**.
- Head at time of this report (before report/docs commit): `ce46387`; mergeable
  `true`, mergeable_state `clean`, 3 commits.
- Description replaced from template via GitHub API with complete engineering
  report (summary, actual changes, exact validation, security assessment, release
  status, limitations).
- No review approvals/comments were fabricated; the owner retains merge decision.

---

## 16. Explicit release status

- **v1.0.1 remains the latest published stable release**; existing release and
  assets/tag were not modified.
- **v1.0.2 remains unpublished.**
- **No `v1.0.2` Git tag exists.**
- **No `v1.0.2` GitHub Release exists.**
- **No unsigned installers were uploaded anywhere.**
- **Microsoft Store submission remains BLOCKED until trusted code signing is
  completed; nothing was submitted to Partner Center.**
- No production-readiness claim beyond the evidence in this report.
