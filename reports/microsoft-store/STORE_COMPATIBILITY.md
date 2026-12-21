# Microsoft Store Compatibility Review — GYTech PatientSim Pro v1.0.2

> **Historical pre-release review — status superseded.** Current status:
> v1.0.2 is **published stable on GitHub Releases** and the Microsoft Store
> listing is **live and available now** at <https://apps.microsoft.com/detail/9NQHGDWGPKBX>. See
> [`POST_RELEASE_STATUS_UPDATE.md`](../remediation/POST_RELEASE_STATUS_UPDATE.md).

**Review date:** 2026-12-20 (Asia/Singapore)  
**Target:** Microsoft Store MSI/EXE submission, Windows x64, English (United States)  
**Overall:** **BLOCKED — code signing is a mandatory Store requirement and the
v1.0.2 artifacts are unsigned. No Microsoft certification or approval is claimed.**

References used (fetched 2026-12-20; active official Learn pages):
- <https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/publish-first-app>
- <https://learn.microsoft.com/en-us/windows/apps/publish/publish-your-app/msi/app-package-requirements>
- <https://learn.microsoft.com/en-us/windows/apps/publish/publish-your-app/msi/app-certification-process>
- <https://learn.microsoft.com/en-us/windows/apps/publish/publish-your-app/msi/create-app-submission>

Note: the three URLs supplied in the task brief (`.../msi-or-exe/app-submissions`,
`.../create-app-submission`, `.../installer-requirements`) currently return HTTP
404 on Microsoft Learn. The active canonical pages above were used instead; the
MSI/EXE requirements are consistent (signed installer + all PE files, versioned
immutable HTTPS URL, silent install, standalone offline installer, clean
uninstall, metadata).

---

## 1. Required matrix

| Requirement | Status | Evidence | Action |
|---|---|---|---|
| x64 package | **PASS** | MSI Summary Template `x64;1033`; File table x64 PE only; app EXE FileVersion `1.0.2.0`, machine `0x8664`; Electron 45.8.2 x64. NSIS is x86 bootstrapper installing x64 app (secondary). | Keep MSI as preferred Store package; no x86/ARM64 in MSI. |
| MSI installer | **PASS** | Real WiX v1.0.2 MSI built (127,676,416 bytes); ProductName `GYTech PatientSim Pro`, Manufacturer `GYTech`, ProductVersion `1.0.2.0`, Language 1033, per-user, shortcuts; installs silently and smoke-launches. | Submit signed MSI once signing is available. |
| Silent installation | **PASS** | `msiexec /i "<msi>" /qn /norestart` exit 0 fresh, reinstall and upgrade; NSIS `/S` exit 0. 72/72 QA checks. | Enter verified silent parameters in Partner Center Packages page. |
| Offline installation | **PASS (structural) + limitation** | MSI 93 MB embeds full payload; CustomAction table only `runAfterFinish`, `WixUIValidatePath`, `WixUIPrintEula` — no download/script action; install succeeded without package managers. Physical adapter disconnect not performed. | Accept as standalone/offline; optionally repeat with network disabled in certification environment. |
| Code signing | **BLOCKED** | SignTool `/pa /all /v`: 9 of 10 files `NotSigned` (MSI, Setup EXE, app EXE, Electron DLLs, elevate.exe); only `d3dcompiler_47.dll` valid (Microsoft). No code-signing cert in stores; no CSC secrets. | Owner must obtain CA-trusted code-signing certificate; run signing-gated manual workflow; verify signatures and timestamp before submission. Do not self-sign or bypass. |
| Uninstallation | **PASS** | msiexec `/x` and NSIS `/S` uninstall exit 0; ARP entry, EXE and shortcuts removed; user data `%APPDATA%\GYTech PatientSim Pro` preserved (marker verified). | No action; note user data retention in privacy/handoff. |
| Upgrade | **PASS** | MSI v1.0.1 silently installed → v1.0.2 MSI upgrade exit 0; one ARP entry at 1.0.2.0; shortcuts/EXE version/smoke pass; user data preserved. | Versioned URL must be immutable; future releases use new URL and version. |
| Privacy documentation | **PASS on branch content; publication NOT COMPLETE** | `PRIVACY.md` updated for actual GitHub update check (enabled by default, six-hour interval, manual Check Now, disable option, exact endpoint and transmitted/non-transmitted data, GitHub independent logging, notify-then-download, no auto-install), local storage/log paths, uninstall retention, export/import, no real patient data; `SUPPORT.md`/`SECURITY.md` updated. The v1.0.2 policy is publicly viewable on the release branch, but public `main` still serves the older v1.0.1 text. | Owner merges/releases the branch to `main` and verifies the canonical main privacy URL serves the v1.0.2 policy before Partner Center submission; also supplies verified privacy/support contact if required. Do not invent. |
| Application identity | **PASS** | `appId: com.gytech.patientsimpro` unchanged; productName `GYTech PatientSim Pro`; publisher metadata `GYTech`; MSI Manufacturer `GYTech`; version 1.0.2; copyright preserved. | Keep identity stable; Partner Center publisher identity must match certificate/account. |
| Security | **PASS (reviewed controls)** | `contextIsolation: true`, `nodeIntegration: false`, `sandbox: true`, restrictive CSP, permission denial, navigation/window restrictions, GitHub-only external allowlist, validated update metadata, no auto-install; IPC sender validation added. Electron upgraded to supported stable 45.8.2 with no audit Electron advisories; remaining 12 moderate findings are electron-builder dev tooling only. See `SECURITY_AUDIT.md` and `reports/remediation/DEPENDENCY_SECURITY_AUDIT.md`. | Independent security review may be requested; no certification claimed. |
| Windows compatibility | **PASS (Windows 11 x64 only) / NOT VERIFIED for Windows 10** | Actual Windows 11 Home 10.0.26300 x64 environment; 75 automated checks + 72 installer checks passed; installed app smoke launches. Windows 10 not tested. | Store listing must not claim Windows 10; list tested architecture Windows x64 / Windows 11. |

## 2. Additional Store review items

| Item | Status | Evidence / note |
|---|---|---|
| Versioned HTTPS download URL | **BLOCKED — pending publication** | No v1.0.2 GitHub Release/tag exists and v1.0.2 is unsigned. Do not use an invented URL. After signed release publication use the actual release asset URL (expected pattern `https://github.com/gytech2026/GYTech-PatientSim-Pro/releases/download/v1.0.2/GYTech-PatientSim-Pro-x64-v1.0.2.msi`, marked **PENDING** until published). |
| Immutable package after submission | **PASS (process)** | v1.0.1 assets untouched; v1.0.2 artifacts versioned; workflow refuses to overwrite an existing release and verifies tag/manifest checksums. |
| Package type .msi/.exe | **PASS** | `.msi` primary, `.exe` NSIS secondary; no MSIX claimed. |
| Publisher / Add-Remove Programs metadata | **PASS** | ARP DisplayName `GYTech PatientSim Pro`, Publisher `GYTech`, DisplayVersion `1.0.2.0` (MSI) / `1.0.2` (NSIS); MSI Manufacturer `GYTech`; ProductName, Default Language 1033, Version properties present. |
| Start Menu / Programs list | **PASS** | One Start Menu shortcut and one Desktop shortcut, both target installed EXE; observed through QA. |
| No duplicate shortcuts | **PASS** | Checks confirmed one each after install and removal after uninstall. |
| No unexpected background services | **PASS** | 0 GYTech services; no startup Run entries; no NT service/driver dependency. |
| No privileged behavior | **PASS** | MSI per-user (`ALLUSERS=2`, `MSIINSTALLPERUSER=1`, `WixPerUserFolder`); `requestedExecutionLevel: asInvoker`; elevation allowed only per NSIS config; no drivers/services added. Standard-user separate-account test not run. |
| Update behavior | **PASS (manual policy)** | Notify-Then-Download only; opens official GitHub release page; no auto-download/execute/install; Store MSI/EXE updates are manual. Latest published stable v1.0.1; v1.0.2 unpublished. |
| External links | **PASS** | Only HTTPS github.com/www.github.com opened via main-process allowlist; renderer cannot open arbitrary links. |
| Network behavior / privacy | **PASS (documented)** | Simulation offline; only optional GitHub Releases API metadata check; no telemetry/accounts/backend; update check disableable. No real patient data should be entered. |
| Application stability | **PASS (tested scope)** | 75 automated checks; packaged smoke from unpacked, MSI and NSIS installs; repeated installer cycles pass. Not a soak/performance certification. |
| Accessibility | **NOT TESTED / NOT CLAIMED** | No formal accessibility audit or screen-reader testing performed; do not answer "tested to meet accessibility guidelines" in Partner Center. |
| Store listing assets/content | **NOT PREPARED HERE (owner/Partner Center action)** | Repository has 16 screenshots and branding; Partner Center requires at least 1 screenshot, 1:1 box art, description, license terms, ratings questionnaire — owner must enter/verify; outside automated scope and no Partner Center access was used. |
| Age rating / markets / pricing / legal terms | **OWNER ACTION** | Not determined by this engineering task; do not invent legal terms or age ratings. Apache-2.0 license text is in `LICENSE` (owner may reference it). |
| Notes for certification / test account | **NOT APPLICABLE / OWNER** | No login or hidden test account; app is educational offline-capable. Partner Center notes can state Windows 11 x64 tested, MSI silent parameters, no sign-in required. |
| Support / privacy contact | **OWNER ACTION — placeholder** | `SECURITY.md` security contact `[GYTECH_SECURITY_CONTACT]` is a placeholder; `PRIVACY.md` privacy contact `[GYTECH_PRIVACY_CONTACT]`; no email/phone/address invented. GitHub Issues is the actual public support channel. |

## 3. Conclusion

**Final status: BLOCKED.** The engineering deliverables, installers, automated
tests, installer QA, security controls, documentation, and manual Store handoff
are prepared and verified. The mandatory trusted code-signing requirement is not
satisfied; therefore the release is **not** submitted, not published, and not
claimed to be Microsoft Store ready.
