# Complete Release Checklist — GYTech PatientSim Pro v1.0.2 (Microsoft Store preparation)

**Date:** 2026-12-20  
**Final status: BLOCKED — Microsoft Store submission requires trusted Authenticode code signing, which is unavailable.** Engineering preparation and local QA are complete; v1.0.2 is NOT published, NOT tagged, and NOT submitted to Partner Center.

| Acceptance item | Status | Evidence |
|---|---|---|
| Full repository audit completed | ✅ PASS | `reports/microsoft-store/INITIAL_AUDIT.md` |
| v1.0.2 release branch prepared | ✅ PASS | branch `release/microsoft-store-v1.0.2` from `main` @ `80300b0` |
| Version metadata synchronized | ✅ PASS | `package.json`/lock `1.0.2`; `APP_VERSION`, `index.html`, `CITATION.cff`, docs, MSI `1.0.2.0` |
| MSI x64 built | ✅ PASS | `release/GYTech-PatientSim-Pro-x64-v1.0.2.msi` (93,249,536 bytes); MSI Template `x64;1033` |
| EXE x64 installer built | ✅ PASS (secondary; x86 NSIS bootstrapper installing x64 app) | `release/GYTech-PatientSim-Pro-Setup-v1.0.2.exe` (88,338,554 bytes) |
| Portable ZIP built | ✅ PASS (not a Store package) | `release/GYTech-PatientSim-Pro-Portable-v1.0.2.zip` (112,537,082 bytes) |
| Silent installation verified | ✅ PASS | `QA_INSTALLER_RESULTS.json`: MSI `/qn /norestart` and NSIS `/S`; 72/72 |
| Offline installation verified | ✅ PASS (structural) | embedded payload; only `runAfterFinish`, `WixUIValidatePath`, `WixUIPrintEula` custom actions; no adapter disconnect test |
| Uninstallation verified | ✅ PASS | msiexec `/x` and NSIS `/S`; files/registration/shortcuts removed; user data preserved |
| Upgrade behaviour tested | ✅ PASS | MSI v1.0.1 → v1.0.2: single ARP entry `1.0.2.0`, EXE 1.0.2, smoke pass, user data preserved |
| Application security audited | ✅ PASS (reviewed controls) | `SECURITY_AUDIT.md`; IPC sender validation added; sandbox/isolation/CSP/permissions unchanged |
| Dependency security review performed | ✅ PASS (audit complete; residual risk documented) | `DEPENDENCY_SECURITY_REVIEW.md`: `npm audit` critical 1→0 via lockfile-only fix (cross-spawn 7.1.2, tar 7.5.24); 3 high remain — Electron 34.1.1 (EOL 2025-06-23), install-time extract-zip, dev-only tar. Controlled Electron upgrade recommended; not forced |
| Privacy documentation content synchronized on the branch | ✅ PASS (branch only) | `PRIVACY.md`, `SUPPORT.md`, `SECURITY.md`, `docs/UPDATE_SYSTEM.md`, `README.md`, `INSTALLATION.md` updated to v1.0.2 behavior (default-on check, six-hour interval, disable option, GitHub API/logging, notify-then-download, no auto-install) |
| Privacy policy **publication** on `main` | ❌ **NOT COMPLETE — owner action** | Public `main` still serves the v1.0.1 policy text saying the update channel is not configured. The v1.0.2 policy is published only on the release branch URL. Owner must merge/approve publication and verify the canonical `main` privacy URL before entering it in Partner Center. Do not mark this complete earlier. |
| Windows compatibility documented | ✅ PASS (Windows 11 x64 only) | `STORE_COMPATIBILITY.md`; Windows 10 not verified, not claimed |
| SHA-256 checksums generated | ✅ PASS | `dist/microsoft-store/v1.0.2/SHA256SUMS.txt` from real files |
| Build manifest generated | ✅ PASS | `dist/microsoft-store/v1.0.2/BUILD-MANIFEST.json` |
| Release notes completed | ✅ PASS (marked UNPUBLISHED/blocked) | `docs/RELEASE_NOTES_v1.0.2.md`; copied as `RELEASE-NOTES.md` |
| Signing status verified | ❌ **FAILED / BLOCKED** | SignTool + `Get-AuthenticodeSignature`: 1 valid timestamped (Microsoft `d3dcompiler_47.dll`), **9 NotSigned**, 0 invalid, allTimestamped=false; no trusted certificate in stores or CI secrets. Verify/stage `-RequireSigned` gates exit 1 |
| GitHub Actions Store release workflow prepared | ✅ PASS (not executed) | `.github/workflows/microsoft-store-release.yml`: manual, signing secrets required, signature gate, checksums, manifest, refusal to overwrite releases, tag check |
| Partner Center handoff completed | ✅ PASS (marked blocked/pending URL) | `PARTNER_CENTER_HANDOFF.md` |
| All test results recorded | ✅ PASS | `QA_REPORT.md`, `TESTING_REPORT.md`; 75 automated + 72 installer checks |
| No unresolved critical application-code security defect | ✅ PASS (reviewed scope) | `SECURITY_AUDIT.md`; residual: older Electron 34.1.1 advisories and dev-tooling audit findings tracked |
| No false claims of Microsoft approval | ✅ PASS | No Store account/action; no certification claim |
| v1.0.1 and v1.0.0 immutable | ✅ PASS | existing tags/releases untouched; no v1.0.2 tag/release published |
| No secrets committed | ✅ PASS | `npm run check:secrets`; no certificate/key/password files; workflow uses GitHub secrets only |

## Blockers / owner actions

1. **Trusted code-signing certificate is required.** Obtain a CA-issued certificate
   chaining to the Microsoft Trusted Root Program (or Azure Trusted Signing if
   eligible). Configure `WINDOWS_CSC_LINK` and `WINDOWS_CSC_KEY_PASSWORD` as GitHub
   Actions secrets; do not commit them. Run the manual Store workflow; verify all
   package/PE signatures are `Valid` and timestamped; update `SIGNATURE-REPORT.md`.
2. **Do not submit/publish v1.0.2 until signed.** No v1.0.2 tag exists; the package
   URL is pending until a signed GitHub Release is published by the owner.
3. Owner must provide verified privacy/support/security contact details and
   complete Partner Center listing fields (age rating, markets, pricing, support
   contact, box art/screenshots/license terms). No contacts or legal values were
   invented here.
4. Optional follow-up: upgrade Electron 34.1.1 to a supported release and re-test;
   Windows 10 and standard-user account installer QA; accessibility audit; live
   update flow end-to-end test once v1.0.2 is published.
