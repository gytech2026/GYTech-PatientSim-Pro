/*
 * GYTech PatientSim Pro
 * Copyright © 2026 GYTech. All Rights Reserved.
 *
 * Complete dependency security audit for Windows desktop + browser project.
 * - Runs full `npm audit --json` and production `npm audit --omit=dev --json`.
 * - Classifies every advisory (production app, Electron runtime, Electron
 *   packaging/build tooling, development/test, transitive).
 * - Evaluates the shipped Electron runtime against the official Electron
 *   release schedule and the pinned runtime policy.
 * - Fails on unresolved critical/high advisories (full tree) or critical/high
 *   production findings, unless a valid, time-limited, explicitly approved
 *   exception exists in security/dependency-audit-exceptions.json.
 * - Any Electron advisory (any severity) fails unless excepted.
 * - Writes machine-readable + human-readable evidence; no `|| true`.
 *
 * Usage: node scripts/dependency-security-audit.mjs
 */
import { execFileSync, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';

const ROOT = process.cwd();
const OUT_DIR = path.join(ROOT, 'reports', 'remediation');
fs.mkdirSync(OUT_DIR, { recursive: true });

const pkg = JSON.parse(fs.readFileSync(path.join(ROOT, 'package.json'), 'utf8'));
const lock = JSON.parse(fs.readFileSync(path.join(ROOT, 'package-lock.json'), 'utf8'));
const installedElectron = lock.packages?.['node_modules/electron']?.version || null;
const runtimePolicy = JSON.parse(fs.readFileSync(path.join(ROOT, 'security', 'electron-runtime-policy.json'), 'utf8'));
const exceptionsDoc = JSON.parse(fs.readFileSync(path.join(ROOT, 'security', 'dependency-audit-exceptions.json'), 'utf8'));
const exceptions = Array.isArray(exceptionsDoc.exceptions) ? exceptionsDoc.exceptions : [];

function npmAudit(args) {
  const npmExecPath = process.env.npm_execpath;
  const result = npmExecPath
    ? spawnSync(process.execPath, [npmExecPath, 'audit', ...args, '--json'], { cwd: ROOT, encoding: 'utf8', maxBuffer: 64 * 1024 * 1024 })
    : spawnSync(process.platform === 'win32' ? 'npm audit' : 'npm', process.platform === 'win32' ? args.concat('--json') : ['audit', ...args, '--json'], {
      cwd: ROOT, encoding: 'utf8', maxBuffer: 64 * 1024 * 1024, shell: process.platform === 'win32',
    });
  let json = null;
  try {
    json = JSON.parse((result.stdout || '').replace(/^\uFEFF/, ''));
  } catch {
    json = null;
  }
  return {
    command: `npm audit ${[...args, '--json'].join(' ')}`.trim(),
    exitCode: result.status,
    parsed: json,
    stderrTail: (result.stderr || '').split(/\r?\n/).filter(Boolean).slice(-3).join(' | '),
  };
}

const full = npmAudit([]);
const production = npmAudit(['--omit=dev']);
if (!full.parsed || !production.parsed) {
  console.error('Could not parse npm audit JSON output.');
  console.error(`full: exit=${full.exitCode} stderr=${full.stderrTail}`);
  console.error(`production: exit=${production.exitCode} stderr=${production.stderrTail}`);
  process.exit(1);
}

const packagingNames = new Set([
  'electron-builder', 'app-builder-lib', '@electron/asar', '@electron/universal', '@electron/rebuild',
  'dmg-builder', 'electron-builder-squirrel-windows', 'electron-winstaller', 'tar', 'glob', 'minimatch',
  'semver', 'rimraf', 'temp', 'cross-spawn', 'builder-util', 'builder-util-runtime', '@malept/cross-spawn-promise',
  'node-gyp', '7zip-bin', 'app-builder-bin', 'ejs', 'fs-extra', 'json5', 'lazy-val', 'read-config-file', 'yargs',
]);
const directDev = new Set(Object.keys(pkg.devDependencies || {}));
const directRuntime = new Set(Object.keys(pkg.dependencies || {}));

function classify(name, info) {
  if (name === 'electron') return 'electron-runtime';
  if (directRuntime.has(name)) return 'production-application';
  if (name === 'electron-builder' || packagingNames.has(name) || (directDev.has(name) && name !== 'electron')) {
    return 'electron-packaging-build-tooling';
  }
  return 'development-test-transitive';
}

function advisoryList(info) {
  return (info.via || []).map((via) => {
    if (typeof via === 'string') return { title: via, severity: null, url: null, range: null, ghsa: null };
    const url = typeof via.url === 'string' ? via.url : null;
    const ghsaMatch = url?.match(/GHSA-[a-z0-9-]+/i);
    return { title: via.title || null, severity: via.severity || null, url, range: via.range || null, ghsa: ghsaMatch ? ghsaMatch[0] : null };
  });
}

const classifications = [];
for (const [name, info] of Object.entries(full.parsed.vulnerabilities || {})) {
  classifications.push({
    package: name,
    installedVersion: info.version || lock.packages?.[`node_modules/${name}`]?.version || null,
    severity: info.severity,
    direct: Boolean(info.isDirect),
    transitive: !info.isDirect,
    category: classify(name, info),
    range: info.range || null,
    fixAvailable: info.fixAvailable,
    advisories: advisoryList(info),
  });
}
const order = { critical: 0, high: 1, moderate: 2, low: 3, info: 4 };
classifications.sort((a, b) => (order[a.severity] ?? 9) - (order[b.severity] ?? 9) || a.package.localeCompare(b.package));

const today = new Date().toISOString().slice(0, 10);
function validExceptionFor(vuln) {
  return exceptions.find((ex) => {
    if (!ex || ex.package !== vuln.package) return false;
    if (ex.installedVersion && ex.installedVersion !== vuln.installedVersion) return false;
    if (ex.severity !== vuln.severity) return false;
    if (!ex.expiresAt || ex.expiresAt < today) return false;
    if (!ex.reviewer || /pending|tbd|todo/i.test(ex.reviewer)) return false;
    if (!ex.reason || !ex.mitigation || !ex.approvedAt) return false;
    if (ex.affectsDistributedApplication === undefined) return false;
    const ids = new Set((vuln.advisories || []).map((a) => a.ghsa).filter(Boolean));
    const titles = new Set((vuln.advisories || []).map((a) => a.title).filter(Boolean));
    return (Array.isArray(ex.advisoryIds) && ex.advisoryIds.some((id) => ids.has(id) || titles.has(id))) ||
      (Array.isArray(ex.ghsaIds) && ex.ghsaIds.some((id) => ids.has(id)));
  });
}

const unresolved = [];
const excepted = [];
for (const v of classifications) {
  const gated = ['critical', 'high'].includes(v.severity) || v.category === 'electron-runtime';
  if (!gated) continue;
  const match = validExceptionFor(v);
  if (match) excepted.push({ package: v.package, severity: v.severity, exception: match });
  else unresolved.push({ package: v.package, severity: v.severity, category: v.category, direct: v.direct, advisories: v.advisories.map((a) => a.ghsa || a.title) });
}

const prodCounts = production.parsed.metadata?.vulnerabilities || {};
const fullCounts = full.parsed.metadata?.vulnerabilities || {};

// Electron runtime support check against the official schedule (live if reachable).
let scheduleCheck = { fetched: false, url: runtimePolicy.scheduleSource, error: null, entry: null, supportedStableMajorLines: [], latestStableMajor: null };
try {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 12000);
  const response = await fetch(runtimePolicy.scheduleSource, { signal: controller.signal, headers: { 'User-Agent': 'GYTech-PatientSimPro-dependency-audit' } });
  clearTimeout(timer);
  if (!response.ok) throw new Error(`HTTP ${response.status}`);
  const schedule = await response.json();
  const stable = (Array.isArray(schedule) ? schedule : []).filter((r) => r.status === 'stable' && r.eolDate && new Date(r.eolDate) > new Date());
  const major = String(installedElectron || '').split('.')[0];
  const entry = (Array.isArray(schedule) ? schedule : []).find((r) => String(r.version || '').split('.')[0] === major) || null;
  scheduleCheck = {
    fetched: true,
    url: runtimePolicy.scheduleSource,
    error: null,
    entry,
    supportedStableMajorLines: stable.map((r) => String(r.version).split('.')[0]),
    latestStableMajor: stable.length
      ? stable.map((r) => String(r.version).split('.')[0]).sort((a, b) => Number(b) - Number(a))[0]
      : null,
  };
} catch (error) {
  scheduleCheck.error = String(error.message || error);
}

const electronMajor = String(installedElectron || '').split('.')[0];
const runtimeChecks = [];
runtimeChecks.push({ check: 'Pinned policy matches installed Electron', pass: installedElectron === runtimePolicy.electronVersion, detail: `installed=${installedElectron}; policy=${runtimePolicy.electronVersion}` });
runtimeChecks.push({ check: 'Policy marks runtime stable and not EOL', pass: runtimePolicy.supportStatus === 'stable' && new Date(runtimePolicy.eolDate) > new Date(), detail: `status=${runtimePolicy.supportStatus}; eol=${runtimePolicy.eolDate}` });
if (scheduleCheck.fetched) {
  runtimeChecks.push({ check: 'Official Electron schedule lists installed major as supported stable', pass: scheduleCheck.supportedStableMajorLines.includes(electronMajor), detail: `installedMajor=${electronMajor}; supportedStable=${scheduleCheck.supportedStableMajorLines.join(',')}; latestStableMajor=${scheduleCheck.latestStableMajor}` });
  if (scheduleCheck.entry) {
    runtimeChecks.push({ check: 'Installed major EOL is in the future', pass: new Date(scheduleCheck.entry.eolDate) > new Date(), detail: `eolDate=${scheduleCheck.entry.eolDate}` });
  }
} else {
  runtimeChecks.push({ check: 'Official Electron schedule reachable', pass: false, detail: `fetch failed: ${scheduleCheck.error}` });
}
const electronAuditFindings = classifications.filter((v) => v.category === 'electron-runtime');
runtimeChecks.push({ check: 'npm audit reports no Electron advisories', pass: electronAuditFindings.length === 0, detail: electronAuditFindings.length ? electronAuditFindings.map((v) => `${v.package}@${v.installedVersion} ${v.severity}`).join('; ') : 'no electron entries in npm audit vulnerabilities' });

const runtimePass = runtimeChecks.every((c) => c.pass);
const prodGatePass = Number(prodCounts.critical || 0) === 0 && Number(prodCounts.high || 0) === 0;
const gatePass = unresolved.length === 0 && prodGatePass && runtimePass;

const report = {
  schema: 'gytech-dependency-security-audit.v1',
  generatedAt: new Date().toISOString(),
  repository: 'gytech2026/GYTech-PatientSim-Pro',
  commit: (() => { try { return execFileSync('git', ['rev-parse', 'HEAD'], { encoding: 'utf8' }).trim(); } catch { return null; } })(),
  versions: {
    electron: installedElectron,
    electronBuilder: lock.packages?.['node_modules/electron-builder']?.version || null,
    node: process.version,
    npm: process.env.npm_config_user_agent || null,
  },
  commands: { full: full.command, production: production.command },
  audit: {
    full: { counts: fullCounts, exitCode: full.exitCode },
    production: { counts: prodCounts, exitCode: production.exitCode, note: 'All direct dependencies are devDependencies; Electron is bundled at runtime despite --omit=dev reporting 0, so runtime status is evaluated separately below.' },
  },
  vulnerabilityClassification: classifications,
  runtime: {
    installedVersion: installedElectron,
    policy: runtimePolicy,
    scheduleCheck,
    checks: runtimeChecks,
    pass: runtimePass,
  },
  exceptions: { configured: exceptions.length, applied: excepted },
  unresolvedGateFindings: unresolved,
  gates: {
    criticalHighFullTreeResolved: unresolved.length === 0,
    criticalHighProductionResolved: prodGatePass,
    electronRuntimeSupported: runtimePass,
    overall: gatePass ? 'PASS' : 'FAIL',
  },
  notes: [
    'Gate fails on unresolved critical/high advisories anywhere in the complete tree, on any critical/high production finding, and on any Electron advisory or unsupported Electron runtime.',
    'Moderate low/info findings are reported for review but do not fail the critical/high gate.',
    'Exceptions are allowed only from security/dependency-audit-exceptions.json with package, version, advisory id, severity, distributed-applicability, reason, mitigation, reviewer, approval date and future expiry.',
  ],
};

const md = [];
md.push('# Dependency Security Audit — GYTech PatientSim Pro v' + pkg.version);
md.push('');
md.push(`**Generated:** ${report.generatedAt}  `);
md.push(`**Commit:** \`${report.commit || 'unknown'}\`  `);
md.push(`**Gate result:** **${gatePass ? 'PASS' : 'FAIL'}**`);
md.push('');
md.push('This report is generated by `scripts/dependency-security-audit.mjs` from live `npm audit` and the official Electron release schedule. It does not replace a vulnerability-management program or Microsoft Store certification.');
md.push('');
md.push('## 1. Audit summary');
md.push('');
md.push('| Scope | Critical | High | Moderate | Low | Info | Total |');
md.push('|---|---:|---:|---:|---:|---:|---:|');
md.push(`| Complete tree (\`npm audit\`) | ${fullCounts.critical || 0} | ${fullCounts.high || 0} | ${fullCounts.moderate || 0} | ${fullCounts.low || 0} | ${fullCounts.info || 0} | ${fullCounts.total || 0} |`);
md.push(`| Production filter (\`npm audit --omit=dev\`) | ${prodCounts.critical || 0} | ${prodCounts.high || 0} | ${prodCounts.moderate || 0} | ${prodCounts.low || 0} | ${prodCounts.info || 0} | ${prodCounts.total || 0} |`);
md.push('');
md.push('> Caveat: all direct dependencies are declared as `devDependencies`, so `--omit=dev` reports 0 even though Electron is bundled into the desktop runtime. Electron is therefore evaluated explicitly below.');
md.push('');
md.push('## 2. Electron runtime review');
md.push('');
md.push(`- Installed: **Electron ${installedElectron}** (${runtimePolicy.chromiumVersion ? `Chromium ${runtimePolicy.chromiumVersion}, bundled Node ${runtimePolicy.bundledNode}` : 'see policy'}).`);
md.push(`- Official schedule fetched: **${scheduleCheck.fetched ? 'yes' : 'no'}**${scheduleCheck.error ? ` (${scheduleCheck.error})` : ''}`);
if (scheduleCheck.entry) md.push(`- Schedule entry: version ${scheduleCheck.entry.version}, status ${scheduleCheck.entry.status}, EOL ${scheduleCheck.entry.eolDate}; supported stable major lines: ${scheduleCheck.supportedStableMajorLines.join(', ')}.`);
md.push('');
md.push('| Runtime check | Result | Detail |');
md.push('|---|---|---|');
for (const c of runtimeChecks) md.push(`| ${c.check} | ${c.pass ? 'PASS' : 'FAIL'} | ${String(c.detail).replace(/\|/g, '/')} |`);
md.push('');
md.push('## 3. Advisory classification');
md.push('');
if (!classifications.length) md.push('No advisories reported by npm audit.');
else {
  md.push('| Package | Installed | Severity | Direct/transitive | Category | Advisory ids |');
  md.push('|---|---|---|---|---|---|');
  for (const v of classifications) {
    const ids = v.advisories.map((a) => a.ghsa || a.title).filter(Boolean).join('; ');
    md.push(`| ${v.package} | ${v.installedVersion || ''} | ${v.severity} | ${v.direct ? 'direct' : 'transitive'} | ${v.category} | ${(ids || 'see npm audit').replace(/\|/g, '/')} |`);
  }
}
md.push('');
md.push('Categories: `production-application` (runtime dependencies), `electron-runtime` (bundled Electron), `electron-packaging-build-tooling` (electron-builder/NSIS/MSI/signing/build tools — not shipped in the app), `development-test-transitive` (tests/lint/other dev tooling).');
md.push('');
md.push('## 4. Gate evaluation');
md.push('');
md.push('| Gate | Result |');
md.push('|---|---|');
md.push(`| Unresolved critical/high in complete tree | ${unresolved.length === 0 ? 'PASS — none' : `FAIL — ${unresolved.length} unresolved`} |`);
md.push(`| Critical/high in production filter | ${prodGatePass ? 'PASS — none' : 'FAIL'} |`);
md.push(`| Electron runtime supported and free of audit advisories | ${runtimePass ? 'PASS' : 'FAIL'} |`);
md.push(`| Explicit time-limited exceptions applied | ${excepted.length} |`);
md.push(`| **Overall** | **${gatePass ? 'PASS' : 'FAIL'}** |`);
md.push('');
if (unresolved.length) {
  md.push('### Unresolved gate findings');
  for (const u of unresolved) md.push(`- **${u.package}** (${u.severity}, ${u.category}${u.direct ? ', direct' : ', transitive'}): ${u.advisories.join('; ')}`);
  md.push('');
}
if (excepted.length) {
  md.push('### Applied exceptions (must be explicit, reviewer-approved and time-limited)');
  for (const e of excepted) md.push(`- ${e.package} (${e.severity}) — reviewer ${e.exception.reviewer}; expires ${e.exception.expiresAt}; affectsDistributedApplication=${e.exception.affectsDistributedApplication}`);
  md.push('');
} else {
  md.push('No exceptions are applied. `security/dependency-audit-exceptions.json` is empty.');
  md.push('');
}
md.push('## 5. Raw command evidence');
md.push('');
md.push('```text');
md.push(`${full.command}  => exit ${full.exitCode}; ${JSON.stringify(fullCounts)}`);
md.push(`${production.command}  => exit ${production.exitCode}; ${JSON.stringify(prodCounts)}`);
md.push('```');
md.push('');
md.push('Moderate/low/info findings remain visible in the JSON report and are not silently suppressed; only critical/high and Electron runtime gates fail this script.');
md.push('');

fs.writeFileSync(path.join(OUT_DIR, 'DEPENDENCY_SECURITY_AUDIT.json'), JSON.stringify(report, null, 2) + '\n', 'utf8');
fs.writeFileSync(path.join(OUT_DIR, 'DEPENDENCY_SECURITY_AUDIT.md'), md.join('\n') + '\n', 'utf8');

console.log(`Dependency audit gate: ${gatePass ? 'PASS' : 'FAIL'}`);
console.log(`Full audit: ${JSON.stringify(fullCounts)}`);
console.log(`Production audit: ${JSON.stringify(prodCounts)}`);
console.log(`Electron ${installedElectron} runtime checks: ${runtimePass ? 'PASS' : 'FAIL'}`);
console.log(`Unresolved critical/high: ${unresolved.length}; exceptions applied: ${excepted.length}`);
if (!gatePass) {
  for (const u of unresolved) console.error(`  UNRESOLVED ${u.severity}: ${u.package} (${u.category}) ${u.advisories.join(', ')}`);
  for (const c of runtimeChecks.filter((x) => !x.pass)) console.error(`  RUNTIME: ${c.check} — ${c.detail}`);
  process.exit(1);
}
