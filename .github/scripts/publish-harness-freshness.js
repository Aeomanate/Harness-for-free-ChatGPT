'use strict';

const STATUS_CONTEXT = 'Harness freshness';
const SHA_PATTERN = /^[0-9a-f]{40}$/;

function validSha(value) {
  return SHA_PATTERN.test(String(value || ''));
}

function formatStatusDescription(state, evidence = {}) {
  const currentBaseSha = evidence.currentBaseSha || evidence.CURRENT_BASE_SHA || evidence.TARGET_BASE_SHA;
  const harnessTestedSha = evidence.harnessTestedSha || evidence.HARNESS_TESTED_SHA;
  const currentHarnessSha = evidence.currentHarnessSha || evidence.CURRENT_HARNESS_SHA;
  const value = (sha) => validSha(sha) ? sha : '-';
  return (state === 'success' ? 'PASS' : 'FAIL')
    + ' b=' + value(currentBaseSha)
    + ' t=' + value(harnessTestedSha)
    + ' c=' + value(currentHarnessSha);
}

function parseStatusDescription(description) {
  const match = String(description || '').match(/^(?:PASS|FAIL) b=([0-9a-f]{40}|-) t=([0-9a-f]{40}|-) c=([0-9a-f]{40}|-)$/);
  if (!match || match.slice(1).some((value) => !validSha(value))) return null;
  return {
    TARGET_BASE_SHA: match[1],
    HARNESS_TESTED_SHA: match[2],
    CURRENT_BASE_SHA: match[1],
    CURRENT_HARNESS_SHA: match[3],
  };
}

function freshnessDecision({ refreshOutcome, currentBaseSha, harnessTestedSha, currentHarnessSha }) {
  const evidence = [
    ['current base SHA', currentBaseSha],
    ['tested Harness SHA', harnessTestedSha],
    ['latest stable Harness release SHA', currentHarnessSha],
  ];
  const missing = evidence
    .filter(([, value]) => !validSha(value))
    .map(([label]) => label);
  const mismatches = [];
  if (validSha(harnessTestedSha) && validSha(currentHarnessSha) && harnessTestedSha !== currentHarnessSha) {
    mismatches.push('tested Harness SHA does not match latest stable Harness release SHA');
  }

  const successful = refreshOutcome === 'success' && missing.length === 0 && mismatches.length === 0;
  let narrative;
  if (successful) {
    narrative = 'Harness and consumer instruction context passed the freshness gate.';
  } else if (refreshOutcome !== 'success') {
    narrative = 'Harness stable-release validation failed. Update the PR branch from its current base, regenerate the work context and reread changed instructions.';
  } else {
    const problems = missing.map((item) => 'missing or invalid ' + item).concat(mismatches);
    narrative = 'Harness stable-release freshness evidence is incomplete or inconsistent: ' + problems.join('; ') + '. This check fails closed; refresh the consumer branch and rerun CI.';
  }

  const fields = ['HARNESS_FRESHNESS_V1'];
  if (validSha(currentBaseSha)) fields.push('TARGET_BASE_SHA=' + currentBaseSha);
  if (validSha(harnessTestedSha)) fields.push('HARNESS_TESTED_SHA=' + harnessTestedSha);
  if (validSha(currentBaseSha)) fields.push('CURRENT_BASE_SHA=' + currentBaseSha);
  if (validSha(currentHarnessSha)) fields.push('CURRENT_HARNESS_SHA=' + currentHarnessSha);

  return {
    state: successful ? 'success' : 'failure',
    conclusion: successful ? 'success' : 'failure',
    description: successful
      ? 'Harness freshness passed; tested revision matches latest stable release.'
      : refreshOutcome !== 'success'
        ? 'Harness stable-release validation failed; refresh the PR branch.'
        : 'Harness stable-release freshness evidence is missing or inconsistent; refresh the PR branch.',
    fields,
    narrative,
  };
}

async function publishHarnessFreshnessStatus({ github, owner, repo, pr, refreshOutcome, currentBaseSha, harnessTestedSha, currentHarnessSha, runId, runAttempt }) {
  if (!pr || !Number.isInteger(pr.number) || !pr.head || !validSha(pr.head.sha)) {
    throw new Error('Cannot publish Harness freshness without an exact PR number and valid head SHA');
  }
  if (!Number.isSafeInteger(runId) || runId <= 0 || !Number.isSafeInteger(runAttempt) || runAttempt <= 0) {
    throw new Error('Cannot link Harness freshness to a workflow run without a valid run ID and attempt');
  }

  const decision = freshnessDecision({ refreshOutcome, currentBaseSha, harnessTestedSha, currentHarnessSha });
  const existing = await github.rest.repos.listCommitStatusesForRef({ owner, repo, ref: pr.head.sha, per_page: 100 });
  const previous = existing.data
    .filter((status) => status.context === STATUS_CONTEXT)
    .sort((a, b) => new Date(b.created_at) - new Date(a.created_at))[0];
  const previousEvidence = parseStatusDescription(previous?.description);
  const currentEvidence = { currentBaseSha, harnessTestedSha, currentHarnessSha };
  const evidence = decision.state === 'success' ? currentEvidence : previousEvidence || {};
  const description = formatStatusDescription(decision.state, evidence);
  const status = await github.rest.repos.createCommitStatus({
    owner,
    repo,
    sha: pr.head.sha,
    state: decision.state,
    target_url: 'https://github.com/' + owner + '/' + repo + '/actions/runs/' + runId + '/attempts/' + runAttempt,
    description,
    context: STATUS_CONTEXT,
  });
  return { ...decision, status: status.data, evidence, description, created: true };
}

module.exports = {
  STATUS_CONTEXT,
  freshnessDecision,
  formatStatusDescription,
  parseStatusDescription,
  publishHarnessFreshnessStatus,
};
