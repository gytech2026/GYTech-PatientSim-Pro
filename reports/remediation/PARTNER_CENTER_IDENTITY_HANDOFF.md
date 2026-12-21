# Partner Center Identity Handoff — GYTech PatientSim Pro v1.0.2 MSIX

> **Historical pre-release snapshot — status superseded.** Current status:
> v1.0.2 is **published stable on GitHub Releases** and the Microsoft Store
> listing is **live and available now** at <https://apps.microsoft.com/detail/9NQHGDWGPKBX>. See
> [`POST_RELEASE_STATUS_UPDATE.md`](POST_RELEASE_STATUS_UPDATE.md).

**Date:** 2026-12-20 (Asia/Singapore)
**Repository:** `gytech2026/GYTech-PatientSim-Pro`
**Branch:** `release/microsoft-store-msix-v1.0.2`
**Draft PR:** <https://github.com/gytech2026/GYTech-PatientSim-Pro/pull/8>
**Status: BLOCKED — production MSIX NOT built.** Official identity is supplied, validated and mapped to the five existing repository variables. All four required Partner Center automation secrets are missing. The manual workflow was not dispatched; no production `msstore init`/`msstore package`, no production MSIX, no WACK, no artifact upload and no Store submission occurred.

---

## 1. Official verified application identity (owner/Partner Center supplied)

| Partner Center field | Official value | Existing `MSSTORE_*` repository variable | Variable set / verified |
|---|---|---|---|
| Package Identity Name | `GYTechDigitalServicesSolu.GYTechPatientSimPro` | `MSSTORE_PACKAGE_IDENTITY_NAME` | **PASS** — set via GitHub API; retrieved and exact match |
| Package Identity Publisher | `CN=D2C9AE3F-0891-4B86-8DAB-2B57B876A9A9` | `MSSTORE_PACKAGE_IDENTITY_PUBLISHER` | **PASS** — exact match |
| Reserved Application Display Name | `GYTech PatientSim Pro` | `MSSTORE_PACKAGE_DISPLAY_NAME` | **PASS** — exact match |
| Store Product ID | `9NQHGDWGPKBX` | `MSSTORE_PRODUCT_ID` | **PASS** — exact match |
| Publisher Display Name | `GYTech | Digital Services Solutions` | `MSSTORE_PUBLISHER_DISPLAY_NAME` | **PASS** — exact match |
| Package Family Name (reference) | `GYTechDigitalServicesSolu.GYTechPatientSimPro_r3g84y9ehfmmt` | — (not needed by packaging workflow) | Recorded from official handoff; not used to fabricate manifest values |
| Store URL (reference) | <https://apps.microsoft.com/detail/9NQHGDWGPKBX> | — | Official reference URL; not a publish operation |

All five repository variables were created using their **existing names** (no workflow variable renamed). GitHub Actions Variables API after creation returned `total_count=5` with exactly these values. Local `node scripts/msix/validate-msix-identity.mjs` using these env values: **PASS, exit 0**; evidence updated in [`MSIX_IDENTITY_VALIDATION.json`](MSIX_IDENTITY_VALIDATION.json) (`valid: true`, all five fields `present`).

**Identity variable configuration: PASS.** These are non-secret Store identity metadata; no credentials are in them.

---

## 2. Required Partner Center automation secrets — PRESENT / MISSING

The workflow reads these four **GitHub encrypted secrets** exclusively for the build step:

| Workflow secret reference | Env variable passed to `scripts/msix/build-msix.ps1` | Presence |
|---|---|---|
| `PARTNER_CENTER_TENANT_ID` | `MSSTORE_TENANT_ID` | **MISSING** |
| `PARTNER_CENTER_SELLER_ID` | `MSSTORE_SELLER_ID` | **MISSING** |
| `PARTNER_CENTER_CLIENT_ID` | `MSSTORE_CLIENT_ID` | **MISSING** |
| `PARTNER_CENTER_CLIENT_SECRET` | `MSSTORE_CLIENT_SECRET` | **MISSING** |

Verified via GitHub Actions Secrets API (names only; **no secret values were requested or printed**):
- repository secrets: `total_count = 0`;
- environment `release`: `total_count = 0`;
- environment `github-pages`: `total_count = 0`.

`scripts/msix/build-msix.ps1` explicitly checks all four env names and fails before calling `msstore` when any is missing. `msstore reconfigure` is the only place the values are passed; captured output is redacted for secret values before display. **No placeholder credentials were created; authentication success is NOT claimed.**

### Exact owner configuration steps

1. Obtain the existing Partner Center automation / Microsoft Entra app credentials (tenant ID, seller ID, client ID, client secret) with least privilege for MS Store product/package operations.
2. In GitHub: **Settings → Secrets and variables → Actions → New repository secret**, create exactly:
   - `PARTNER_CENTER_TENANT_ID`
   - `PARTNER_CENTER_SELLER_ID`
   - `PARTNER_CENTER_CLIENT_ID`
   - `PARTNER_CENTER_CLIENT_SECRET`
3. Do not paste secret values into source, variable values, issues, chat, reports or logs. Do not commit them.
4. With all four present and the five identity variables already set, run the manual **Microsoft Store MSIX** workflow (`workflow_dispatch`) on branch `release/microsoft-store-msix-v1.0.2`/PR #8. It runs the full validation/tests, `msstore reconfigure`, `msstore init`, project identity verification, `msstore package --arch x64`, staging, package verifier and WACK, then uploads the artifact/evidence. It never publishes/submits.
5. Review the workflow logs, `MSIX_PROJECT_IDENTITY_VALIDATION.json`, `MSIX_PACKAGE_VALIDATION.json`, `WACK_RESULT.json`/`WACK_REPORT.xml`, built manifest and SHA-256 before any owner-approved Store submission.

---

## 3. Workflow identity validation and Product ID context

`.github/workflows/microsoft-store-msix.yml` maps the five repository variables into the existing `MSSTORE_*` env names at job level. `node scripts/msix/validate-msix-identity.mjs` runs before msstore packaging and requires **all five** present; exact Publisher Display Name; valid Identity Name/Publisher/Product ID formats. Missing identity fails closed.

After `msstore init` writes the actual Partner Center identity into `package.json`, `node scripts/msix/validate-msstore-project.mjs` compares:
- `build.appx.identityName` == `MSSTORE_PACKAGE_IDENTITY_NAME`,
- `build.appx.publisher` == `MSSTORE_PACKAGE_IDENTITY_PUBLISHER`,
- `build.appx.publisherDisplayName` == `MSSTORE_PUBLISHER_DISPLAY_NAME`,
- `build.appx.displayName` == `MSSTORE_PACKAGE_DISPLAY_NAME`,
- `msstoreCliAppId` == `MSSTORE_PRODUCT_ID`,
- `build.appx.applicationId` == `App`.

The built package is then inspected by `scripts/msix/verify-msix.ps1`, which requires the manifest:
- `<Identity Name="GYTechDigitalServicesSolu.GYTechPatientSimPro" Publisher="CN=D2C9AE3F-0891-4B86-8DAB-2B57B876A9A9" Version="1.0.2.0" ProcessorArchitecture="x64">`,
- `<Properties><DisplayName>GYTech PatientSim Pro</DisplayName><PublisherDisplayName>GYTech | Digital Services Solutions</PublisherDisplayName>…`,
- `Application Id="App"`, executable `app\GYTech PatientSim Pro.exe`, `EntryPoint="Windows.FullTrustApplication"`, assets, `runFullTrust` only, unsigned Store-only artifact, exact SHA-256.

**Store Product ID usage:** `MSSTORE_PRODUCT_ID` is used only in the Store integration context — as `msstore init --appId` to retrieve the actual Partner Center app/identity, to validate the `msstoreCliAppId` that msstore writes, and as metadata in the staging manifest/report. It is **not** used as MSIX Identity Name, Publisher, DisplayName or PublisherDisplayName. No Product ID value was substituted into a manifest identity field.

**Actual production manifest verification: NOT EXECUTED / BLOCKED** — no production package exists because secrets are missing. The validation rules above are implemented and covered by synthetic/fixture tests (see `MSIX_VERIFIER_TESTS.json`, `MSIX_IDENTITY_TESTS.json`); they are not evidence that an actual production manifest was observed.

---

## 4. Credential handling and no-submission guarantees

- Four Partner Center credentials are referenced **only** via `${{ secrets.PARTNER_CENTER_* }}` on the build step; never in `vars`, source, docs or logs. (Variable names contain `MSSTORE_*` only for non-secret identity.)
- No secret values were requested, read, printed, stored or committed in this remediation. Secret presence was checked by names/count only.
- `microsoft-store-msix.yml` trigger: `workflow_dispatch` only. Jobs: only `build-validate-msix`; **no publish job, no `msstore publish`, no `msstore submission`, no GitHub release action**, no `continue-on-error`.
- `scripts/msix/build-msix.ps1` invokes only `msstore reconfigure`, `init`, `package`; no publish/submit command exists. `stage-msix.mjs` manifest records `automaticSubmit: false`, `ownerApprovalRequired: true`.
- GitHub MSI/EXE release workflow remains separate and blocked pending trusted Authenticode; Store MSIX signing is not used as proof MSI/EXE is signed.

---

## 5. Current execution outcome (must be read literally)

| Item | Status |
|---|---|
| Remote branch head inspected / PR #8 status | **PASS** — head `38e7d25…` before this handoff; PR #8 open, draft, mergeable/clean, 9 commits |
| Five official identity values mapped to existing `MSSTORE_*` variables | **PASS** — set via API, exact-match verification passed |
| Identity gate local validation with official values | **PASS** — `valid=true`, all five present |
| Four Partner Center encrypted secrets present | **FAIL presence check — all four MISSING** |
| Workflow identity validation / application integration | **PASS statically** |
| Production `msstore init` / `msstore package` | **NOT EXECUTED — BLOCKED by missing automation secrets** |
| Production x64 MSIX version 1.0.2.0 | **NOT BUILT** |
| Production manifest Identity/Publisher/PublisherDisplayName validation against official values | **NOT EXECUTED** — no production package |
| Production SHA-256 | **NOT AVAILABLE** — no production package |
| WACK | **NOT EXECUTED** (workflow not dispatched; local elevation blocked in prior step) |
| GitHub workflow artifact uploaded | **NO** — workflow not dispatched; only previous test-only fixture evidence, never production |
| Store submission/publish | **NOT PERFORMED** — no operation exists in pipeline |
| v1.0.1 release/tags | **UNTOUCHED** — v1.0.1 remains latest published stable |
| v1.0.2 tag / GitHub Release | **NONE** — verified via GitHub API |

**Exact blocker:** missing encrypted repository secrets `PARTNER_CENTER_TENANT_ID`, `PARTNER_CENTER_SELLER_ID`, `PARTNER_CENTER_CLIENT_ID`, `PARTNER_CENTER_CLIENT_SECRET`. Until the owner configures them, the manual workflow cannot authenticate to Partner Center and must not be reported as a production MSIX build.

**Final status for this handoff: BLOCKED — identity verified, credentials missing; production MSIX not built, WACK not executed, no artifact uploaded, Store submission not performed.**
