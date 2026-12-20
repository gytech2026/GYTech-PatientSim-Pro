/*
 * Stages the owner-authorized MSIX package, computes real SHA-256, and writes
 * SHA256SUMS.txt + BUILD-MANIFEST.json. No signing, no Store submission.
 * The partner identity is read only from validated owner-provided env vars.
 */
import fs from 'node:fs';
import path from 'node:path';
import { createHash } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { readIdentity, validateIdentity } from './validate-msix-identity.mjs';

const root = process.cwd();
const pkg = JSON.parse(fs.readFileSync(path.join(root, 'package.json'), 'utf8'));
const packageArg = process.argv[2];
if (!packageArg) { console.error('Usage: node scripts/msix/stage-msix.mjs <built-appx-or-msix-path>'); process.exit(2); }
const identity = readIdentity(process.env);
const identityCheck = validateIdentity(identity);
if (!identityCheck.valid) { for (const error of identityCheck.errors) console.error(`- ${error}`); process.exit(1); }
const src = path.resolve(packageArg);
if (!fs.existsSync(src) || !fs.statSync(src).isFile()) { console.error(`Package not found: ${src}`); process.exit(1); }
const outDir = path.join(root, 'dist', 'microsoft-store-msix', `v${pkg.version}`);
fs.mkdirSync(outDir, { recursive: true });
const target = path.join(outDir, path.basename(src));
fs.copyFileSync(src, target);
const bytes = fs.statSync(target).size;
const sha256 = createHash('sha256').update(fs.readFileSync(target)).digest('hex');
const commit = (() => { try { return execFileSync('git', ['rev-parse', 'HEAD'], { cwd: root, encoding: 'utf8' }).trim(); } catch { return null; } })();
const electron = (() => { try { return JSON.parse(fs.readFileSync(path.join(root, 'node_modules', 'electron', 'package.json'), 'utf8')).version; } catch { return null; } })();
const manifest = {
  schema: 'gytech-patientsim-msix-build-manifest.v1',
  application: { name: pkg.productName, packageName: pkg.name, productVersion: pkg.version, architecture: 'x64' },
  msix: { file: path.basename(target), bytes, sha256, manifestVersion: '1.0.2.0', processorArchitecture: 'x64', releaseConfiguration: true },
  partnerCenterIdentity: identity,
  toolchain: { node: process.version, electron, electronBuilder: '26.18.1', msstoreCli: '0.4.5', platform: 'win32-x64' },
  commit,
  generatedAt: new Date().toISOString(),
  signing: { storeDistributionSigning: 'Microsoft Store handles official signing after owner submission', localArtifact: 'unsigned-store-only', policy: 'No development certificate or sideloading signature is accepted by this pipeline.' },
  submission: { automaticSubmit: false, ownerApprovalRequired: true, note: 'This staging step never calls msstore publish/submission commands.' },
};
fs.writeFileSync(path.join(outDir, 'SHA256SUMS.txt'), `${sha256}  ${path.basename(target)}\n`, 'utf8');
fs.writeFileSync(path.join(outDir, 'BUILD-MANIFEST.json'), JSON.stringify(manifest, null, 2) + '\n', 'utf8');
console.log(`STAGED=${target}`);
console.log(`SHA256=${sha256}`);
console.log(`BYTES=${bytes}`);
