# QA Report — GYTech PatientSim Pro v1.0.2 Windows x64

> **Historical pre-release QA snapshot — status superseded.** Current status:
> v1.0.2 is **published stable on GitHub Releases** and the Microsoft Store
> listing is **live and available now** at <https://apps.microsoft.com/detail/9NQHGDWGPKBX>. See
> [`POST_RELEASE_STATUS_UPDATE.md`](../remediation/POST_RELEASE_STATUS_UPDATE.md).

**Date:** 2026-12-20 (Asia/Singapore)  
**Result:** Automated suite **75/75 PASS**; Windows installer QA **72/72 PASS**; Authenticode signing **FAILED/BLOCKED** (9 unsigned files).  
**Overall release gate:** **BLOCKED — Microsoft Store submission requires trusted code signing.**

---

## 1. Environment

| Item | Value |
|---|---|
| OS | Microsoft Windows 11 Home Single Language, version 10.0.26300, build 26300, AMD64 |
| Node.js / npm | v24.22.1 / 11.12.1 |
| Electron (packaged) | 45.8.2 (Chromium 156; bundled Node 24.22.0) |
| electron-builder | 26.18.1 |
| Git | 2.56.0.windows.4 |
| PowerShell | Windows PowerShell 5.1 for verification/QA scripts |
| SignTool | Windows SDK 10.0.26100.0 x64 `signtool.exe` |
| Architecture tested | Windows x64 only |
| Baseline installed app | v1.0.1 NSIS per-user install was present before QA and was silently uninstalled first (`/S /currentuser`); user data untouched |

Commands were run from the repository root. No Microsoft Partner Center action was performed.

---

## 2. Automated test suite (`npm test`)

`npm ci` installed 319 packages from the lockfile. `npm run validate` reported
**19 checks passed, 0 failed, 0 warnings** (including JavaScript syntax for the
application/tests/scripts, HTML ID/DOM checks, desktop security invariants, local
Markdown links, CFF fields and screenshots). `npm run check:secrets` passed.

| Test group | Command | Result |
|---|---|---|
| Cold load / renderer loading | `npm run test:load` | PASS — 8 canvases rendered, no page errors, no failed requests |
| Interactive/functional | `npm run test:interactive` | **21 / 21** |
| Scenario & device invariants | `npm run test:deep` | **12 / 12** |
| UI / responsive / modals | `npm run test:ui` | **18 / 18** |
| Desktop integration | `npm run test:desktop` | **24 / 24** |
| **Total** | `npm test` | **75 checks, exit 0** |

Desktop coverage used the synthetic update bridge: About/version/license,
update-available notification and repeated-notification visibility, download URL
open, remind/dismiss, deduplication, network error, up-to-date, no-release, local
data export/import validation, resize, fullscreen, reload persistence, corrupted
settings, and version/URL validation. The desktop fixture version was bumped to
1.0.2; historical version-comparison assertions (`1.0.0` → `1.0.1`) remain as unit
test data.

Outputs: `tests/load-report.json` (clean), `tests/interactive-report.json`,
`tests/deep-report.json`, `tests/ui-report.json`, `tests/desktop-report.json`.

---

## 3. Windows installer QA (actual machine, real msiexec/NSIS)

Script: `scripts/windows-store-qa.ps1` (run with Windows PowerShell; executed again
after the remediated-lockfile rebuild — 72/72 PASS on the final artifacts). Raw results:
`reports/microsoft-store/QA_INSTALLER_RESULTS.json`; install logs are under
`reports/microsoft-store/installer-logs/`. Summary: **passed=72, failed=0,
total=72, exit 0**.

| Scenario | Result |
|---|---|
| Fresh silent MSI v1.0.2 install (`msiexec /i "<msi>" /qn /norestart`) | PASS, exit 0 |
| Add/Remove Programs entry count / name / publisher / version | PASS — 1 entry, `GYTech PatientSim Pro`, publisher `GYTech`, `DisplayVersion=1.0.2.0` |
| Installed executable and FileVersion | PASS — `%LOCALAPPDATA%\Programs\GYTech PatientSim Pro\GYTech PatientSim Pro.exe`, FileVersion `1.0.2`, ProductVersion `1.0.2.0` |
| Start Menu + Desktop shortcut targets | PASS — both point to installed EXE; one each (no duplicates) |
| Installed app smoke launch (MSI) | PASS — `pass: true`, `bootError: null`, update checking enabled with no automatic installation |
| Windows service / startup registration | PASS — 0 GYTech services, 0 Run-key entries |
| User-data marker after install | PASS |
| Silent MSI uninstall (`msiexec /x "<msi>" /qn /norestart`) | PASS, exit 0; ARP entry removed; executable and shortcuts removed |
| User data after uninstall | PASS — `%APPDATA%\GYTech PatientSim Pro` marker preserved |
| Silent MSI reinstall after uninstall | PASS; installed state re-verified; then uninstalled again |
| Baseline v1.0.1 MSI silent install | PASS — `DisplayVersion=1.0.1.0`, FileVersion 1.0.1 |
| MSI upgrade v1.0.1 → v1.0.2 | PASS — exit 0; a single ARP entry remains at `1.0.2.0`; installed EXE FileVersion 1.0.2; shortcuts/smoke pass; user-data marker preserved |
| Uninstall after upgrade | PASS; marker preserved |
| NSIS Setup EXE silent install (`Setup-v1.0.2.exe /S`) | PASS — exit 0; ARP `1.0.2`; EXE 1.0.2; shortcuts and smoke pass; marker preserved |
| NSIS silent uninstall (`Uninstall GYTech PatientSim Pro.exe /S /currentuser`) | PASS — registration, executable and shortcuts removed; user-data marker preserved |
| Final clean state | PASS — no GYTech install left; QA marker file removed; user-data directory left intact |

**Silent parameters verified for Partner Center handoff:**

- MSI install: `msiexec /i "GYTech-PatientSim-Pro-x64-v1.0.2.msi" /qn /norestart`
  (standard Windows Installer silent switches; exit `0` on success)
- MSI uninstall: `msiexec /x "GYTech-PatientSim-Pro-x64-v1.0.2.msi" /qn /norestart`
- NSIS Setup EXE install: `"GYTech-PatientSim-Pro-Setup-v1.0.2.exe" /S`
- NSIS uninstall: `"Uninstall GYTech PatientSim Pro.exe" /S` (uninstaller records `/currentuser`)

### Offline installation verification

- The MSI is **standalone**: all payload is embedded in the package (127,676,416
  bytes; File table lists the full Electron/app payload). Installation completed
  with no package-manager dependency and no downloaded bits.
- Windows Installer `CustomAction` table for the v1.0.2 MSI contains only
  `runAfterFinish` (type 210 launch after finish), `WixUIValidatePath` and
  `WixUIPrintEula` (WiX UI DLL calls). There is **no URL/download/script custom
  action** and no PowerShell/CMD action.
- The app's optional GitHub update checker runs after launch only in the normal
  app lifecycle; smoke launch succeeded and no update installation is performed.
- **Limitation:** a physical network-adapter disconnection was not performed in
  this run; offline capability is verified structurally from the MSI payload and
  custom-action table and from the absence of any installer network action.

---

## 4. Authenticode / signature verification

`powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify-signatures.ps1`
(SignTool `/pa /all /v` + `Get-AuthenticodeSignature`) checked 10 files:
2 installer packages and 8 packaged PE files. **1 valid** (`d3dcompiler_47.dll`,
Microsoft-signed), **9 NotSigned**, 0 invalid, 0 missing. `msi` and Setup EXE are
`NotSigned`; app EXE and bundled Electron DLLs are `NotSigned`. Details:
[`SIGNATURE-REPORT.md`](SIGNATURE-REPORT.md) and
[`SIGNATURE-REPORT.json`](SIGNATURE-REPORT.json).

A trusted code-signing certificate was not available in CurrentUser/LocalMachine
certificate stores or environment secrets. **Signature verification is a FAILED
release gate; Store submission is blocked.** `scripts/verify-signatures.ps1
-RequireSigned` and `scripts/stage-microsoft-store.mjs --require-signed` exit
non-zero for this unsigned build; the manual GitHub workflow uses those gates.

---

## 5. Package format and architecture findings

- MSI Summary Information Template = `x64;1033`; MSI File table contains x64 PE
  files only. `GYTech PatientSim Pro.exe` FileVersion = 1.0.2.0; `d3dcompiler_47.dll`,
  `dxcompiler.dll`, `ffmpeg.dll`, `GYTech PatientSim Pro_wer.dll`,
  `vk_swiftshader.dll`, `vulkan-1.dll` are x64 (PE machine `0x8664`). `elevate.exe`
  is **not** in the MSI. (Electron 45's runtime payload no longer contains
  `libEGL.dll` / `libGLESv2.dll`; it adds `dxcompiler.dll` and the app WER DLL.)
- `win-unpacked/resources/elevate.exe` is an x86 NSIS elevation helper used by the
  NSIS Setup EXE (an x86 bootstrapper that installs the x64 app); it is not in the
  preferred MSI package. The NSIS Setup EXE is a secondary installer, not the
  Store primary package.
- MSI properties inspected: ProductName `GYTech PatientSim Pro`, Manufacturer
  `GYTech`, ProductVersion `1.0.2.0`, ProductLanguage `1033`, UpgradeCode
  `{04227E65-D441-46F3-98D8-6F48B3E94590}`, ProductCode
  `{3FF4BD56-E425-4EC4-B045-21E26B3C43E9}`, ALLUSERS=2, MSIINSTALLPERUSER=1,
  WixPerUserFolder; Start Menu + Desktop shortcuts; ARPNOMODIFY=1; ARPPRODUCTICON
  present.
- Installed size and file counts are recorded in the installer logs and build
  manifest; installer sizes: MSI 127,676,416 bytes; Setup EXE 121,755,035 bytes;
  Portable ZIP 153,687,719 bytes.

---

## 6. Test limitations

- Windows 11 x64 only. Windows 10 was **not** tested; no Linux/macOS v1.0.2 build
  was made or tested.
- The QA user is the current local account; a separate standard-user account test
  was not possible/executed. MSI is configured per-user (`ALLINSTALLPERUSER=1`);
  silent install ran as the current user without elevation prompts.
- No physical network disconnect / airplane-mode test; offline conclusion is based
  on MSI payload/custom-action analysis and successful unattended install.
- No live GitHub update channel end-to-end test against a published v1.0.2 release
  (none exists; v1.0.2 is unpublished). The desktop harness uses synthetic data.
- No live MSI uninstall from Windows Settings UI was exercised; msiexec /qn was
  used.
- No accessibility audit, performance/soak test, malware scan, or formal security
  penetration test was run. No accessibility compliance is claimed.
- Code-signing and timestamp verification could not be demonstrated on v1.0.2
  because no certificate exists; the pipeline is prepared and signature gate fails
  truthfully.
- A physical reboot/restart was not part of installer QA.
