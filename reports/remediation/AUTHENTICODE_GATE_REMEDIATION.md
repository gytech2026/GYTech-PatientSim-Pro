# Authenticode Gate Remediation — GYTech PatientSim Pro v1.0.2

> **Historical pre-release signing snapshot — status superseded.** Current status:
> v1.0.2 is **published stable on GitHub Releases**; its GitHub installers remain
> unsigned. The Microsoft Store listing is **live and available now** at <https://apps.microsoft.com/detail/9NQHGDWGPKBX>. See
> [`POST_RELEASE_STATUS_UPDATE.md`](POST_RELEASE_STATUS_UPDATE.md).

**Date:** 2026-12-20 (Asia/Singapore)
**Scope:** `scripts/verify-signatures.ps1`, `scripts/stage-microsoft-store.mjs`, signing evidence policy and regression tests.
**Status: PASS for gate logic and regression fixtures; BLOCKED for actual signed MSI/EXE release (no trusted certificate).** No signed artifact was produced or claimed.

---

## 1. Defect found and corrected

The prior strict policy still contained:

```powershell
... -and ($_.signerCurrentlyValid -or $_.timestamped)
```

That allowed `timestamped=true` to bypass the required certificate-validity-at-timestamp condition. It also compared the SignTool timestamp against `Get-AuthenticodeSignature`'s signer certificate, which for Microsoft OS binaries is a **catalog signer** and can be a different certificate from the embedded Authenticode signer SignTool verifies. That produced inconsistent signer/timestamp data.

### Corrected signer source

`verify-signatures.ps1` now extracts the **embedded Authenticode signer certificate** with `[System.Security.Cryptography.X509Certificates.X509Certificate]::CreateFromSignedFile()` and converts it to `X509Certificate2` for EKU/validity processing. `Get-AuthenticodeSignature` remains the Windows trust/status source and is retained as fallback. The report records `signatureType` and `signerCertificateSource`.

For Microsoft `d3dcompiler_47.dll` on the Electron 45 build this now correctly reports:
- `Status=Valid` (trusted chain), `SignatureType=Catalog` for the OS catalog, embedded signer `CN=Microsoft Corporation…`;
- embedded signer validity: NotBefore `2026-03-06T03:58:26+08:00`, NotAfter `2027-03-04T03:58:26+08:00`;
- SignTool verified timestamp: `2026-06-10T10:54:46`;
- `signerValidAtTimestamp=true`; code-signing EKU present.

The final valid condition in the shared policy helper (`scripts/lib/authenticode-policy.ps1`) is an AND of every mandatory condition; **`allValid` fails if any single condition fails or any required file is missing**:

| Mandatory condition | Field/logic |
|---|---|
| File exists / no missing required file | `exists=true`; `missing=0`; `total>0` |
| Trusted Authenticode validity | `status == 'Valid'` (Windows trusted chain; validity/timestamp evaluated by WinVerifyTrust) |
| SignTool verification | `/pa /all /v` exit code **0**; `signToolVerified=true`, `signToolExitCode=0` |
| SHA-256 verification evidence | valid 64-hex `sha256` for every entry; computed from the file |
| Verified timestamp | `timestamped=true` (TimeStamperCertificate present and SignTool-verified) |
| Code Signing EKU | `codeSigningEku=true` (`1.3.6.1.5.5.7.3.3`) |
| Signer certificate valid at signing timestamp | `signerValidAtTimestamp=true` (embedded NotBefore ≤ verified timestamp ≤ NotAfter) |
| No timestamp substitution | `timestamped=true` alone never satisfies the policy; `-or` removed; helper is strict AND |

`allValid` requires `total>0`, `valid==total`, and `missing==0`; summary also exposes `allTimestamped`, `allCodeSigningEku`, `allSignersValidAtTimestamp`.

### Staging SHA-256 binding

`scripts/lib/signing-evidence.mjs` is the pure policy used by `scripts/stage-microsoft-store.mjs` and tests. `--require-signed` now requires:

- report version matches `package.json` version; `summary.total>0`; `summary.total==entries.length`; `valid==total`; `allValid`, `allTimestamped`, `allCodeSigningEku`, `allSignersValidAtTimestamp` all true;
- every entry passes all conditions above;
- an exact `release/<name>` entry exists for **both** MSI and Setup EXE with the same **exact built SHA-256** and passing policy evidence.

`stage-microsoft-store.mjs` refuses to stage signed artifacts when any check fails; no exception/bypass exists.

---

## 2. Actual unsigned build result (truthful evidence)

`powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify-signatures.ps1` after the fix (Exit 0 without `-RequireSigned` because it is an unsigned report):

- total **10** (2 installers + 8 packaged PE), **valid 1**, **NotSigned 9**, invalid 0, missing 0;
- `allValid=false`, `allTimestamped=false`, `allCodeSigningEku=false`, `allSignersValidAtTimestamp=false` (only 1 of each);
- the single valid entry is `release/win-unpacked/d3dcompiler_47.dll` (Microsoft, timestamped, EKU, `signerValidAtTimestamp=true`);
- MSI, NSIS Setup EXE, app EXE, `dxcompiler.dll`, `ffmpeg.dll`, `GYTech PatientSim Pro_wer.dll`, `vk_swiftshader.dll`, `vulkan-1.dll`, `resources/elevate.exe` are NotSigned.

`verify-signatures.ps1 -RequireSigned` exits **1**; `node scripts/stage-microsoft-store.mjs --require-signed` exits **1** with the missing summary/strict conditions listed. No signed MSI/EXE exists; actual signed-build certificate chain/EKU/timestamp/RFC3161 verification remains **BLOCKED pending trusted certificate**. No self-signed/development certificate and no bypass was used.

---

## 3. Regression tests (every individual failure condition)

### Authenticode policy fixtures — **PASS 14/14**

`powershell -NoProfile -ExecutionPolicy Bypass -File scripts/test-authenticode-gate.ps1` →
[`AUTHENTICODE_GATE_TESTS.json`](AUTHENTICODE_GATE_TESTS.json). Pure policy fixtures cover:

1. baseline all-conditions fixture passes;
2. missing required file (`exists=false`) fails;
3. `status != Valid` fails;
4. `status=NotSigned` fails;
5. `signToolVerified=false` fails;
6. non-zero `signToolExitCode` fails;
7. missing/empty SHA-256 fails;
8. malformed SHA-256 fails;
9. `timestamped=false` fails;
10. `codeSigningEku=false` fails;
11. **`timestamped=true` + `signerValidAtTimestamp=false` fails**;
12. aggregate `allValid=false` when one of two entries fails one condition;
13. empty file set cannot pass `allValid`;
14. two fully valid fixtures produce `allValid=true`.

### Staging/signing-evidence fixtures — **PASS 21/21**

`node scripts/test-signing-evidence.mjs` → [`SIGNING_EVIDENCE_TESTS.json`](SIGNING_EVIDENCE_TESTS.json). Covers valid baseline, missing report, version mismatch, every summary/all flag false, empty summary, entry status/SignTool/SHA-256/timestamp/EKU/signer-valid-at-timestamp failures, `timestamped=true` substitution attempt, missing/malformed SHA, exact MSI/Setup SHA-256 mismatch, missing Setup evidence entry, wrong artifact name, missing file evidence.

`npm run test:signing-gates` runs both suites. It is also run in the new CI Windows job and in the manual MSIX workflow.

---

## 4. Status classification

| Item | Status |
|---|---|
| `timestamped` OR bypass removed | PASS |
| Embedded signer validity-at-timestamp calculation | PASS — verified on real Microsoft pre-signed DLL |
| Required conditions strict AND / no missing file tolerance | PASS |
| SHA-256 evidence binding in staging | PASS |
| Individual failure-condition regression fixtures | PASS — 14/14 + 21/21 |
| Actual unsigned build rejected by `-RequireSigned` / `--require-signed` | PASS — exit 1 |
| Real CA-trusted MSI/EXE signing and verification | **BLOCKED** — no trusted certificate; no claim of signed artifacts |
| Store MSIX path | Separate; not used as proof of Authenticode MSI/EXE signing. See `MSIX_MIGRATION_REPORT.md`. |
