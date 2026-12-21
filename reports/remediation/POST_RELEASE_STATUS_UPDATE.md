# Post-Release Status Update — GYTech PatientSim Pro v1.0.2

**Verification date:** 2026-12-21 (Asia/Singapore)  
**Repository:** `gytech2026/GYTech-PatientSim-Pro`  
**Release build commit:** `b040c42315992ae88d8f143d6c7425162f75dc81`
**Tag / GitHub Release:** [`v1.0.2`](https://github.com/gytech2026/GYTech-PatientSim-Pro/releases/tag/v1.0.2)  
**Release channel:** **Stable GitHub Release** (not draft, not prerelease)  
**Microsoft Store status:** **available now** — <https://apps.microsoft.com/detail/9NQHGDWGPKBX>

> This document records the status after the owner published the v1.0.2 GitHub
> Release and the Microsoft Store listing went live. Earlier remediation reports
> are retained as historical evidence of the pre-release state where they say
> "blocked", "unpublished", "not tagged", "secrets missing", or "no production
> MSIX". Those statements are superseded for current release status by this
> document.

## GitHub Release verification

The GitHub Releases API was queried on 2026-12-21 (Asia/Singapore):

| Field | Verified value |
|---|---|
| Tag | `v1.0.2` → `b040c42315992ae88d8f143d6c7425162f75dc81` |
| Release state | published, `draft=false`, `prerelease=false` |
| Published at | `2026-12-20T17:01:02Z` |
| Target | `main` |
| Release URL | https://github.com/gytech2026/GYTech-PatientSim-Pro/releases/tag/v1.0.2 |

The four published assets and their GitHub-provided SHA-256 digests:

| Asset | Bytes | SHA-256 |
|---|---:|---|
| `GYTech-PatientSim-Pro-Portable-v1.0.2.zip` | 153,687,719 | `c93a7e0a38ce695dd596fdc12c0cb7122fbfe058852fa6dea38e045fa564c363` |
| `GYTech-PatientSim-Pro-Setup-v1.0.2.exe` | 121,755,035 | `bcd3227594aa7ffe5632c8425ef4d189df918c75f0d7d0ca2e38faede4021b59` |
| `GYTech-PatientSim-Pro-x64-v1.0.2.msi` | 127,676,416 | `eb177da94dab179f732f21913058a8d76efc64c84ac1218691b874316b76f091` |
| `SHA256SUMS.txt` | 316 | `cc03f4843ee2b5273d8276e72a9540fbbfb96b02889492df5d2c3ad4ea6cd415` |

These GitHub assets are the Windows x64 direct-distribution packages and remain
**unsigned**. They are separate from the Microsoft Store MSIX package. No
Authenticode signing or Store approval is claimed for them.

## Protected `main` and PR #10

- **PR #10** was merged by the repository owner into `main` on 2026-12-20.
- Merge commit: `b040c42315992ae88d8f143d6c7425162f75dc81` (squash merge; parent `ca46696a6ba7382e9e16714cd912729ef654a922`).
- Approved PR head: `3a76454e038d0563e2e468f0c26172f4dc7761b0`.
- `main` contains the complete approved changes: approved-head tree and `main` tree are both `1c4b6896d6b3a457cbe2310c0bd5480f32b53959`; diff is empty (0 files).
- All seven merge-commit check-runs passed: CI result, Chromium simulation tests, Signing gate and MSIX unit tests (Windows), Ubuntu compatibility, Repository validation, Dependency audit and secret review, and structure/syntax/links/screenshots.

## Production MSIX from protected `main`

- **Workflow run:** `50646865440` — <https://github.com/gytech2026/GYTech-PatientSim-Pro/actions/runs/50646865440>
- **Event / ref / head:** `workflow_dispatch`, `main`, `b040c42315992ae88d8f143d6c7425162f75dc81`
- **Result:** **success**, all steps 1–17 passed (tests, identity gate, `msstore init`, `msstore package --arch x64`, package validation, WACK, SHA-256 recheck, artifact uploads). No Store submission or publication step exists in the workflow.
- **Package artifact:** `microsoft-store-msix-v1.0.2`, artifact ID **17374871587**, compressed 173,729,038 bytes.
- **Validation evidence:** `microsoft-store-msix-validation-evidence`, artifact ID **17374423578**, 48,403 bytes.
- **Package:** `GYTech PatientSim Pro 1.0.2.appx` — **173,825,412 bytes** — SHA-256 **`4039759c3252196f2a993f0c379392fdff646de2331eab78d0967a476f00210f`**. Independent recomputation from the downloaded artifact matched `SHA256SUMS.txt` and `BUILD-MANIFEST.json`.
- **Manifest:** Identity `GYTechDigitalServicesSolu.GYTechPatientSimPro`; Publisher `CN=D2C9AE3F-0891-4B86-8DAB-2B57B876A9A9`; Version `1.0.2.0`; Architecture `x64`; DisplayName `GYTech PatientSim Pro`; PublisherDisplayName `GYTech | Digital Services Solutions`; Executable `app\GYTech PatientSim Pro.exe`; EntryPoint `Windows.FullTrustApplication`; only `runFullTrust` capability. Unsigned Store-only artifact (`hasAppxSignature=false`).
- **Package validation:** **39 passed / 0 failed**. Asset dimensions: StoreLogo 50×50, Square44x44Logo 44×44, Square150x150Logo 150×150, Wide310x150Logo 310×150.
- **WACK:** overall **PASS**, `PARTIAL_RUN=false`, exit 0; **23 tests PASS / 1 optional test FAIL** — only `Blocked executables` (Electron/Chromium runtime `CreateProcessW` and blocked-executable string references; inspected and documented, no suppression or bypass). `App resources` passes.

## Current Microsoft Store status

The Microsoft Store listing is **live and available now**:
<https://apps.microsoft.com/detail/9NQHGDWGPKBX> (page verified HTTP 200 with
title “GYTech PatientSim Pro” on 2026-12-21).

The Store package is the MSIX above, built from protected `main` with the official
Partner Center identity. The repository workflows do not submit or publish to
Microsoft Store; the owner-managed submission has been published by Microsoft
Store. Store distribution signing is handled by Microsoft Store. The GitHub
MSI/Setup EXE/Portable ZIP remain separate, unsigned assets.

No new tag, GitHub Release, Store submission, Store upload, or Store publication
was performed by the verification work recorded here; the owner created the
v1.0.2 Release and manages the Store submission separately.
