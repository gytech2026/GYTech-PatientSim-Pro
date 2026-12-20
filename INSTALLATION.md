# Installation and Execution — GYTech PatientSim Pro

**Version:** 1.0.2 (Microsoft Store release preparation)  
**Copyright © 2026 GYTech. All Rights Reserved.**

> Educational simulation only. Not a medical device. See
> [DISCLAIMER.md](DISCLAIMER.md).

---

## 1. Choose an edition

| Edition | Best for | Install required | Verified here |
|---|---|---|---|
| Windows EXE installer | Standard Windows desktop installation | Yes | **Yes** — Windows 11 x64 |
| Windows MSI | Managed / Windows Installer deployment | Yes | **Yes** — Windows 11 x64 |
| Windows Portable ZIP | No-install use from an extracted folder | No | **Yes** — Windows 11 x64 |
| Linux AppImage/DEB/RPM | Linux desktop | Depends on format | **No** — configured for native CI |
| macOS DMG | macOS desktop | DMG mount/copy | **No** — configured for native CI |
| Browser development | Development, review, GitHub Pages | Local server | Chromium tested |

Public Windows downloads are published on GitHub Releases:
<https://github.com/gytech2026/GYTech-PatientSim-Pro/releases/tag/v1.0.1>. Verify
downloaded files against the SHA-256 digests shown on that release page.

**v1.0.2 status:** the Microsoft Store target is an MSIX/AppX package built via
the official Microsoft Store Developer CLI Electron integration. The official
Partner Center identity is supplied and mapped to the five `MSSTORE_*`
repository variables; no production MSIX exists yet because the four Partner
Center automation encrypted secrets are missing, so the manual MSIX workflow
fails closed until the owner configures them. Microsoft Store handles Store
distribution signing after owner submission. Separately, the
v1.0.2 MSI, Setup EXE and Portable ZIP are GitHub/direct-distribution artifacts
(not the Store package), built and QA-tested locally under
`dist/microsoft-store/v1.0.2/`; they are unsigned and **not published** until
trusted Authenticode signing is applied. v1.0.1 remains the latest published
release.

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

### v1.0.2 Microsoft Store package (MSIX path — production build blocked pending Partner Center automation secrets)

The Store target is an x64 MSIX/AppX from `msstore package` with manifest version
`1.0.2.0`, the real Electron application, `runFullTrust`, and unsigned
Store-only packaging (Microsoft Store signs it after owner submission). It must
use the actual Partner Center Package Identity Name, Package Identity Publisher,
reserved display name and Product ID; the official values have been supplied and
validated; the four Partner Center automation encrypted secrets are still
missing. See
[reports/remediation/MSIX_MIGRATION_REPORT.md](reports/remediation/MSIX_MIGRATION_REPORT.md).

### v1.0.2 GitHub Releases artifacts (separate from Store; prepared, unpublished, unsigned)

Primary GitHub/direct-distribution package: `GYTech-PatientSim-Pro-x64-v1.0.2.msi`
(per-user MSI, x64; ProductVersion `1.0.2.0`, en-US, Manufacturer `GYTech`). The
assisted installer is `GYTech-PatientSim-Pro-Setup-v1.0.2.exe`. These require
trusted Authenticode signing and are not the Microsoft Store submission package.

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
These unsigned local artifacts must not be submitted to Partner Center.

### EXE installer (latest published release: v1.0.1)

1. Run `GYTech-PatientSim-Pro-Setup-v1.0.1.exe`.
2. Follow the assisted installer.
3. Select an installation directory if offered.
4. Choose the optional Desktop shortcut and Start Menu shortcut.
5. Launch **GYTech PatientSim Pro**.

### MSI (latest published release: v1.0.1)

Use Windows Installer:

```powershell
msiexec /i "GYTech-PatientSim-Pro-x64-v1.0.1.msi"
```

Silent deployment for a managed environment (test your own policy first):

```powershell
msiexec /i "GYTech-PatientSim-Pro-x64-v1.0.1.msi" /qn /l*v install.log
```

The MSI installs per-user by default and uses a fixed upgrade code. The current
release's MSI clean-install and uninstall path was tested. An NSIS 1.0.0 →
synthetic 1.0.1 upgrade passed locally. The public v1.0.1 release exists, but a
public 1.0.0 → 1.0.1 upgrade and the MSI cross-version upgrade were not
separately executed.

### Portable ZIP (latest published release: v1.0.1)

1. Extract the entire `GYTech-PatientSim-Pro-Portable-v1.0.1.zip`.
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

**v1.0.1 is the latest published stable GitHub Release.** The application reports
it when a check succeeds, so **Download Update** opens the official release page.
Only newer stable releases than the installed version are offered; an installed
v1.0.2 build reports up-to-date until a newer release (or v1.0.2 itself) is
published. See [docs/UPDATE_SYSTEM.md](docs/UPDATE_SYSTEM.md).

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
