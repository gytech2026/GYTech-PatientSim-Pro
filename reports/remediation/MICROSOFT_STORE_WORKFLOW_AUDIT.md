# Microsoft Store Workflow Engineering Audit — PR #7

> **Historical pre-release audit — status superseded.** Current status: v1.0.2 is
> **published stable on GitHub Releases** and the Microsoft Store listing is
> **live and available now** at <https://apps.microsoft.com/detail/9NQHGDWGPKBX>. See
> [`POST_RELEASE_STATUS_UPDATE.md`](POST_RELEASE_STATUS_UPDATE.md).

**Status:** PASS (structural/static validation and failure-path tests); actual signing/publishing **NOT EXECUTED / BLOCKED** (no trusted certificate, no tag, no release by design)
**Date:** 2026-12-20 (Asia/Singapore)
**Workflow:** `.github/workflows/microsoft-store-release.yml`
**Related scripts:** `scripts/assert-signing-secrets.ps1`, `scripts/verify-signatures.ps1`, `scripts/stage-microsoft-store.mjs`, `scripts/verify-release-gates.ps1`, `scripts/test-release-gates.ps1`, `scripts/dependency-security-audit.mjs`
**Commit audited:** `ce463878adf1ed6e49e207c0e363cfc7a6b696b3` (plus report/hash commits on the same PR branch)

---

## 1. Validation categories

### A. Validated locally (static/configuration, executed)

| Area | Finding | Result |
|---|---|---|
| Trigger | `on: workflow_dispatch` only, manual input `publish_release` boolean default **false** | PASS — manual-only; no push/tag trigger |
| YAML syntax | All 6 workflow YAML files parsed with bundled `js-yaml` | PASS |
| Actionlint | **actionlint 1.7.12**: zero findings on `microsoft-store-release.yml`; only known stale-label notice for pre-existing `ubuntu-26.04` in `ci.yml` | PASS for this workflow |
| Permissions | Default `contents: read`; only `publish` job raises `contents: write`; environment `release` on publish | PASS — least privilege |
| Runner / Node | `windows-2025`, Node 24, `npm ci` from committed lockfile | PASS (electron-builder 26.18.1 + Electron 45.8.2 build also verified locally on Windows 11 x64; GitHub-hosted runner not triggered) |
| Concurrency | `microsoft-store-release`, `cancel-in-progress: false` | PASS |
| Build | `npm ci` → validate → secret scan → full test → secrets-presence gate → `desktop:build:store:signed` (MSI, NSIS, ZIP) | PASS by static inspection and local key steps |
| Signing configuration | electron-builder signs all packaged `.exe`/`.dll`, SHA-256 digest, RFC 3161 `http://timestamp.digicert.com`; workflow adds `-c.forceCodeSigning=true` | PASS (configuration; actual signing blocked) |
| Secrets | `WINDOWS_CSC_LINK` / `WINDOWS_CSC_KEY_PASSWORD` mapped only via `env:` secrets; scripts print presence only; no values in repo/logs | PASS (inspection + missing/presence test) |
| Authenticode verification | `verify-signatures.ps1 -RequireSigned`: `Valid` + SignTool `/pa /all /v` exit 0 + verified timestamp + code-signing EKU; checks MSI, Setup EXE and all discovered PE files; records SHA-256, signer, thumbprint, dates, timestamp, EKU | PASS (logic tested on unsigned build; real signed build not executed) |
| Stage | `stage-microsoft-store.mjs --require-signed` requires report version, `valid == total > 0`, `allValid`, `allTimestamped`, and per-artifact SHA-256/Valid/SignTool/timestamp evidence for MSI and Setup EXE | PASS — rejects current unsigned build (exit 1) |
| Manifest / checksums | BUILD-MANIFEST contains Electron 45.8.2 toolchain, version/commit, artifact bytes/SHA-256, signing and submission flags; SHA256SUMS checked twice (manifest + sums file) | PASS |
| Artifacts | Build job uploads `dist/microsoft-store/` and signature report (with `if: always()` for report); retention 30 days | PASS (configuration) |
| Publish dependency | `publish` needs `build-and-verify`; runs only when `inputs.publish_release == true` | PASS |
| Tag verification | `verify-release-gates.ps1` resolves `v<version>` via `git rev-list -n 1`; fails if missing or not at checked-out HEAD; never creates a tag | PASS — tested missing tag in isolated invocation; no tag created |
| Manifest integrity before publish | `verify-release-gates.ps1`: version, commit, artifact sizes/hashes, SHA256SUMS hashes; requires manifest `signing.verified` and `microsoftStore.submissionReady` | PASS — failure paths tested |
| Release overwrite protection | Publish step checks `gh release view $tag`; if it exists → error before `gh release create`; no `--clobber`; `--verify-tag` | PASS (inspection); legacy `desktop-release.yml` also no longer uses `--clobber` |
| RS256/publish content | Publishes MSI, Setup EXE, optional ZIP, SHA256SUMS, BUILD-MANIFEST, SIGNATURE-REPORT with release notes; no unsigned artifact reaches publish because the gate fails closed | PASS (inspection) |
| Release notes path | `docs/RELEASE_NOTES_v$tag.md` exists for v1.0.2 (`v$tag` = `vv1.0.2`!! **BUG RISK — see finding below**) | **FAIL — corrected before publish** |

### B. Finding corrected during this audit: release-notes path

The workflow computed `$tag = "v$version"` (e.g. `v1.0.2`) then set
`$notes = "docs/RELEASE_NOTES_$tag.md"` which would resolve to
`docs/RELEASE_NOTES_vv1.0.2.md` (double `v`) and fail publish after signing.
**Fixed in the workflow to `docs/RELEASE_NOTES_$version.md`** (or `v$tag`).
No release/tag was created to test this; the path is checked statically and the
owner must not run publish until the corrected commit is the tagged HEAD.

### C. Automated tests executed (failure-closed gates)

`powershell -NoProfile -ExecutionPolicy Bypass -File scripts/test-release-gates.ps1`
on unsigned local final build, using only temp copies under `%TEMP%` (no tag,
no signing, no publish): **9/9 PASS**, results in
[`WORKFLOW_GATE_TESTS.json`](WORKFLOW_GATE_TESTS.json).

| Test | Expected failure | Actual |
|---|---|---|
| Missing signing secrets | non-zero before build | PASS — exit 1, message says not configured |
| Dummy non-empty secret presence | presence gate exit 0, values not printed | PASS — exit 0; dummy values absent from output; presence is **not** proof of cert |
| `verify-signatures.ps1 -RequireSigned` on unsigned artifacts | non-zero | PASS — exit 1 |
| `stage-microsoft-store.mjs --require-signed` | non-zero, refuses staging | PASS — exit 1 “Refusing to stage…” |
| Missing tag `v0.0.0-no-such-tag` | non-zero, tag does not exist; no tag created | PASS — exit 1 |
| Manifest commit mismatch | non-zero | PASS — exit 1 |
| SHA256SUMS mismatch | non-zero | PASS — exit 1 |
| Manifest artifact hash mismatch | non-zero | PASS — exit 1 |
| Hash-consistent but unsigned manifest | publish gate rejects | PASS — exit 1 |

Additional executed gates:

- `verify-signatures.ps1` normal run on final unsigned build: total 10, valid 1,
  NotSigned 9, invalid 0, missing 0, `allValid=false`, `allTimestamped=false`.
  Only `d3dcompiler_47.dll` (Microsoft) valid; MSI, Setup EXE, app EXE,
  `dxcompiler.dll`, `ffmpeg.dll`, `GYTech PatientSim Pro_wer.dll`,
  `vk_swiftshader.dll`, `vulkan-1.dll`, `resources/elevate.exe` NotSigned.
- `npm run audit:dependencies`: full tree 0 critical / 0 high / 12 moderate;
  production filter 0; Electron 45.8.2 supported by live official schedule and
  no Electron advisory; no exceptions. **PASS**.
- GitHub **Security** workflow run
  <https://github.com/gytech2026/GYTech-PatientSim-Pro/actions/runs/50626908562>
  completed **success** on `ce46387` — this is the redesigned audit gate in CI,
  not a signing run.

### D. Not executed / blocked

| Activity | Status | Reason |
|---|---|---|
| Real certificate signing with `WINDOWS_CSC_LINK` / password | **BLOCKED** | No trusted code-signing certificate available; do not purchase/generate fake certs |
| End-to-end certificate chain / EKU / timestamp verification of our signed MSI/EXE | **BLOCKED** | Depends on real signing; verification logic tested only against pre-signed Microsoft DLL and unsigned files |
| Triggering `microsoft-store-release.yml` build job on GitHub Actions | **NOT EXECUTED** | Manual-only workflow; not dispatched (no cert; avoid unnecessary run); local equivalent build/tests/QA passed |
| Publishing job / `gh release create` against GitHub | **NOT EXECUTED** | No tag/release created; prohibited by task; tests used isolated fixtures |
| Real publish of v1.0.2 / Microsoft Store submission | **NOT EXECUTED — BLOCKED** | Not signed; no tag; no Partner Center action |

---

## 2. Critical signing requirements — checklist

| Requirement | Status |
|---|---|
| Refuse to continue when trusted signing credentials unavailable | PASS — `assert-signing-secrets.ps1` early exit; `forceCodeSigning=true`; verification/stage gates |
| Certificate validity / validity period | PASS (verification logic): `Get-AuthenticodeSignature` Status `Valid`, signer NotBefore/NotAfter recorded; timestamped certificates accepted per Authenticode rules; SignTool chain verification |
| Certificate chain trust | PASS (logic): `Status=Valid` trusted-chain evaluation by Windows + SignTool `/pa /all /v` exit 0 |
| Code-signing EKU | PASS (logic): requires `1.3.6.1.5.5.7.3.3` in signer certificate extensions |
| Authenticode signature validity | PASS (logic): Status Valid + SignTool `/pa /all /v` exit 0 |
| Timestamp validity | PASS (logic): `TimeStamperCertificate` required + SignTool verified timestamp; no untimestamped file counts valid |
| All required packaged PE files | PASS: signature gate enumerates packaged win-unpacked PE + installers dynamically (10 files on final build; 8 PE) |
| MSI signature | PASS (logic): MSI in signature gate and per-artifact signing evidence in stage |
| Setup EXE signature | PASS (logic): NSIS Setup EXE in signature gate and per-artifact signing evidence in stage |
| Manifest integrity | PASS: manifest/SHA256SUMS/hash/size/commit gates; failures tested |
| No secret values in logs | PASS: scripts print presence only; reports/git contain no secrets; no dummy cert used for signing |

**No claim is made that a signed artifact exists or was verified.** The actual
signed build is **BLOCKED** by missing trusted certificate.

---

## 3. Workflow changes in this remediation

1. Secret-presence step now uses testable `scripts/assert-signing-secrets.ps1`.
2. Publish preflight now uses `scripts/verify-release-gates.ps1` (tag, manifest
   version/commit, artifact sizes/hashes, SHA256SUMS, signing/submission flags).
3. Fixed double-`v` release-notes path bug in the publish step (`$version` instead
   of `$tag`).
4. Existing signature/stage gates and manual-only trigger preserved; no weakening.
5. New security workflow uploads dependency audit evidence; manual Store workflow
   remains manual-only and was not dispatched.

---

## 4. Owner instructions (after trusted signing is obtained)

1. Confirm the final PR commit is on `main`/release branch as intended and merge
   approved PR (do not force-push/rewrite).
2. Configure trusted `WINDOWS_CSC_LINK` and `WINDOWS_CSC_KEY_PASSWORD` GitHub
   Secrets. For Microsoft Store, certificate must chain to a CA in the Microsoft
   Trusted Root Program (or eligible Azure Trusted Signing).
3. Create the version tag **only after** owner approval; the workflow never
   creates tags and will reject a missing/mismatched tag.
4. Run `microsoft-store-release.yml` with `publish_release=false` first; review
   the signature artifact and manifest. Only after confirming every package/PE
   is Valid/timestamped/EKU and evidence matches, run with `publish_release=true`
   (release job still refuses existing releases).
5. Update `SIGNATURE-REPORT.md/json` with real signer details and complete
   Partner Center manually. Do not claim completion earlier.

---

## 5. Residual limitations

- GitHub Actions runner execution of the Store workflow is **not executed**
  because it is manual and signing is blocked. Local build/QA uses Windows 11
  x64, not a `windows-2025` hosted runner; YAML/actionlint validated statically.
- `actionlint 1.7.12` flags only the pre-existing `ubuntu-26.04` label in
  `ci.yml`; no findings in Store workflow.
- `verify-signatures.ps1` EKU/timestamp logic was exercised against Microsoft's
  pre-signed `d3dcompiler_47.dll` (valid) and unsigned files; it cannot be fully
  proven for our future certificate until signed with a real trusted certificate.
- The actual publish `gh` command is not executed; its tag/release safeguards are
  inspected + gate scripts tested with isolated fixtures.
