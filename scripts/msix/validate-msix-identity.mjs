/*
 * Owner-provided MSIX identity validation. No identity is invented here:
 * values come from GitHub repository variables / environment and must match
 * the actual Partner Center Product Identity page. Missing or inconsistent
 * values fail closed before any packaging step.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

export const EXPECTED_PUBLISHER_DISPLAY_NAME = 'GYTech | Digital Services Solutions';
export const REQUIRED_ENV = [
  'MSSTORE_PACKAGE_IDENTITY_NAME',
  'MSSTORE_PACKAGE_IDENTITY_PUBLISHER',
  'MSSTORE_PACKAGE_DISPLAY_NAME',
  'MSSTORE_PRODUCT_ID',
  'MSSTORE_PUBLISHER_DISPLAY_NAME',
];

export function readIdentity(env = process.env) {
  return {
    identityName: (env.MSSTORE_PACKAGE_IDENTITY_NAME || '').trim(),
    publisher: (env.MSSTORE_PACKAGE_IDENTITY_PUBLISHER || '').trim(),
    displayName: (env.MSSTORE_PACKAGE_DISPLAY_NAME || '').trim(),
    productId: (env.MSSTORE_PRODUCT_ID || '').trim(),
    publisherDisplayName: (env.MSSTORE_PUBLISHER_DISPLAY_NAME || '').trim(),
  };
}

export function validateIdentity(identity, { expectedPublisherDisplayName = EXPECTED_PUBLISHER_DISPLAY_NAME } = {}) {
  const errors = [];
  const fields = [
    ['identityName', 'MSSTORE_PACKAGE_IDENTITY_NAME'],
    ['publisher', 'MSSTORE_PACKAGE_IDENTITY_PUBLISHER'],
    ['displayName', 'MSSTORE_PACKAGE_DISPLAY_NAME'],
    ['productId', 'MSSTORE_PRODUCT_ID'],
    ['publisherDisplayName', 'MSSTORE_PUBLISHER_DISPLAY_NAME'],
  ];
  for (const [key, envName] of fields) {
    if (!identity[key]) errors.push(`${envName} is missing/empty (repository variable required; ask owner for the actual Partner Center Product Identity value).`);
  }
  if (identity.publisherDisplayName && identity.publisherDisplayName !== expectedPublisherDisplayName) {
    errors.push(`Publisher Display Name mismatch: expected exactly "${expectedPublisherDisplayName}", got "${identity.publisherDisplayName}".`);
  }
  if (identity.identityName && !/^[A-Za-z0-9][A-Za-z0-9.-]{0,49}$/.test(identity.identityName)) {
    errors.push('MSSTORE_PACKAGE_IDENTITY_NAME does not look like a valid MSIX Identity Name (1-50 chars: letters/digits/period/hyphen).');
  }
  if (identity.publisher && !/^(CN|O)=.+/i.test(identity.publisher)) {
    errors.push('MSSTORE_PACKAGE_IDENTITY_PUBLISHER must be the Partner Center distinguished-name Publisher (typically CN=...).');
  }
  if (identity.displayName && identity.displayName.length > 256) errors.push('MSSTORE_PACKAGE_DISPLAY_NAME exceeds 256 characters.');
  if (identity.productId && !/^[A-Za-z0-9-]{4,64}$/.test(identity.productId)) {
    errors.push('MSSTORE_PRODUCT_ID has an unexpected format; use the actual Partner Center Product ID (do not invent one).');
  }
  return { valid: errors.length === 0, errors };
}

function main() {
  const args = process.argv.slice(2);
  const jsonIndex = args.indexOf('--json-out');
  const outPath = jsonIndex >= 0 ? args[jsonIndex + 1] : path.join(process.cwd(), 'reports', 'remediation', 'MSIX_IDENTITY_VALIDATION.json');
  const identity = readIdentity(process.env);
  const result = validateIdentity(identity);
  const safeReport = {
    schema: 'gytech-msix-identity-validation.v1',
    generatedAt: new Date().toISOString(),
    expectedPublisherDisplayName: EXPECTED_PUBLISHER_DISPLAY_NAME,
    providedFields: Object.fromEntries(Object.entries(identity).map(([k, v]) => [k, v ? 'present' : 'missing'])),
    identity: result.valid ? identity : null,
    valid: result.valid,
    errors: result.errors,
    note: 'Only validated owner-provided Partner Center identity values are written here. Missing identity fails closed; no values are fabricated.',
  };
  fs.mkdirSync(path.dirname(outPath), { recursive: true });
  fs.writeFileSync(outPath, JSON.stringify(safeReport, null, 2) + '\n', 'utf8');
  if (!result.valid) {
    console.error('MSIX identity gate FAILED — owner-provided Partner Center identity is missing or inconsistent:');
    for (const error of result.errors) console.error(`  - ${error}`);
    console.error('Do not invent Package Identity Name/Publisher/display name/Product ID. Owner must supply actual Partner Center Product Identity values as repository variables.');
    process.exit(1);
  }
  console.log(`MSIX identity gate PASS: identityName=${identity.identityName}; publisher=${identity.publisher}; displayName=${identity.displayName}; productId=${identity.productId}; publisherDisplayName=${identity.publisherDisplayName}`);
}

const isMain = process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url);
if (isMain) main();
