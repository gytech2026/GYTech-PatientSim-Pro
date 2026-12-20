/*
 * Pure signing-evidence policy for GitHub-distributed MSI/NSIS artifacts.
 * Used by scripts/stage-microsoft-store.mjs and regression tests. All conditions
 * are mandatory; timestamped never substitutes for signerValidAtTimestamp.
 */
export function isValidSha256(value) {
  return typeof value === 'string' && /^[0-9a-f]{64}$/i.test(value);
}

export function entrySatisfiesPolicy(entry) {
  return Boolean(entry
    && entry.exists === true
    && entry.status === 'Valid'
    && entry.signToolVerified === true
    && entry.signToolExitCode === 0
    && isValidSha256(entry.sha256)
    && entry.timestamped === true
    && entry.codeSigningEku === true
    && entry.signerValidAtTimestamp === true);
}

/**
 * @param {{signature: any, version: string, artifacts?: Array<{name:string,type:string,sha256:string}>|null}} input
 * @returns {{valid:boolean, errors:string[]}}
 */
export function evaluateSigningEvidence({ signature, version, artifacts = null }) {
  const errors = [];
  if (!signature || typeof signature !== 'object') {
    return { valid: false, errors: ['SIGNATURE-REPORT.json is missing or could not be parsed.'] };
  }
  if (signature.version !== version) errors.push('Signature report version does not match package version.');
  const summary = signature.summary || {};
  if (!(Number(summary.total) > 0)) errors.push('Signature report has no checked files (summary.total must be > 0).');
  if (!Array.isArray(signature.entries)) errors.push('Signature report entries array is missing.');
  const entries = Array.isArray(signature.entries) ? signature.entries : [];
  if (summary.total !== entries.length) errors.push('Signature summary.total does not match entries length.');
  if (summary.allValid !== true) errors.push('Signature summary.allValid is not true.');
  if (summary.allTimestamped !== true) errors.push('Signature summary.allTimestamped is not true.');
  if (summary.allCodeSigningEku !== true) errors.push('Signature summary.allCodeSigningEku is not true.');
  if (summary.allSignersValidAtTimestamp !== true) errors.push('Signature summary.allSignersValidAtTimestamp is not true.');
  if (!(Number(summary.valid) === entries.length) || entries.length === 0) errors.push('Signature valid count does not equal total entries.');
  if (entries.some((entry) => !entrySatisfiesPolicy(entry))) errors.push('At least one signature report entry fails a mandatory policy condition.');

  if (artifacts) {
    for (const artifact of artifacts.filter((a) => a.type === 'msi' || a.type === 'nsis')) {
      const expectedPath = `release/${artifact.name}`;
      const entry = entries.find((e) => e.path === expectedPath);
      if (!entry) {
        errors.push(`Signature evidence is missing the entry for required artifact ${artifact.name}.`);
        continue;
      }
      if (!isValidSha256(artifact.sha256)) errors.push(`Artifact hash is malformed for ${artifact.name}.`);
      if (entry.sha256 !== artifact.sha256) errors.push(`Signature evidence SHA-256 does not exactly match built artifact ${artifact.name}.`);
      if (!entrySatisfiesPolicy(entry)) errors.push(`Signature evidence for ${artifact.name} does not satisfy all mandatory conditions.`);
    }
  }
  return { valid: errors.length === 0, errors };
}
