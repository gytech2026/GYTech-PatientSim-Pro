/* Regression tests for fail-closed owner-provided MSIX identity validation. */
import fs from 'node:fs';
import path from 'node:path';
import { validateIdentity, readIdentity, EXPECTED_PUBLISHER_DISPLAY_NAME } from './validate-msix-identity.mjs';

const valid = {
  identityName: 'TestFixture.PatientSimPro',
  publisher: 'CN=Test Fixture Only',
  displayName: 'GYTech PatientSim Pro TEST FIXTURE',
  productId: 'TESTPRODUCTID01',
  publisherDisplayName: EXPECTED_PUBLISHER_DISPLAY_NAME,
};
const results = [];
function test(name, pass, detail = '') { results.push({ name, pass: Boolean(pass), detail }); console.log(`${pass ? 'PASS' : 'FAIL'}  ${name}${detail ? '  :: ' + detail : ''}`); }
function check(name, identity, expectValid) { const r = validateIdentity(identity); test(name, r.valid === expectValid, `valid=${r.valid}${r.errors.length ? ' firstError=' + r.errors[0] : ''}`); }
check('Complete owner-provided identity fixture passes', valid, true);
check('All missing identity fails closed', readIdentity({}), false);
for (const key of ['identityName', 'publisher', 'displayName', 'productId', 'publisherDisplayName']) {
  const copy = { ...valid }; copy[key] = ''; check(`Missing ${key} fails closed`, copy, false);
}
check('Publisher Display Name mismatch fails', { ...valid, publisherDisplayName: 'Wrong Publisher' }, false);
check('Malformed Package Identity Name fails', { ...valid, identityName: 'bad name with spaces' }, false);
check('Publisher not in distinguished-name form fails', { ...valid, publisher: 'not-a-dn' }, false);
check('Malformed Product ID fails', { ...valid, productId: 'bad product id!' }, false);
const summary = { passed: results.filter((r) => r.pass).length, failed: results.filter((r) => !r.pass).length, total: results.length };
const outPath = path.join(process.cwd(), 'reports', 'remediation', 'MSIX_IDENTITY_TESTS.json');
fs.mkdirSync(path.dirname(outPath), { recursive: true });
fs.writeFileSync(outPath, JSON.stringify({ schema: 'gytech-msix-identity-tests.v1', generatedAt: new Date().toISOString(), summary, results }, null, 2) + '\n');
console.log(`==== MSIX IDENTITY TESTS passed=${summary.passed} failed=${summary.failed} total=${summary.total} ====`);
process.exit(summary.failed ? 1 : 0);
