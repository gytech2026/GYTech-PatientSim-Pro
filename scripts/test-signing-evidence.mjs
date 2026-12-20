/*
 * Regression fixtures for the exact SHA-256 / signing-evidence policy used by
 * scripts/stage-microsoft-store.mjs. No real certificates or bypasses.
 */
import fs from 'node:fs';
import path from 'node:path';
import { evaluateSigningEvidence } from './lib/signing-evidence.mjs';

const version = '1.0.2';
const msiName = `GYTech-PatientSim-Pro-x64-v${version}.msi`;
const exeName = `GYTech-PatientSim-Pro-Setup-v${version}.exe`;
const zipName = `GYTech-PatientSim-Pro-Portable-v${version}.zip`;
const artifacts = [
  { name: msiName, type: 'msi', sha256: 'a'.repeat(64) },
  { name: exeName, type: 'nsis', sha256: 'b'.repeat(64) },
  { name: zipName, type: 'zip', sha256: 'c'.repeat(64) },
];
function entry(name, sha) {
  return { path: `release/${name}`, exists: true, sha256: sha, status: 'Valid', signToolVerified: true, signToolExitCode: 0, timestamped: true, codeSigningEku: true, signerValidAtTimestamp: true };
}
function validSignature() {
  return { version, summary: { total: 2, valid: 2, allValid: true, allTimestamped: true, allCodeSigningEku: true, allSignersValidAtTimestamp: true }, entries: [entry(msiName, 'a'.repeat(64)), entry(exeName, 'b'.repeat(64))] };
}
const results = [];
function test(name, pass, detail = '') { results.push({ name, pass: Boolean(pass), detail }); console.log(`${pass ? 'PASS' : 'FAIL'}  ${name}${detail ? '  :: ' + detail : ''}`); }
function check(name, signature, expectValid, art = artifacts) {
  const r = evaluateSigningEvidence({ signature, version, artifacts: art });
  test(name, r.valid === expectValid, `valid=${r.valid} errors=${r.errors.length ? r.errors[0] : 'none'}`);
}
check('Baseline valid signature evidence passes exact artifact binding', validSignature(), true);
check('Missing signature report fails', null, false);
let s = validSignature(); s.version = '1.0.1'; check('Version mismatch fails', s, false);
s = validSignature(); s.summary.allValid = false; check('summary.allValid=false fails', s, false);
s = validSignature(); s.summary.valid = 1; check('Summary valid < total fails', s, false);
s = validSignature(); s.summary.total = 0; s.entries = []; check('Empty signature report fails', s, false);
s = validSignature(); s.summary.allTimestamped = false; check('summary.allTimestamped=false fails', s, false);
s = validSignature(); s.summary.allCodeSigningEku = false; check('summary.allCodeSigningEku=false fails', s, false);
s = validSignature(); s.summary.allSignersValidAtTimestamp = false; check('summary.allSignersValidAtTimestamp=false fails', s, false);
s = validSignature(); s.entries[0].status = 'Invalid'; check('Entry status Invalid fails', s, false);
s = validSignature(); s.entries[0].signToolVerified = false; check('Entry SignTool verification false fails', s, false);
s = validSignature(); s.entries[0].signToolExitCode = 1; check('Entry SignTool exit code non-zero fails', s, false);
s = validSignature(); s.entries[0].timestamped = false; check('Entry timestamped=false fails', s, false);
s = validSignature(); s.entries[0].codeSigningEku = false; check('Entry code-signing EKU false fails', s, false);
s = validSignature(); s.entries[0].timestamped = true; s.entries[0].signerValidAtTimestamp = false; check('timestamped=true cannot substitute for signerValidAtTimestamp=false', s, false);
s = validSignature(); s.entries[0].sha256 = ''; check('Missing SHA-256 evidence fails', s, false);
s = validSignature(); s.entries[0].sha256 = 'not-a-sha'; check('Malformed SHA-256 evidence fails', s, false);
s = validSignature(); s.entries[0].sha256 = 'd'.repeat(64); check('Signature evidence SHA-256 mismatch with built MSI fails', s, false);
s = validSignature(); s.entries.pop(); check('Missing Setup EXE signature evidence fails', s, false);
s = validSignature(); s.entries[1].path = 'release/wrong-name.exe'; check('Evidence entry for wrong artifact name fails', s, false);
s = validSignature(); s.entries[0].exists = false; check('Missing required file evidence fails', s, false);
const summary = { passed: results.filter((r) => r.pass).length, failed: results.filter((r) => !r.pass).length, total: results.length };
const out = { schema: 'gytech-signing-evidence-tests.v1', generatedAt: new Date().toISOString(), summary, results };
const outPath = path.join(process.cwd(), 'reports', 'remediation', 'SIGNING_EVIDENCE_TESTS.json');
fs.mkdirSync(path.dirname(outPath), { recursive: true });
fs.writeFileSync(outPath, JSON.stringify(out, null, 2) + '\n');
console.log(`==== SIGNING EVIDENCE TESTS passed=${summary.passed} failed=${summary.failed} total=${summary.total} ====`);
process.exit(summary.failed ? 1 : 0);
