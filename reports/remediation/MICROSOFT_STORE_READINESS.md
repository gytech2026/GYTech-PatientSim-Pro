# Microsoft Store Readiness — GYTech PatientSim Pro v1.0.2

> **Historical pre-release snapshot — status superseded.** Current status:
> v1.0.2 is **published stable on GitHub Releases** and the Microsoft Store
> listing is **live and available now** at <https://apps.microsoft.com/detail/9NQHGDWGPKBX>. See
> [`POST_RELEASE_STATUS_UPDATE.md`](POST_RELEASE_STATUS_UPDATE.md).

> **UPDATE — official identity received and configured.** Identity `GYTechDigitalServicesSolu.GYTechPatientSimPro`, Publisher `CN=D2C9AE3F-0891-4B86-8DAB-2B57B876A9A9`, reserved display name `GYTech PatientSim Pro`, Product ID `9NQHGDWGPKBX`, Publisher Display Name `GYTech | Digital Services Solutions` are set as the five existing repository variables and identity gate validation passes. See [`PARTNER_CENTER_IDENTITY_HANDOFF.md`](PARTNER_CENTER_IDENTITY_HANDOFF.md). **Still BLOCKED:** all four Partner Center automation encrypted secrets (`PARTNER_CENTER_TENANT_ID`, `PARTNER_CENTER_SELLER_ID`, `PARTNER_CENTER_CLIENT_ID`, `PARTNER_CENTER_CLIENT_SECRET`) are missing; workflow not dispatched; no production MSIX/WACK/artifact/Store submission. Rows below stating identity is unsupplied are superseded by the handoff.

**Date:** 2026-12-20 (Asia/Singapore)
**Target:** Microsoft Store MSIX/AppX, x64, version `1.0.2.0`, existing Partner Center account
**Publisher Display Name:** `GYTech | Digital Services Solutions`
**Overall status: BLOCKED.** Do not claim Microsoft Store submission readiness: the actual Partner Center identity has not been supplied/verified, no production MSIX has been built or WACK-tested, the Store listing is not approved, and no Store submission/certification has occurred. The MSIX pipeline is implemented and test-fixture validated for owner review.

---

## 1. Readiness gates

| Gate | Status | Evidence / blocker |
|---|---|---|
| MSIX migration architecture / official Electron `msstore` route | **PASS** | Official docs and msstore-cli v0.4.5 source reviewed; manual workflow and scripts implemented; see `MSIX_MIGRATION_REPORT.md` |
| Microsoft Store Developer CLI available | **PASS** | msstore v0.4.5 downloaded from official release with matching SHA-256; `.NET 9 Desktop Runtime` present |
| Owner Publisher Display Name enforced | **PASS** | Exact `GYTech | Digital Services Solutions`; mismatch rejected by identity and MSIX verifiers |
| Actual Partner Center Package Identity Name | **PASS** | Official `GYTechDigitalServicesSolu.GYTechPatientSimPro`; repository variable set and verified; see identity handoff |
| Actual Partner Center Package Identity Publisher | **PASS** | Official `CN=D2C9AE3F-0891-4B86-8DAB-2B57B876A9A9`; repository variable set and verified |
| Actual reserved app display name | **PASS** | Official `GYTech PatientSim Pro`; repository variable set and verified |
| Actual Product ID | **PASS** | Official `9NQHGDWGPKBX`; repository variable set and verified |
| Partner Center automation credentials (tenant/seller/client id/secret) | **OWNER ACTION REQUIRED / BLOCKED** | Required encrypted GitHub secrets not configured; no `msstore init/package` production run possible |
| `msstore init` production identity retrieval | **BLOCKED** | Requires actual Product ID + credentials |
| Production MSIX built via msstore | **BLOCKED** | Identity/credentials missing; only test-only AppX fixture built through underlying electron-builder AppX route |
| Test-fixture AppX build mechanics (real Electron app) | **PASS** | Temp fixture, test-only identity: x64, version 1.0.2.0, 79 entries, `runFullTrust`, actual app.asar/exe, unsigned Store-only; `verify-msix.ps1` 35/35 PASS; never staged/published |
| MSIX manifest/package verifier | **PASS** | 20/20 synthetic negative/positive fixtures; 35/35 real fixture; fail-closed |
| Identity gate | **PASS** | 11/11 fixtures; missing env exits 1 listing missing fields |
| Windows App Certification Kit on production package | **NOT EXECUTED / BLOCKED** | WACK requires administrator; local non-elevated run returns NOT EXECUTED exit 2; workflow WACK step not dispatched; no WACK pass claimed |
| Production MSIX installed-package smoke | **BLOCKED** | No production MSIX built |
| Store listing text/features/category/keywords | **PARTIALLY COMPLETE** | Draft in `STORE_LISTING_METADATA.md`; owner approval required |
| Store logo/artwork and screenshots | **PARTIALLY COMPLETE / OWNER ACTION REQUIRED** | 16 real 1600×926 screenshots and existing 1024×1024 icon assets; default AppX package logos need owner review/final branded artwork; not uploaded |
| Certification notes / age-rating preparation | **PARTIALLY COMPLETE / OWNER ACTION REQUIRED** | Draft notes/questionnaire preparation; owner must complete actual Partner Center age rating; no rating assigned |
| Privacy policy canonical URL on `main` | **OWNER ACTION REQUIRED** | v1.0.2 policy exists on release branch; `main` was stale v1.0.1 policy; owner must merge/verify canonical URL before Store entry |
| Verified privacy/security/support contacts | **OWNER ACTION REQUIRED** | Placeholders remain; no email/phone/postal/business registration invented; GitHub Issues is verified public support channel |
| Store submission / Microsoft certification | **NOT EXECUTED** | Prohibited without explicit owner approval; no submit action implemented; nothing submitted |
| No automatic Store publish | **PASS** | `microsoft-store-msix.yml` has only `workflow_dispatch` + build/validate job; no publish job, no `msstore publish`, no `continue-on-error` |
| Signing path separation | **PASS** | MSIX Store path independent of GitHub MSI/EXE Authenticode path; Store signing never treated as MSI/EXE proof |
| GitHub MSI/EXE Authenticode release | **BLOCKED** | Strict gate still reports 1 valid Microsoft DLL / 9 NotSigned; no trusted Authenticode certificate |
| Existing v1.0.1 release immutability / no v1.0.2 tag/release | **PASS** | v1.0.1 remains latest published; no v1.0.2 tag/release created; no Store submission |

---

## 2. What is ready for owner review

1. **Manual MSIX workflow** `.github/workflows/microsoft-store-msix.yml` (Windows 2025, Node 24, .NET 9 Desktop Runtime, npm ci, validation, secret scan, full tests, all new regression tests, pinned msstore install, identity gate, `msstore init/package`, verifier, WACK, final SHA-256 recheck, artifact/evidence upload; no publish).
2. **Identity and project verification** (`validate-msix-identity.mjs`, `validate-msstore-project.mjs`) with no invented values.
3. **Build orchestration** (`build-msix.ps1`) using the official Electron integration; package staging/checksums/manifest (`stage-msix.mjs`); dedicated verifier (`verify-msix.ps1`); WACK runner (`run-wack.ps1`).
4. **Test evidence** under `reports/remediation/` including fixture builds and every negative condition.
5. **Store listing draft** and certification preparation in `STORE_LISTING_METADATA.md`.
6. **GitHub MSI/EXE path** stays independently Authenticode-gated and blocked until a trusted certificate is provided.

## 3. What is NOT ready and why

- **No production MSIX.** Missing actual Partner Center Package Identity Name, Package Identity Publisher, reserved display name, Product ID; missing Partner Center automation credentials.
- **No WACK result for the production package.** Local `appcert.exe` requires elevation; manual workflow not dispatched; fixture WACK not executed. WACK is not claimed passed.
- **No installed production-MSIX smoke test.**
- **No Store listing approval, age rating, pricing/markets, artwork approval or certification.** Listing is a draft only.
- **No Store submission.** Microsoft Partner Center has not been accessed/modified; no legal agreement accepted; no Store certification.
- **No authenticated production identity comparison.** `msstore init` uses actual Partner Center data only when credentials are supplied.

## 4. Exact owner actions to move from BLOCKED to reviewable package

1. Supply actual Partner Center Product Identity values as repository variables:
   `MSSTORE_PACKAGE_IDENTITY_NAME`, `MSSTORE_PACKAGE_IDENTITY_PUBLISHER`, `MSSTORE_PACKAGE_DISPLAY_NAME`, `MSSTORE_PRODUCT_ID`, `MSSTORE_PUBLISHER_DISPLAY_NAME` (exact publisher display name).
2. Add encrypted Partner Center automation secrets:
   `PARTNER_CENTER_TENANT_ID`, `PARTNER_CENTER_SELLER_ID`, `PARTNER_CENTER_CLIENT_ID`, `PARTNER_CENTER_CLIENT_SECRET` (least privilege; never print/commit).
3. Dispatch the manual **Microsoft Store MSIX** workflow, review identity validation, package manifest, SHA-256, verifier report and WACK XML. If anything fails, do not submit.
4. Review/approve listing text, category, keywords, pricing/markets, screenshots, final logo assets, age-rating answers; provide verified privacy/security/support contacts; merge/publish privacy policy and verify canonical URL.
5. Only after owner approval of the actual production package/WACK/listing: manually upload/submit in Partner Center (not part of this workflow). Microsoft Store handles official distribution signing and certification. No automatic submission is implemented.

## 5. Status summary

**BLOCKED** — owner identity and Partner Center automation credentials are missing; production MSIX not built/tested; WACK not executed; listing not approved; no Store submission/certification. Engineering pipeline/test-fixture evidence is ready for owner review, but that is **not** Store submission readiness.
