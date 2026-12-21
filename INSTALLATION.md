# Installation and Execution — GYTech PatientSim Pro

**Version:** 1.0.2 — published stable GitHub Release and **available now on Microsoft Store**
**Copyright © 2026 GYTech. All Rights Reserved.**

> Educational simulation only. Not a medical device. See
> [DISCLAIMER.md](DISCLAIMER.md).

---

## 1. Choose an edition

| Edition | Best for | Install required | Verified here |
|---|---|---|---|
| **Microsoft Store MSIX** | **Recommended standard Windows install** — [GYTech PatientSim Pro on Microsoft Store](https://apps.microsoft.com/detail/9NQHGDWGPKBX) | Store-managed | **Yes** — published live listing |
| Windows EXE installer | Standard Windows desktop installation | Yes | **Yes** — Windows 11 x64 |
| Windows MSI | Managed / Windows Installer deployment | Yes | **Yes** — Windows 11 x64 |
| Windows Portable ZIP | No-install use from an extracted folder | No | **Yes** — Windows 11 x64 |
| Linux AppImage/DEB/RPM | Linux desktop | Depends on format | **No** — configured for native CI |
| macOS DMG | macOS desktop | DMG mount/copy | **No** — configured for native CI |
| Browser development | Development, review, GitHub Pages | Local server | Chromium tested |

Public Windows downloads are published on GitHub Releases:
<https://github.com/gytech2026/GYTech-PatientSim-Pro/releases/tag/v1.0.2>. Verify
downloaded files against the SHA-256 digests shown on that release page.
The Microsoft Store listing is available now at
<https://apps.microsoft.com/detail/9NQHGDWGPKBX>.

**v1.0.2 status:** **published stable on GitHub Releases** (2026-12-20, tag
`v1.0.2`). The published GitHub assets are the Windows x64 MSI, Setup EXE and
Portable ZIP; they remain unsigned. The **Microsoft Store** package is a separate
MSIX/AppX built with the official Microsoft Store Developer CLI Electron
integration from protected `main`, with the official Partner Center identity.
The production package was built, passed 39/39 package validation and WACK
overall PASS. The listing is **live and available now** on Microsoft Store at
<https://apps.microsoft.com/detail/9NQHGDWGPKBX>. The repository workflows never
submit or publish to Microsoft Store; Microsoft Store handles distribution
signing.

---

## 2. Desktop requirements

- **Windows 11 x64** — the tested platform. Windows 10 x64 is **not verified**.
- The package bundles Electron 45.8.2; end users do **not** need Node.js.
- No separate WebView2 runtime is required for this Electron build.
- The builds are unsigned. Windows SmartScreen may warn. No code signing or
  macOS notarisation is configured or claimed.
- Linux/macOS packages must be built on their native platform or CI runner.

---

## 3. Windows desktop installation

### Microsoft Store package (MSIX path — available now)

The Store edition is an x64 MSIX/AppX built with `msstore package` from protected
`main`, manifest version `1.0.2.0`, the real Electron application and
`runFullTrust`, using the official Partner Center Package Identity Name,
Publisher, reserved display name and Product ID. The listing is **live and
available now** at <https://apps.microsoft.com/detail/9NQHGDWGPKBX>. Microsoft
Store handles distribution signing. See
[reports/remediation/MSIX_MIGRATION_REPORT.md](reports/remediation/MSIX_MIGRATION_REPORT.md)
and [reports/remediation/POST_RELEASE_STATUS_UPDATE.md](reports/remediation/POST_RELEASE_STATUS_UPDATE.md).

### GitHub Release v1.0.2 Windows packages (published stable; separate from Store; unsigned)

Primary GitHub/direct-distribution package: `GYTech-PatientSim-Pro-x64-v1.0.2.msi`
(per-user MSI, x64; ProductVersion `1.0.2.0`, en-US, Manufacturer `GYTech`). The
assisted installer is `GYTech-PatientSim-Pro-Setup-v1.0.2.exe`; the portable
package is `GYTech-PatientSim-Pro-Portable-v1.0.2.zip`. These are the **published
stable GitHub Release assets**, are unsigned, and are **not** the Microsoft Store
submission package. Windows SmartScreen may warn.

Silent MSI install (standard Windows Installer parameters):

```powershell
msiexec /i "GYTech-PatientSim-Pro-x64-v1.0.2.msi" /qn /norestart
msiexec /x "GYTech-PatientSim-Pro-x64-v1.0.2.msi" /qn /norestart
```

Silent NSIS Setup EXE install/uninstall: `/S` (uninstall via the generated
`Uninstall GYTech PatientSim Pro.exe` with `/S`, with `/currentuser` as recorded in
Add/Remove Programs). `msiexec` exit code `0` means success. Installation is
offline: the MSI embeds all payload; there are no download or arbitrary script
custom actions. It installs per-user to `%LOCALAPPDATA%\Programs\GYTech PatientSim Pro`
and creates one Start Menu shortcut and one Desktop shortcut. Uninstall does not
delete `%APPDATA%\GYTech PatientSim Pro`.

The v1.0.2 MSI silently installed, uninstalled, reinstalled, upgraded from v1.0.1
and passed the installed-app smoke launch on Windows 11 x64 (72/72 QA checks).
See [reports/microsoft-store/QA_REPORT.md](reports/microsoft-store/QA_REPORT.md).
The published GitHub MSI is still unsigned and is separate from the Microsoft
Store MSIX submission.

### EXE installer (latest published release: v1.0.2)

1. Run `GYTech-PatientSim-Pro-Setup-v1.0.2.exe`.
2. Follow the assisted installer.
3. Select an installation directory if offered.
4. Choose the optional Desktop shortcut and Start Menu shortcut.
5. Launch **GYTech PatientSim Pro**.

### MSI (latest published release: v1.0.2)

Use Windows Installer:

```powershell
msiexec /i "GYTech-PatientSim-Pro-x64-v1.0.2.msi"
```

Silent deployment for a managed environment (test your own policy first):

```powershell
msiexec /i "GYTech-PatientSim-Pro-x64-v1.0.2.msi" /qn /l*v install.log
```

The MSI installs per-user by default and uses a fixed upgrade code. On Windows 11
x64, v1.0.2 passed silent MSI install/uninstall/reinstall and a v1.0.1 → v1.0.2
upgrade (72/72 QA checks). Windows 10 and a fresh-machine test were not executed.
The published GitHub MSI remains unsigned.

### Portable ZIP (latest published release: v1.0.2)

1. Extract the entire `GYTech-PatientSim-Pro-Portable-v1.0.2.zip`.
2. Run `GYTech PatientSim Pro.exe` from the extracted folder.
3. No installer or administrator rights required.
4. Local data still lives in `%APPDATA%\GYTech PatientSim Pro`; the profile is
   not stored inside the extracted folder.
5. Delete the extracted folder to remove the portable application. Delete the
   profile folder separately only after exporting anything you need.

See `PORTABLE-README.txt` inside the extracted package.

---

## 4. Linux

Build on a Linux machine/CI runner:

```bash
npm ci
npm run desktop:build:linux
```

Configured formats:

- `GYTech-PatientSim-Pro-Linux-x64.AppImage`
- `GYTech-PatientSim-Pro-Linux-x64.deb`
- `GYTech-PatientSim-Pro-Linux-x64.rpm`

These were **not built or verified** on the Windows development host. Do not
claim a working Linux package until the native CI job completes and the package
is launched on a representative distribution. Package managers may require an
owner-approved maintainer contact.

## 5. macOS

Build on macOS/CI:

```bash
npm ci
CSC_IDENTITY_AUTO_DISCOVERY=false npm run desktop:build:mac
```

Configured formats:

- `GYTech-PatientSim-Pro-macOS-x64.dmg`
- `GYTech-PatientSim-Pro-macOS-arm64.dmg`

The builds are unsigned and not notarised. Gatekeeper may block first launch.
Do not claim Apple signing or notarisation without verified credentials and a
completed notarisation/stapling process.

---

## 6. Browser/development edition

### Requirements

- Modern browser with ES modules, Canvas 2D, CSS Grid/Flexbox, Web Audio, and
  localStorage. Chromium-based browsers are the primary verified environment.
- A local HTTP server. Opening `index.html` via `file://` is unsupported.
- Node.js 18+ and npm are optional for the static server and required for tests
  and desktop builds.

### Download or clone

Use the official repository:
<https://github.com/gytech2026/GYTech-PatientSim-Pro>.

### Run

```powershell
npm install
npm start
```

Open <http://127.0.0.1:8080/>.

Python alternative:

```powershell
python -m http.server 8080
```

Node server direct:

```powershell
node serve.js
node serve.js 8090
```

The server binds to `127.0.0.1`.

### First launch

1. Wait for the bedside monitor to load.
2. Click the application or **AUDIO** to unlock Web Audio.
3. Select a sample patient or create a simulation patient.
4. Choose a scenario or use the Instructor panel.
5. Review [docs/USER_GUIDE.md](docs/USER_GUIDE.md).

---

## 7. Local data and uninstallation

### Windows desktop data

- `%APPDATA%\GYTech PatientSim Pro` — settings, synthetic patients, active
  context, history, update preferences.
- `%APPDATA%\GYTech PatientSim Pro\logs\patientsim-pro.log` — application log.
- `%APPDATA%\GYTech PatientSim Pro\window-state.json` — window geometry.

Use **Settings → Desktop Application → Export Data** before migrating or
removing a profile.

### Uninstall

- **EXE:** use Windows Apps & Features or the uninstaller in the installation
  folder. Application data is preserved.
- **MSI:** use `msiexec /x {PRODUCT-CODE}` or Apps & Features. Application data
  is preserved.
- **Portable:** delete the extracted folder. Data remains in `%APPDATA%` until
  manually removed.
- **Browser:** delete the project folder and clear site data for the local origin.

No GYTech account, cloud sync, or telemetry data is created.

---

## 8. Updating

The desktop app uses **Notify Then Download** only. It never silently installs.
The official update source is the GitHub repository configured in
`desktop/update-config.json` as `gytech2026/GYTech-PatientSim-Pro`. Update checks
use `https://api.github.com/repos/gytech2026/GYTech-PatientSim-Pro/releases/latest`
and require no token for public releases.

**No package format supports automatic installation.** When a newer stable release
exists, **Download Update** opens
`https://github.com/gytech2026/GYTech-PatientSim-Pro/releases` in the system
browser and the user installs manually. The Settings panel also provides a
**RELEASES** button for manual checks.

**v1.0.2 is the latest published stable GitHub Release.** The application reports
it when a check succeeds, so **Download Update** opens the official release page.
Only newer stable releases than the installed version are offered. See
[docs/UPDATE_SYSTEM.md](docs/UPDATE_SYSTEM.md).

---

## 9. Development and packaging commands

```powershell
npm run validate
npm run check:secrets
npm run test:load
npm run test:interactive
npm run test:deep
npm run test:ui
npm run test:desktop
npm run screenshots
npm run desktop:build:win
npm run desktop:checksums
npm run desktop:smoke -- "release\win-unpacked\GYTech PatientSim Pro.exe"
```

On headless Linux:

```bash
xvfb-run -a --server-args="-screen 0 1920x1080x24" npm run test:ui
```

Do not run packaging or tests with `ELECTRON_RUN_AS_NODE=1`; clear it first:

```powershell
$env:ELECTRON_RUN_AS_NODE=$null
```

---

## 10. Troubleshooting

### Blank browser page

- Confirm an HTTP URL, not `file://`.
- Check the browser console.
- Confirm `index.html`, `css/`, `js/`, and `assets/` share the project root.
- Clear cached files and reload.

### Desktop app does not start

- Launch the installed app, not `index.html`.
- Check `%APPDATA%\GYTech PatientSim Pro\logs\patientsim-pro.log`.
- Confirm no older instance is holding the single-instance lock.
- The executable is unsigned; follow your organisation's policy for SmartScreen
  warnings.

### No alarm audio

- Click the app or **AUDIO** first; browsers/Electron block audio before a user
  gesture.
- Check application volume, OS volume, and mute state.
- Speech synthesis voices vary by platform and were not acoustically verified.

### Update check unavailable

- "No stable release has been published" is expected until a stable GitHub
  Release exists for `gytech2026/GYTech-PatientSim-Pro`.
- Rate limiting (HTTP 403/429) and timeouts are reported without blocking the
  simulator.
- Network failures are non-blocking; the simulator remains usable offline.
- Use the **RELEASES** button or
  <https://github.com/gytech2026/GYTech-PatientSim-Pro/releases> to download
  manually. No format installs updates automatically.

See [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) for more.

---

Copyright © 2026 GYTech. All Rights Reserved.
