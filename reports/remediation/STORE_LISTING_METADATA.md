# Microsoft Store Listing Metadata (Draft for Owner Review) — GYTech PatientSim Pro v1.0.2

**Date:** 2026-12-20 (Asia/Singapore)
**Status: PARTIALLY COMPLETE — OWNER ACTION REQUIRED.** This is a reviewed draft based only on actual project features/assets. The owner must approve and enter it in Partner Center; no email, phone, postal address, business registration, clinical validation, medical-device claim or official age rating was invented. No Store field was submitted.

---

## 1. App identity and store listing text

| Field | Proposed value | Status |
|---|---|---|
| App name / reserved name | **GYTech PatientSim Pro** | PASS — matches official reserved Application Display Name |
| Product ID | **`9NQHGDWGPKBX`** — official Partner Center Product ID supplied | PASS |
| Package Identity Name / Publisher | **`GYTechDigitalServicesSolu.GYTechPatientSimPro`** / **`CN=D2C9AE3F-0891-4B86-8DAB-2B57B876A9A9`** | PASS — supplied and mapped to repository variables |
| Publisher Display Name | **`GYTech | Digital Services Solutions`** | PASS (owner-provided value enforced by pipeline) |
| Version | **1.0.2**; MSIX manifest **1.0.2.0** | PASS |
| Architecture | **x64** | PASS |
| Category recommendation | **Education** | Owner final decision; not Medical/Health & Fitness — this is not a medical device |
| Pricing recommendation | Do not decide in this draft; owner must set actual Store pricing/free paid choice | OWNER ACTION REQUIRED |

### Short description (draft, ~196 characters)

> Educational patient-monitor and defibrillator simulator for training. Not a medical device; simulation only.

### Full description (draft)

> GYTech PatientSim Pro is an educational bedside-monitor and defibrillator simulator for learning and demonstration. It presents simulated vital signs, ECG/SpO₂/capnography and other waveforms, alarms, scenarios, CPR, pacing, synchronized cardioversion, AED/manual defibrillation, patient management and event history in a desktop application.
>
> Practice recognising rhythms, reviewing alarm conditions and working through simulated emergency scenarios. The application is an educational simulator only: it is not a medical device, is not clinically validated, delivers no electrical output and must not be used for real patient monitoring, diagnosis, treatment, emergency response or clinical decision-making. Never enter real patient data. Simulation results are teaching approximations, not clinical measurements.
>
> The desktop app works locally and stores data on your computer. It checks the official GitHub Releases API for stable updates after a short delay, every six hours while enabled, and on manual Check Now; update checks can be disabled in Settings. Update delivery is notify-then-download only: no update is downloaded, executed or installed automatically.

### Features (draft)

- Educational patient vital-signs monitor simulation with configurable scenarios.
- ECG monitoring, 12-lead review, SpO₂, capnography, NIBP and related simulated parameters.
- Manual defibrillator, AED workflow, synchronized cardioversion, pacing and CPR simulation.
- Alarm conditions, instructor controls, scenario progression, event history and reports.
- Local patient/settings data, import/export and offline-capable desktop shell.
- Notify-then-download stable-release checks; no automatic installation or telemetry.

### Search keywords (draft)

`patient simulator`, `medical education`, `ECG training`, `defibrillator simulator`, `vital signs`, `CPR training`, `AED training`, `nursing education`, `clinical simulation`, `educational software`.

## 2. URLs and support

| Field | Value | Status / caution |
|---|---|---|
| Privacy policy URL | Interim published v1.0.2 policy on this branch after push: `https://github.com/gytech2026/GYTech-PatientSim-Pro/blob/release/microsoft-store-msix-v1.0.2/PRIVACY.md`. Canonical post-merge: `https://github.com/gytech2026/GYTech-PatientSim-Pro/blob/main/PRIVACY.md`. | **OWNER ACTION REQUIRED** — merge/publish and verify canonical `main` URL before entering it. Public `main` previously served older v1.0.1 text. Do not enter main URL until verified. |
| Support URL | `https://github.com/gytech2026/GYTech-PatientSim-Pro/issues` (public issue templates) | PASS verified public project support channel |
| Project/homepage URL | `https://github.com/gytech2026/GYTech-PatientSim-Pro` | PASS |
| Security contact | `[GYTECH_SECURITY_CONTACT]` placeholder remains in `SECURITY.md`; private reporting details not supplied | OWNER ACTION REQUIRED — do not invent; do not publish placeholder in Store listing |
| Privacy contact | `[GYTECH_PRIVACY_CONTACT]` placeholder remains in `PRIVACY.md`; no verified email/phone/postal address supplied | OWNER ACTION REQUIRED — do not invent |
| Support contact details | Public GitHub Issues is the verified channel; no email/phone/postal address supplied | OWNER ACTION REQUIRED if Partner Center requires private contact fields |

## 3. Screenshots available (project assets — owner must select/upload/approve)

All 16 are real application screenshots at **1600×926** under `assets/screenshots/`. They are not fabricated and contain only simulated data. Owner must review for Store image-size requirements and confirm they match the shipped UI.

| File | Suggested caption |
|---|---|
| `assets/screenshots/main-dashboard.png` | Main simulation dashboard |
| `assets/screenshots/vital-signs.png` | Simulated vital signs |
| `assets/screenshots/manual-defibrillator.png` | Manual defibrillator controls |
| `assets/screenshots/aed-mode.png` | AED mode |
| `assets/screenshots/synchronized-cardioversion.png` | Synchronized cardioversion |
| `assets/screenshots/pacing-mode.png` | Pacing mode |
| `assets/screenshots/cpr-simulation.png` | CPR simulation |
| `assets/screenshots/ecg-monitoring.png` | ECG monitoring |
| `assets/screenshots/ecg-12-lead.png` | 12-lead ECG review |
| `assets/screenshots/spo2-monitoring.png` | SpO₂ monitoring |
| `assets/screenshots/capnography.png` | Capnography waveform |
| `assets/screenshots/alarm-management.png` | Alarm management |
| `assets/screenshots/scenario-selection.png` | Scenario selection |
| `assets/screenshots/patient-management.png` | Patient management |
| `assets/screenshots/event-history.png` | Event history |
| `assets/screenshots/system-settings.png` | System settings |

**Status: OWNER ACTION REQUIRED** to choose final order/hero image, confirm content and upload to Partner Center. WACK/Store listing may require specific image formats; not validated against Partner Center image requirements in this remediation.

## 4. Logo / icon assets available

| Asset | Dimensions / notes | Status |
|---|---|---|
| `build/icon.png` | 1024×1024 PNG project icon | Available for owner review |
| `build/icons/1024x1024.png`, `512x512.png`, `256x256.png`, `128x128.png`, `64x64.png`, `48x48.png`, `32x32.png`, `24x24.png`, `16x16.png` | Existing project icon sizes | Available |
| `build/icon.ico`, `build/icon.icns` | Windows/macOS installer icons | Packaging assets |
| AppX package assets | electron-builder fixture generated `assets/StoreLogo.png`, `Square150x150Logo.png`, `Square44x44Logo.png`, `Wide310x150Logo.png` from its default AppX assets | **OWNER REVIEW REQUIRED**: current repo has no dedicated custom `build/appx` artwork; default generated Store logos should be replaced/reviewed with final branded assets before submission if required. Production package not built; no custom artwork invented. |

## 5. Age-rating questionnaire preparation (owner must complete in Partner Center)

This is **preparation guidance, not an assigned rating**. Final age rating must be obtained from Partner Center's questionnaire.

- Nature: educational simulation of patient monitors/defibrillators; users can simulate emergency scenarios and shock/pacing actions in a fictional software environment.
- No real medical device control, no physical output, no real patient data, no user-generated content sharing, no chat/social/UGC, no advertising, no purchases/in-app purchases in the app, no gambling, no alcohol/tobacco/drugs, no sexual content, no profanity, no violence directed at people.
- Potential reviewer attention: clinical/emergency imagery (ECG/asystole/VF waveforms, simulated shock controls), medical learning content. Emphasise simulation-only educational nature and no clinical claims.
- No official ESRB/PEGI/IAL rating was assigned or verified here. **OWNER ACTION REQUIRED.**

## 6. Certification / reviewer notes (draft)

- **Educational simulation only; not a medical device.** Not clinically validated; provides no physical/electrical output, does not connect to real medical equipment and must not be used for clinical care or emergency response. No real patient data is required or permitted in listing/support communications.
- **No sign-in/account or test credentials required.** The app works offline for core simulation. It has no GYTech backend, telemetry, ads, purchases or Store SDK components.
- **Network behaviour:** default-on update checker sends one HTTPS GET to the official public GitHub Releases API (`https://api.github.com/repos/gytech2026/GYTech-PatientSim-Pro/releases/latest`) after a short delay, every six hours while enabled and on manual Check Now; can be disabled in Settings. Headers/data are described in `PRIVACY.md`; no token/patient data. Opening update links uses the system browser to the official GitHub release page; no auto-download/execute/install. Public `main` privacy policy URL must be verified/merged before submission.
- **Permissions/capabilities:** package requires only `runFullTrust` for the packaged Electron desktop app; no camera/microphone/location/USB/network capability declarations; application permission requests are denied by Electron code.
- **Package:** x64, manifest version `1.0.2.0`, real Electron 45.8.2 app/asar, executable `app\GYTech PatientSim Pro.exe`, `Windows.FullTrustApplication`, bundled assets; unsigned Store-only artifact for Microsoft Store distribution signing. WACK must be run in an elevated Windows runner and results reviewed before submission.
- **Data:** local simulation data under `%APPDATA%\GYTech PatientSim Pro`; exported reports remain local. No real PHI; no clinical validation/medical-device claims.
- **Store MSIX identity:** production package cannot be built until owner supplies actual Package Identity Name/Publisher/display name/Product ID and Partner Center automation secrets. Do not substitute test fixture identity.
- **Known limitations to disclose if asked:** Windows 11 x64 only verified; Windows 10, separate standard-user account, accessibility audit, live published-release update flow, WACK on production package, actual signed MSIX and Partner Center certification are not completed.

## 7. Owner action checklist

1. Approve/copy actual Partner Center identity variables and automation secrets (see `MSIX_PACKAGE_IDENTITY_REPORT.md`).
2. Approve listing text/keywords/category, screenshots, logo/Store artwork, pricing/markets and age-rating answers in Partner Center.
3. Merge/publish v1.0.2 privacy policy to `main` and verify the canonical URL; provide verified privacy/security/support contacts if required; remove/avoid placeholder contact fields.
4. Run the manual MSIX workflow, review WACK/manifest/hash evidence and production package; only then consider owner-approved Store submission. **Do not submit automatically; no submission action exists in this pipeline.**
