/*
 * GYTech PatientSim Pro
 * Copyright © 2026 GYTech. All Rights Reserved.
 *
 * Stages the Windows x64 Microsoft Store submission artifacts from verified
 * build outputs, computes real SHA-256 digests, and writes the build manifest.
 * Never fabricates an artifact or checksum, and refuses unsigned staging when
 * --require-signed is passed (CI uses this gate).
 *
 * Usage: node scripts/stage-microsoft-store.mjs [--require-signed]
 */
import { createHash } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';

const ROOT = process.cwd();
const pkg = JSON.parse(fs.readFileSync(path.join(ROOT, 'package.json'), 'utf8'));
const version = pkg.version;
const requireSigned = process.argv.includes('--require-signed');
const releaseDir = path.join(ROOT, 'release');
const outDir = path.join(ROOT, 'dist', 'microsoft-store', `v${version}`);
const reportsDir = path.join(ROOT, 'reports', 'microsoft-store');

const artifactNames = [
  { name: `GYTech-PatientSim-Pro-x64-v${version}.msi`, type: 'msi', role: 'Microsoft Store primary submission package', required: true },
  { name: `GYTech-PatientSim-Pro-Setup-v${version}.exe`, type: 'nsis', role: 'Windows assisted installer (secondary direct download)', required: true },
  { name: `GYTech-PatientSim-Pro-Portable-v${version}.zip`, type: 'zip', role: 'Portable archive (not a Store submission package, no installer)', required: false },
];

function sha256File(filePath) {
  return new Promise((resolve, reject) => {
    const hash = createHash('sha256');
    const stream = fs.createReadStream(filePath);
    stream.on('data', (chunk) => hash.update(chunk));
    stream.on('error', reject);
    stream.on('end', () => resolve(hash.digest('hex')));
  });
}

function git(args) {
  try {
    return execFileSync('git', args, { cwd: ROOT, encoding: 'utf8' }).trim();
  } catch {
    return '';
  }
}

const signatureReportPath = path.join(reportsDir, 'SIGNATURE-REPORT.json');
let signature = null;
if (fs.existsSync(signatureReportPath)) {
  try {
    signature = JSON.parse(fs.readFileSync(signatureReportPath, 'utf8').replace(/^\uFEFF/, ''));
  } catch (error) {
    console.error(`Could not parse SIGNATURE-REPORT.json: ${error.message}`);
    process.exit(1);
  }
}
const signatureValid = Boolean(
  signature
  && signature.version === version
  && signature.summary?.total > 0
  && signature.summary?.valid === signature.summary?.total
  && signature.summary?.allValid === true
  && signature.summary?.allTimestamped === true
  && Array.isArray(signature.entries)
);
const signedVerified = signatureValid;
if (requireSigned && !signedVerified) {
  console.error('Refusing to stage: Authenticode verification is not valid for every package/PE file.');
  console.error('Provide a CA-trusted code-signing certificate (CSC_LINK/CSC_KEY_PASSWORD) and rerun.');
  process.exit(1);
}

if (!fs.existsSync(outDir)) fs.mkdirSync(outDir, { recursive: true });

const artifacts = [];
for (const spec of artifactNames) {
  const source = path.join(releaseDir, spec.name);
  if (!fs.existsSync(source)) {
    if (spec.required) {
      console.error(`Required artifact missing: release/${spec.name}`);
      process.exit(1);
    }
    continue;
  }
  const target = path.join(outDir, spec.name);
  fs.copyFileSync(source, target);
  const stat = fs.statSync(target);
  artifacts.push({
    name: spec.name,
    type: spec.type,
    role: spec.role,
    bytes: stat.size,
    sha256: await sha256File(target),
  });
}

// The signature report must describe THIS exact build: every installer artifact
// must have a matching report entry with the same SHA-256, Valid status,
// successful SignTool verification and a verified timestamp.
if (requireSigned) {
  for (const artifact of artifacts.filter((a) => a.type === 'msi' || a.type === 'nsis')) {
    const entry = signature.entries.find((e) => e.path === `release/${artifact.name}`);
    if (!entry || entry.sha256 !== artifact.sha256 || entry.status !== 'Valid'
      || entry.signToolVerified !== true || entry.timestamped !== true) {
      console.error(`Signature evidence does not match built artifact: ${artifact.name}`);
      process.exit(1);
    }
  }
}

// Copy human-facing release documents and reports into the staging folder.
const docsToCopy = [
  [path.join(ROOT, 'docs', `RELEASE_NOTES_v${version}.md`), 'RELEASE-NOTES.md'],
  [path.join(ROOT, 'INSTALLATION.md'), 'INSTALLATION.md'],
  [path.join(reportsDir, 'SIGNATURE-REPORT.md'), 'SIGNATURE-REPORT.md'],
  [path.join(reportsDir, 'QA_REPORT.md'), 'QA_REPORT.md'],
  [path.join(reportsDir, 'STORE_COMPATIBILITY.md'), 'STORE-COMPATIBILITY.md'],
  [path.join(reportsDir, 'PARTNER_CENTER_HANDOFF.md'), 'PARTNER-CENTER-HANDOFF.md'],
  [path.join(reportsDir, 'COMPLETE_RELEASE_CHECKLIST.md'), 'COMPLETE-RELEASE-CHECKLIST.md'],
];
for (const [source, name] of docsToCopy) {
  if (fs.existsSync(source)) fs.copyFileSync(source, path.join(outDir, name));
}

const lines = artifacts.map((a) => `${a.sha256}  ${a.name}`);
fs.writeFileSync(path.join(outDir, 'SHA256SUMS.txt'), `${lines.join('\n')}\n`, 'utf8');

const commit = git(['rev-parse', 'HEAD']);
const status = git(['status', '--porcelain']);
const electronVersion = (() => {
  try { return JSON.parse(fs.readFileSync(path.join(ROOT, 'node_modules', 'electron', 'package.json'), 'utf8')).version; } catch { return null; }
})();
const electronBuilderVersion = (() => {
  try { return JSON.parse(fs.readFileSync(path.join(ROOT, 'node_modules', 'electron-builder', 'package.json'), 'utf8')).version; } catch { return null; }
})();

const manifest = {
  schema: 'gytech-patientsim-store-build-manifest.v1',
  application: {
    name: pkg.productName,
    packageName: pkg.name,
    version,
    architecture: 'x64',
    platform: 'win32',
    appId: 'com.gytech.patientsimpro',
    publisher: pkg.author?.name || 'GYTech',
    license: pkg.license,
    productVersionMsi: `${version}.0`,
    productLanguage: 1033,
  },
  commit: commit || null,
  sourceDirty: Boolean(status),
  builtAtUtc: new Date().toISOString(),
  toolchain: {
    node: process.version,
    electron: electronVersion,
    electronBuilder: electronBuilderVersion,
    npm: process.env.npm_config_user_agent || null,
    os: process.platform === 'win32' ? 'Windows' : process.platform,
  },
  artifacts,
  signing: {
    verified: signedVerified,
    status: signedVerified ? 'signed-verified' : 'unsigned-or-invalid',
    report: 'SIGNATURE-REPORT.md',
    requiredForStore: true,
  },
  microsoftStore: {
    submissionReady: signedVerified,
    blocker: signedVerified ? null : 'Authenticode code signing: installer and all PE files must be signed by a certificate chaining to a CA in the Microsoft Trusted Root Program.',
  },
  notes: [
    'No artifact is fabricated: all checksums are computed from files built in this repository.',
    'dist/ and release/ are git-ignored build outputs; binaries are not committed.',
    'MSI is the preferred Microsoft Store package; the NSIS Setup EXE is a secondary installer.',
    'Notify-Then-Download update checking opens the GitHub Releases page only; there is no automatic installer.',
  ],
};
fs.writeFileSync(path.join(outDir, 'BUILD-MANIFEST.json'), `${JSON.stringify(manifest, null, 2)}\n`, 'utf8');

console.log(`Staged ${artifacts.length} artifact(s) in ${path.relative(ROOT, outDir)}`);
for (const a of artifacts) console.log(`  ${a.sha256}  ${a.name} (${a.bytes} bytes)`);
console.log(`Signing verified: ${signedVerified}`);
if (!signedVerified) console.log('STATUS: NOT SIGNED — Microsoft Store submission is blocked until trusted signing is applied.');
