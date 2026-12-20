/*
 * Validates the package.json build.appx / msstoreCliAppId values written by
 * `msstore init` against owner-provided MSIX identity variables. Run before
 * `msstore package`; mismatch fails closed.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { readIdentity, validateIdentity } from './validate-msix-identity.mjs';

function main() {
  const root = process.cwd();
  const packageJsonPath = path.join(root, 'package.json');
  const pkg = JSON.parse(fs.readFileSync(packageJsonPath, 'utf8'));
  const identity = readIdentity(process.env);
  const idCheck = validateIdentity(identity);
  const errors = [...idCheck.errors];
  const appx = pkg.build?.appx || {};
  if (!appx.identityName) errors.push('package.json build.appx.identityName is missing — run msstore init with owner credentials first.');
  if (!appx.publisher) errors.push('package.json build.appx.publisher is missing — run msstore init with owner credentials first.');
  if (!appx.publisherDisplayName) errors.push('package.json build.appx.publisherDisplayName is missing — run msstore init first.');
  if (!appx.displayName) errors.push('package.json build.appx.displayName is missing — run msstore init first.');
  if (!pkg.msstoreCliAppId) errors.push('package.json msstoreCliAppId is missing — run msstore init first.');
  if (appx.identityName && appx.identityName !== identity.identityName) errors.push('package.json build.appx.identityName does not match MSSTORE_PACKAGE_IDENTITY_NAME.');
  if (appx.publisher && appx.publisher !== identity.publisher) errors.push('package.json build.appx.publisher does not match MSSTORE_PACKAGE_IDENTITY_PUBLISHER.');
  if (appx.publisherDisplayName && appx.publisherDisplayName !== identity.publisherDisplayName) errors.push('package.json build.appx.publisherDisplayName does not match MSSTORE_PUBLISHER_DISPLAY_NAME.');
  if (appx.displayName && appx.displayName !== identity.displayName) errors.push('package.json build.appx.displayName does not match MSSTORE_PACKAGE_DISPLAY_NAME.');
  if (pkg.msstoreCliAppId && pkg.msstoreCliAppId !== identity.productId) errors.push('package.json msstoreCliAppId does not match MSSTORE_PRODUCT_ID.');
  if (appx.applicationId && appx.applicationId !== 'App') errors.push(`package.json build.appx.applicationId must be "App" for this Electron package (got "${appx.applicationId}").`);
  const outPath = path.join(root, 'reports', 'remediation', 'MSIX_PROJECT_IDENTITY_VALIDATION.json');
  fs.mkdirSync(path.dirname(outPath), { recursive: true });
  fs.writeFileSync(outPath, JSON.stringify({
    schema: 'gytech-msix-project-identity-validation.v1',
    generatedAt: new Date().toISOString(),
    valid: errors.length === 0,
    fields: {
      identityName: appx.identityName || null,
      publisher: appx.publisher || null,
      publisherDisplayName: appx.publisherDisplayName || null,
      displayName: appx.displayName || null,
      applicationId: appx.applicationId || null,
      productId: pkg.msstoreCliAppId || null,
      version: pkg.version || null,
    },
    errors,
  }, null, 2) + '\n', 'utf8');
  if (errors.length) {
    console.error('MSIX project identity gate FAILED:');
    for (const error of errors) console.error(`  - ${error}`);
    process.exit(1);
  }
  console.log('MSIX project identity gate PASS: package.json build.appx/msstoreCliAppId exactly match owner-provided identity variables.');
}
main();
