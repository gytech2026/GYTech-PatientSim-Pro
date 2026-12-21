# Final Release Readiness — GYTech PatientSim Pro v1.0.2 MSIX Migration

> **Historical pre-release snapshot — status superseded.** Current status:
> v1.0.2 is **published stable on GitHub Releases** and the Microsoft Store
> listing is **live and available now** at <https://apps.microsoft.com/detail/9NQHGDWGPKBX>. See
> [`POST_RELEASE_STATUS_UPDATE.md`](POST_RELEASE_STATUS_UPDATE.md).

> **UPDATE — official Partner Center identity received and configured.** All five verified values are set as the existing `MSSTORE_*` repository variables and the identity gate passes: Package Identity Name `GYTechDigitalServicesSolu.GYTechPatientSimPro`, Publisher `CN=D2C9AE3F-0891-4B86-8DAB-2B57B876A9A9`, reserved display name `GYTech PatientSim Pro`, Product ID `9NQHGDWGPKBX`, Publisher Display Name `GYTech | Digital Services Solutions`. See [`PARTNER_CENTER_IDENTITY_HANDOFF.md`](PARTNER_CENTER_IDENTITY_HANDOFF.md). **Current blocker:** all four Partner Center automation encrypted secrets (`PARTNER_CENTER_TENANT_ID`, `PARTNER_CENTER_SELLER_ID`, `PARTNER_CENTER_CLIENT_ID`, `PARTNER_CENTER_CLIENT_SECRET`) are missing. The manual workflow was **not dispatched**; **production MSIX NOT built**, production manifest not inspected, WACK not executed, **no workflow artifact uploaded**, Store submission not performed. Earlier sections describing identity as unsupplied are historical and superseded by the handoff. Final status remains **BLOCKED.**

**Date:** 2026-12-20 (Asia/Singapore)
**Repository:** `gytech2026/GYTech-PatientSim-Pro`
**Branch:** `release/microsoft-store-msix-v1.0.2`
**Base / PR #7 head:** `cbaf7cc34015085dcf0c02b6d024a02ea93922ff` (PR #7 verified still at this head; not merged; unchanged)
**Implementation commit:** `66b8f6c8f428d7a6f35012f9aff470761af39614`
**Final report/CI documentation commit:** the commit that records this exact hash on the branch (PR head)
**Final delivery status: BLOCKED** — production Microsoft Store MSIX cannot be built until the owner supplies the actual Partner Center Product Identity values and automation credentials; no production MSIX, WACK result, Store listing approval, Microsoft certification or Store submission exists. The pipeline is implemented and test-fixture validated for owner review; do not claim Store submission readiness.

---

## 1. Executive summary

The existing local repository/branch was inspected and fetched; PR #7 still pointed at `cbaf7cc`. A new branch `release/microsoft-store-msix-v1.0.2` was created from that head. Prior commits/tags/releases were preserved; no merge into `main`, no v1.0.2 tag/GitHub Release, no Store submission.

Implemented the **Microsoft Store MSIX path** using the official Microsoft Store Developer CLI Electron integration:
- Installed/evaluated official `msstore` v0.4.5 with SHA-256-verified release zip; .NET 9 Desktop Runtime present.
- Added manual-only Windows workflow `.github/workflows/microsoft-store-msix.yml` with Node 24, .NET 9, locked npm deps, validation/secret scan/full tests, all new regression suites, owner identity gate, pinned msstore install, msstore init/package orchestration, package verification, WACK runner, SHA-256 recheck and artifact upload. **No submit/publish action, no `continue-on-error`.**
- Added identity validation, project consistency validation, package verifier, staging/checksum/manifest and WACK scripts.
- Verified mechanics with a **test-only, non-production** Electron AppX fixture built in a temp directory through the same electron-builder AppX command msstore invokes: real Electron 45.8.2 app, x64, manifest `1.0.2.0`, `runFullTrust`, actual app.asar/exe, unsigned Store-only; verifier **35/35 PASS**. The fixture is not staged/published and its identity is clearly labelled TEST FIXTURE. **No fake production identity was used.**
- Fixed Authenticode verifier to require `signerValidAtTimestamp=true` (no timestamped substitution) using the embedded signer certificate validity window; added 14 policy + 21 staging evidence fixtures.
- Fixed Windows installer QA marker safety: unique exclusive marker, pre-existing files/legacy marker preserved, try/finally cleanup, never delete user-data dir; 7 marker fixtures + real **72/72** QA rerun passed.
- Synchronized Store/security/privacy/support/README/installation/changelog docs and prepared Store listing/certification drafts.

Production MSIX remains blocked by missing owner identity and Partner Center automation credentials. WACK local is blocked by elevation (not executed); WACK workflow step is implemented for elevated runner. GitHub MSI/EXE path remains separately blocked pending trusted Authenticode certificate.

---

## 2. Status matrix (required classification vocabulary)

| Area | Status | Evidence / reason |
|---|---|---|
| Branch created from verified PR #7 head; history preserved | **PASS** | `release/microsoft-store-msix-v1.0.2` from `cbaf7cc`; no rewrite/tag/release/merge |
| msstore CLI evaluated/installed (official v0.4.5, pinned SHA-256) | **PASS** | Local `msstore --version` 0.4.5.3+595c787574; install script verified |
| .NET 9 Desktop Runtime | **PASS** | `dotnet --list-runtimes`: Microsoft.WindowsDesktop.App 9.0.23 |
| MSIX workflow implemented (manual-only, no publish, fail closed) | **PASS** | `.github/workflows/microsoft-store-msix.yml`; YAML parsed |
| Owner Publisher Display Name exact enforcement | **PASS** | `GYTech | Digital Services Solutions` enforced; mismatch fixtures reject |
| Actual Partner Center identity values | **PASS** | Official five values supplied; set as existing `MSSTORE_*` repo variables; identity gate local validation PASS; see `PARTNER_CENTER_IDENTITY_HANDOFF.md` |
| Partner Center automation credentials | **OWNER ACTION REQUIRED / BLOCKED** | All four required GitHub encrypted secrets missing (repo secrets total 0; env secrets 0); no authentication success claimed; no production init/package |
| `msstore init`/`msstore package` production execution | **BLOCKED** | Identity variables present, automation secrets missing; workflow not dispatched; no actual production package |
| Underlying Electron AppX route / test-only real fixture | **PASS** | Test fixture AppX 169,331,878 bytes / 79 entries; verifier 35/35; clearly non-production |
| Production MSIX built/verified | **BLOCKED** | No production identity; no production package; no SHA-256 |
| Identity validator fixtures | **PASS** | 11/11 (`MSIX_IDENTITY_TESTS.json`) |
| MSIX verifier fixtures | **PASS** | 20/20 (`MSIX_VERIFIER_TESTS.json`) |
| WACK local | **NOT EXECUTED** (blocked by elevation) | appcert.exe requires Administrator; run-wack.ps1 exit 2 NOT EXECUTED, no pass claimed |
| WACK on production package / CI runner | **NOT EXECUTED** | Workflow not dispatched; requires owner identity/credentials |
| Store listing metadata | **PARTIALLY COMPLETE** | Draft + assets inventory in `STORE_LISTING_METADATA.md`; owner review/upload/approval |
| Store age rating / contacts / canonical privacy URL | **OWNER ACTION REQUIRED** | No official rating, contacts or main merge; no values invented |
| Microsoft Store submission/certification | **NOT EXECUTED** | No submission/publish action implemented; nothing submitted |
| Actual Authenticode policy defect corrected | **PASS** | `timestamped` no longer substitutes for `signerValidAtTimestamp`; embedded signer used |
| Authenticode policy + signing evidence regression tests | **PASS** | 14/14 + 21/21 |
| Actual signed MSI/EXE release verification | **BLOCKED** | No trusted certificate; current report valid 1 / NotSigned 9; `-RequireSigned`/`--require-signed` exit 1 |
| QA marker safety fix + fixtures | **PASS** | 7/7 marker fixtures; unique exclusive marker/try-finally |
| Real local installer QA | **PASS** | 72/72 on Electron 45.8.2 Windows 11 x64 artifacts after fix |
| `npm ci` / validate / secret scan / audit | **PASS** | See section 4 |
| Full automated tests | **PASS** | 75/75 (cold load clean, interactive 21, deep 12, UI 18, desktop 24) |
| Existing v1.0.1 release/tags/release history unchanged | **PASS** | Not touched; v1.0.1 remains latest published stable; no v1.0.2 tag/release |
| Draft PR created; CI | **PASS** | Draft PR **#8** opened against `main` from this branch; CI/Security/Code quality all success on `ce0c6d3` (see section 9). No merge. |

---

## 3. Changes implemented (by file group)

**New MSIX pipeline/workflow:** `.github/workflows/microsoft-store-msix.yml`, `scripts/msix/validate-msix-identity.mjs`, `scripts/msix/validate-msstore-project.mjs`, `scripts/msix/install-msstore.ps1`, `scripts/msix/build-msix.ps1`, `scripts/msix/stage-msix.mjs`, `scripts/msix/verify-msix.ps1`, `scripts/msix/run-wack.ps1`, `scripts/msix/test-msix-identity.mjs`, `scripts/msix/test-msix-verifier.ps1`.

**Authenticode:** `scripts/lib/authenticode-policy.ps1` (new pure strict policy), `scripts/verify-signatures.ps1` (embedded signer validity-at-timestamp, EKU, SHA-256, SignTool exit 0, trusted Valid, missing-file failure, strict summary), `scripts/lib/signing-evidence.mjs` (new exact MSI/Setup SHA-256 evidence policy), `scripts/stage-microsoft-store.mjs` (strict binding), `scripts/test-authenticode-gate.ps1`, `scripts/test-signing-evidence.mjs`.

**QA safety:** `scripts/lib/qa-marker.ps1` (new), `scripts/windows-store-qa.ps1` (unique exclusive marker, try/finally), `scripts/test-qa-marker-safety.ps1`.

**CI/tests:** `.github/workflows/ci.yml` adds Windows job `signing-and-msix-unit-tests` required by CI status; `tests/ui-harness.js`, `tests/desktop-harness.js` deterministic warm-up/polling for slow Electron 45 rAF on this host; all existing assertions retained. `package.json` adds test/MSIX scripts (no dependency graph changes).

**Documentation:** README, CHANGELOG, INSTALLATION, SECURITY, PRIVACY, SUPPORT updated for MSIX Store target vs separate GitHub MSI/EXE path; Partner Center handoff marked MSI/EXE superseded for Store with MSIX banner; new required reports listed section 8.

**No production simulation-logic change; no runtime dependency added.**

---

## 4. Exact test commands and results (final local run)

| Command | Result |
|---|---|
| `npm ci --no-audit --no-fund` | **PASS** exit 0; lockfile install |
| `npm run validate` | **PASS — 19 checks passed, 0 failed, 0 warnings** |
| `npm run check:secrets` | **PASS — no common secret signatures in tracked text files** (basic scan, not a secrets guarantee) |
| `npm run audit:dependencies` | **PASS — full 0 critical / 0 high / 12 moderate (dev-only electron-builder chain), production 0, Electron 45.8.2 supported & no audit entry, 0 exceptions** |
| `npm test` | **PASS exit 0** — cold load clean (no pageErrors/failedRequests); interactive **21/21**; deep **12/12**; UI **18/18**; desktop **24/24** = 75 checks |
| `npm run test:signing-gates` | **PASS** — signing evidence **21/21**, Authenticode gate **14/14** |
| `npm run test:msix` | **PASS** — identity **11/11**, verifier **20/20** |
| `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/test-qa-marker-safety.ps1` | **PASS 7/7** |
| `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/test-release-gates.ps1` | **PASS 9/9** (previous release-gate failure fixtures still pass after strict policy changes) |
| `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify-signatures.ps1` | Completed; actual unsigned report total 10, **valid 1** (Microsoft `d3dcompiler_47.dll`; timestamped, EKU, `signerValidAtTimestamp=true`), **NotSigned 9**, invalid 0, missing 0, **allValid=false** |
| `... verify-signatures.ps1 -RequireSigned` | **Exit 1** expected unsigned rejection |
| `node scripts/stage-microsoft-store.mjs --require-signed` | **Exit 1** expected refusal; reports missing strict summary/evidence conditions |
| `powershell ... scripts/windows-store-qa.ps1 -PreviousMsiPath release/GYTech-PatientSim-Pro-x64-v1.0.1.msi` | **PASS 72/72 after marker fix**, exit 0; no leftover markers; user-data dir intact |
| `powershell ... scripts/msix/verify-msix.ps1` on temp real Electron test fixture AppX | **PASS 35/35** | test-only identity; not production |
| `powershell ... scripts/msix/run-wack.ps1` on fixture | **NOT EXECUTED (exit 2)** | Administrator/elevation unavailable; no WACK pass claimed |
| `node scripts/msix/validate-msix-identity.mjs` missing env | **Exit 1 (fail closed)** | all five identity variables listed missing |
| `node scripts/msix/test-msix-identity.mjs` | **PASS 11/11** |
| `powershell ... scripts/msix/test-msix-verifier.ps1` | **PASS 20/20** |
| YAML parse all 7 workflow files (`js-yaml`) | **PASS** | new workflow manual-only, no publish/continue-on-error |
| actionlint on final workflows | **NOT EXECUTED** | local actionlint helper hung/not completed; no lint pass claimed. YAML syntax verified. |
| msstore CLI: `msstore --version` | **PASS** 0.4.5.3+595c787574 | official release zip SHA-256 matched |
| actual `msstore init` / `msstore package` / production MSIX | **BLOCKED / NOT EXECUTED** | missing identity/Partner Center credentials; no fake production run |

**No test was reported passed unless executed.** WACK, production MSIX, Store submission, Windows 10, standard-user account, accessibility, live update and Microsoft certification remain not executed/blocked as documented.

---

## 5. Remaining risks / limitations

1. **Production MSIX is not built or tested** — actual Partner Center identity and automation credentials missing; highest blocker.
2. **WACK not executed locally** (elevation); CI WACK is implemented but unexecuted. A WACK failure will fail the workflow; expected.
3. **Store listing is a draft** — owner must approve text, category, pricing/markets, screenshots, custom logo/AppX artwork, age rating; no Store field submitted. Existing icon/screenshot assets reviewed; default generated AppX logos need owner review/final branded artwork.
4. **Contacts/privacy URL:** placeholders for verified privacy/security contacts remain; canonical main privacy policy merge/verification still owner action; public GitHub Issues is the verified support channel.
5. **GitHub MSI/EXE release still blocked** by missing trusted Authenticode certificate; Store MSIX signing does not clear it.
6. **No official Store certification/submission**, no medical-device/clinical claim; do not promise Store acceptance.
7. **Fixture only:** test-only AppX proves packaging mechanics; it is not evidence of production identity/Store approval and must never be distributed.
8. Electron 45.8.2 remains supported only until 2027-04-27; 12 moderate dev electron-builder findings tracked; tar 8.1.10 override outside declared dev range (watch on upgrade).
9. CLI is official Microsoft Store Developer CLI **preview** v0.4.5; pinned/reviewed but API may change; re-evaluate upgrades.
10. Host UI/tests required extra deterministic stepping due slow rAF; no production performance certification performed.

---

## 6. Blocked / owner-action summary

- **Identity configuration: PASS** — actual Package Identity Name, Package Identity Publisher, reserved display name, Product ID and Publisher Display Name have been supplied and set as the five existing repository variables.
- **OWNER ACTION REQUIRED (credentials — current blocker):** encrypted GitHub repository secrets `PARTNER_CENTER_TENANT_ID`, `PARTNER_CENTER_SELLER_ID`, `PARTNER_CENTER_CLIENT_ID`, `PARTNER_CENTER_CLIENT_SECRET` are all missing; add them for `msstore init`/`package`. Never print/commit values.
- **OWNER ACTION REQUIRED (Store listing):** approve listing metadata; final logos/screenshots; pricing/markets; age-rating questionnaire; verified privacy/security/support contacts; merge/publish privacy policy to main and verify canonical URL.
- **BLOCKED:** production MSIX build/verification; production WACK; installed MSIX smoke; Store readiness/submission/certification; actual Authenticode-signed MSI/EXE verification.
- **NOT EXECUTED:** actual manual MSIX workflow on GitHub (until owner metadata), msstore production CLI calls, WACK local/CI, Store submission, Windows 10/standard-user/accessibility/live update.
- Do not submit/publish without explicit owner approval; no submission/publish action exists in this pipeline.

---

## 7. Release status

- **v1.0.1 remains the latest published stable release**; existing tags/releases/assets untouched.
- **v1.0.2 remains unpublished.**
- **No `v1.0.2` Git tag or GitHub Release exists.**
- **No production MSIX exists yet** (only temp test-only fixture, never staged/published); no production SHA-256.
- **No Microsoft Store submission, certification or approval exists.**
- No unsigned MSI/EXE was uploaded/published; MSI/EXE path remains blocked pending trusted Authenticode.
- Final status: **BLOCKED** — actual Partner Center identity/credentials and production package/WACK/listing review required before any Store submission.

---

## 8. Reports and evidence index

- `MSIX_MIGRATION_REPORT.md` — official msstore evaluation, implementation, fixture build, limitations/statuses.
- `MSIX_PACKAGE_IDENTITY_REPORT.md` — required identity fields, absence of values, owner actions, test-only fixture identity.
- `AUTHENTICODE_GATE_REMEDIATION.md` — strict signer-valid-at-timestamp fix and regression results.
- `WINDOWS_QA_SAFETY_REPORT.md` — marker safety fix/tests and real QA rerun.
- `STORE_LISTING_METADATA.md` — listing texts/features/category/keywords/screenshots/logos/age-rating/certification notes draft.
- `MICROSOFT_STORE_READINESS.md` — gate-by-gate Store readiness status.
- `FINAL_RELEASE_READINESS.md` — this report.
- Evidence JSON: `MSIX_IDENTITY_VALIDATION.json` (missing identity fail-closed), `MSIX_IDENTITY_TESTS.json`, `MSIX_VERIFIER_TESTS.json`, `AUTHENTICODE_GATE_TESTS.json`, `SIGNING_EVIDENCE_TESTS.json`, `WINDOWS_QA_MARKER_TESTS.json`, `WORKFLOW_GATE_TESTS.json`, `DEPENDENCY_SECURITY_AUDIT.json`, `reports/microsoft-store/SIGNATURE-REPORT.json`, `QA_INSTALLER_RESULTS.json`.

## 9. Commit / PR / CI record

- Base: `cbaf7cc34015085dcf0c02b6d024a02ea93922ff` (PR #7, preserved).
- Implementation commit: `66b8f6c8f428d7a6f35012f9aff470761af39614` (all code/workflow/docs/new reports).
- Report commit-reference update: `bb064fc63a02011af4b5ec942ddb49ee4ea6e945`.
- CI portability fix commit: `ce0c6d3f40acbfca207c8621ec6b43c9f61cc65c` — replaced `Get-FileHash` with portable .NET SHA-256 helper after GitHub Windows runner lacked that cmdlet; signing/MSIX regression job then passed.
- **Draft PR #8:** <https://github.com/gytech2026/GYTech-PatientSim-Pro/pull/8> — open, draft, base `main`, head `release/microsoft-store-msix-v1.0.2`; not merged.
- **CI on `ce0c6d3f40acbfca207c8621ec6b43c9f61cc65c` — all successful:**
  - CI: <https://github.com/gytech2026/GYTech-PatientSim-Pro/actions/runs/50633094303>
  - Security: <https://github.com/gytech2026/GYTech-PatientSim-Pro/actions/runs/50633094274>
  - Code quality: <https://github.com/gytech2026/GYTech-PatientSim-Pro/actions/runs/50633094226>
- Successful check-runs include: CI result; Chromium simulation tests; Ubuntu 26.04 compatibility (non-blocking); **Signing gate and MSIX unit tests (Windows)**; Repository validation; Dependency audit and secret review; Structure/syntax/links/screenshots.
- Earlier CI on `bb064fc` failed only the new Windows job because the GitHub runner lacked `Get-FileHash`; fixed in `ce0c6d3`; do not treat the older failed run as current.
- The manual **Microsoft Store MSIX** workflow and the manual **Microsoft Store Windows Release** workflow were **NOT dispatched** (missing owner identity/Partner Center secrets; no trusted Authenticode certificate; no tag). No Store submission/publish occurred. No merge/tag/release performed.
- The docs commit that records this CI/PR section is the branch head after this report; no additional code/test changes are made in that docs commit.
