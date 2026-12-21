# Windows QA Safety Report — Installer QA Marker Lifecycle

> **Historical pre-release QA snapshot — status superseded.** Current status:
> v1.0.2 is **published stable on GitHub Releases** and the Microsoft Store
> listing is **live and available now** at <https://apps.microsoft.com/detail/9NQHGDWGPKBX>. See
> [`POST_RELEASE_STATUS_UPDATE.md`](POST_RELEASE_STATUS_UPDATE.md).

**Date:** 2026-12-20 (Asia/Singapore)
**Scope:** `scripts/windows-store-qa.ps1`, new `scripts/lib/qa-marker.ps1`, `scripts/test-qa-marker-safety.ps1`, real installer QA rerun.
**Status: PASS for marker safety and real local installer QA; platform coverage limitations remain NOT EXECUTED.**

---

## 1. Defect found

The previous QA script used the fixed path:

`%APPDATA%\GYTech PatientSim Pro\microsoft-store-qa-marker.txt`

and unconditionally overwrote it with `Set-Content`, then unconditionally deleted it at the end. If a real user or prior interrupted QA run had a file at that path, the QA script would destroy/overwrite user data. Cleanup also ran only on the normal path, not in an exception-safe `finally` block.

## 2. Implemented fix

New helper `scripts/lib/qa-marker.ps1`:

- **Unique marker name per run:** `microsoft-store-qa-marker.<GUID hex>.txt` inside the user's existing `%APPDATA%\GYTech PatientSim Pro` directory.
- **Exclusive creation:** opens with `FileMode.CreateNew`; if the path already exists, creation throws and nothing is overwritten.
- **Name/path containment:** marker name must match the safe pattern; resolved marker path must remain inside the user-data directory; unsafe names/path traversal rejected.
- **Cleanup is helper-only and idempotent:** `Remove-QaMarker` removes only the exact marker object/path it created, only when still inside userData and only if it is a leaf file. It never deletes the user-data directory, unrelated files, the legacy fixed-name marker, or settings.
- **Exception-safe QA script:** the QA body (from marker seed through report write) is wrapped in `try { … } finally { Remove-QaMarker $qaMarker }`; normal-path cleanup also calls the helper before the result is recorded; `finally` repeats cleanup safely if any step throws. The report write occurs inside try; an exception still runs finally, leaving user data intact.
- **Pre-existing legacy marker:** never touched. The fixed `microsoft-store-qa-marker.txt` is not created, overwritten or deleted by the new script.
- All existing install/uninstall/reinstall/upgrade/NSIS checks and user-data-preservation assertions are retained.

QA `%APPDATA%` user-data directory itself is retained; only the unique marker file created by this run is removed.

## 3. Regression fixtures — PASS 7/7

`powershell -NoProfile -ExecutionPolicy Bypass -File scripts/test-qa-marker-safety.ps1` →
[`WINDOWS_QA_MARKER_TESTS.json`](WINDOWS_QA_MARKER_TESTS.json). Uses only a temporary directory (never real `%APPDATA%`):

| Fixture | Result |
|---|---|
| New marker uses unique filename and preserves pre-existing legacy marker/settings files | PASS |
| Cleanup removes only new marker, never legacy marker/user-data directory | PASS |
| Pre-existing marker and settings bytes unchanged after cleanup | PASS |
| Existing marker collision fails without overwriting (`CreateNew`) | PASS |
| Simulated interrupted execution cleans up own marker in finally and preserves user data | PASS |
| User-data directory is never deleted | PASS |
| Unsafe/path-traversal marker name outside userData rejected | PASS |
| **Total** | **PASS 7/7** |

The interruption fixture simulates an exception after marker creation and runs the same finally/cleanup helper; it does not kill an OS process mid-MSIX transaction. No test process was terminated forcefully against the real user-data directory.

## 4. Real installer QA rerun after the fix

Executed on final local Electron 45.8.2 artifacts (Windows 11 Home x64, build 26300):

`powershell -NoProfile -ExecutionPolicy Bypass -File scripts/windows-store-qa.ps1 -PreviousMsiPath 'release\GYTech-PatientSim-Pro-x64-v1.0.1.msi'`

Result: **PASS — 72/72, exit 0**; full results overwritten in `reports/microsoft-store/QA_INSTALLER_RESULTS.json`.
- fresh silent MSI install/uninstall/reinstall, MSI 1.0.1→1.0.2 upgrade, NSIS `/S` install/uninstall, shortcuts, publisher/version metadata, no services/startup entries, smoke launch;
- user-data marker preserved after each operation;
- final cleanup removed only the unique marker; user-data directory exists; no leftover QA marker files found;
- existing `%APPDATA%\GYTech PatientSim Pro` directory was left intact throughout.

## 5. Status classification

| Item | Status |
|---|---|
| Unique/exclusive marker, never overwrite pre-existing fixed marker | PASS |
| Exception-safe cleanup (try/finally), directory never deleted | PASS |
| Regression fixtures (pre-existing marker, collision, interruption, traversal) | PASS 7/7 |
| Real local MSI/NSIS QA after change | PASS 72/72 |
| No leftover QA marker after real QA | PASS |
| Actual forced process kill during live installation | NOT EXECUTED |
| Windows 10 / separate standard-user account / accessibility | NOT EXECUTED |
| MSIX installed-package QA | **BLOCKED** — production MSIX not built (automation secrets missing, workflow not dispatched); not installed |
| Trusted signing QA | **BLOCKED** — no trusted certificate |

**Owner action / limitation:** do not run this QA against a production machine with real user data without understanding it installs/uninstalls real GYTech MSI/NSIS packages on the current account; pre-existing user files are now protected from marker overwrite, but QA still performs real installer operations on the signed/unsigned local build. WACK/MSIX QA remain dependent on owner identity.
