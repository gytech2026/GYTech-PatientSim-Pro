# Support — GYTech PatientSim Pro

**Copyright © 2026 GYTech. All Rights Reserved.**

GYTech PatientSim Pro is an educational browser and desktop simulation. It is not
a medical device and does not provide clinical or emergency support.

## Where to get help

| Need | Channel |
|---|---|
| Bug report | GitHub issue tracker — use the bug report template |
| Feature request | GitHub issue tracker — use the feature request template |
| Documentation correction | GitHub issue template for documentation |
| Security vulnerability | Private reporting per [SECURITY.md](SECURITY.md); do not open a public issue |
| General usage | [docs/USER_GUIDE.md](docs/USER_GUIDE.md) |
| Installation problem | [INSTALLATION.md](INSTALLATION.md) and [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) |
| Desktop packaging/build | [docs/DESKTOP_APPLICATION.md](docs/DESKTOP_APPLICATION.md) and [docs/CROSS_PLATFORM_BUILD.md](docs/CROSS_PLATFORM_BUILD.md) |
| Update behavior | [docs/UPDATE_SYSTEM.md](docs/UPDATE_SYSTEM.md) |
| Scenario / physiology questions | [docs/SIMULATION_GUIDE.md](docs/SIMULATION_GUIDE.md) and [docs/ECG_GUIDE.md](docs/ECG_GUIDE.md) |

The official repository is
<https://github.com/gytech2026/GYTech-PatientSim-Pro>. Public issues are handled
through <https://github.com/gytech2026/GYTech-PatientSim-Pro/issues> using the
repository templates. No verified support email, telephone number, or postal
address has been supplied; none is invented here. A private security contact is
still a publication placeholder (see [SECURITY.md](SECURITY.md)).

## Before opening an issue

1. Confirm you are running the latest reviewed version.
2. Check [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).
3. Capture the browser console output and, for desktop issues, the application
   log from **Help → Open Application Logs**.
4. State the browser or desktop package, operating system, viewport, and app
   version.
5. Describe whether the issue is clinical-simulation behavior, UI, installation,
   update notification, or platform compatibility.
6. Remove any real patient data from screenshots or logs.

## Known limitations

- Educational simulation only; no clinical validation.
- Chromium/Electron test coverage only.
- No physical device communication or electrical output.
- Native print dialogs, speech synthesis, and acoustic alarm output are not
  fully automated.
- Synchronized cardioversion uses validated simulated sync eligibility and
  markers; it does not claim real-world R-wave timing accuracy.
- CPR quality is a calculated teaching value, not a physical measurement.
- Browser/desktop localStorage is not a secure clinical record store.
- Published v1.0.1 Windows packages are unsigned. v1.0.2 Microsoft Store target is
  an MSIX/AppX built through the official Microsoft Store Developer CLI
  Electron integration; official Partner Center identity values are supplied and
  mapped to repository variables, but the production package is **blocked
  pending the four Partner Center automation encrypted secrets** and has not
  been built, certified, submitted or published. Microsoft Store handles Store distribution
  signing. Separately, GitHub-distributed v1.0.2 MSI/EXE/ZIP remain unsigned
  and blocked until trusted Authenticode signing is completed; Store signing is
  never accepted as proof that MSI/EXE is signed. macOS packages are unsigned
  and not notarised; Linux/macOS packages were not built on the Windows host.
- The update channel targets the official `gytech2026/GYTech-PatientSim-Pro`
  repository; v1.0.1 is the latest published stable release and no format
  auto-installs updates. v1.0.2 is prepared and unpublished.
- No response-time guarantee has been approved.

## No emergency use

If this is a real clinical emergency, use appropriate emergency services,
trained personnel, and validated medical equipment. Do not use this project.
