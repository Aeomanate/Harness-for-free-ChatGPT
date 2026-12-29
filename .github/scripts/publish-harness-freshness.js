'use strict';

const STATUS_CONTEXT = 'Harness freshness';
const SHA_PATTERN = /^[0-9a-f]{40}$/;

function freshnessDecision({ refreshOutcome, currentBaseSha, harnessTestedSha, currentHarnessSha }) {
  const evidence = [
    ['current base SHA', currentBaseSha],
    ['tested Harness SHA', harnessTestedSha],
    ['current Harness dev SHA', currentHarnessSha],
  ];
  const missing = evidence
    .filter(([, value]) => !SHA_PATTERN.test(String(value || '')))
    .map(([label]) => label);
  const mismatches = [];
  if (SHA_PATTERN.test(String(harnessTestedSha || ''))
      && SHA_PATTERN.test(String(currentHarnessSha || ''))
      && harnessTestedSha !== currentHarnessSha) {
    mismatches.push('tested Harness SHA does not match current Harness dev SHA');
  }

  const successful = refreshOutcome === 'success' && missing.length === 0 && mismatches.length === 0;
  let narrative;
  if (successful) {
    narrative = 'Harness and consumer instruction context passed the freshness gate.';
  } else if (refreshOutcome !== 'success') {
    narrative = 'Harness refresh or freshness validation failed. Update the PR branch from its current base, regenerate the work context and reread changed instructions.';
  } else {
    const problems = missing.map((item) => 'missing or invalid ' + item).concat(mismatches);
    narrative = 'Harness freshness evidence is incomplete or inconsistent: ' + problems.join('; ') + '. This check fails closed; refresh the consumer branch and rerun CI.';
  }

  const fields = ['HARNESS_FRESHNESS_V1'];
  if (SHA_PATTERN.test(String(currentBaseSha || ''))) fields.push('TARGET_BASE_SHA=' + currentBaseSha);
  if (SHA_PATTERN.test(String(harnessTestedSha || ''))) fields.push('HARNESS_TESTED_SHA=' + harnessTestedSha);
  if (SHA_PATTERN.test(String(currentBaseSha || ''))) fields.push('CURRENT_BASE_SHA=' + currentBaseSha);
  if (SHA_PATTERN.test(String(currentHarnessSha || ''))) fields.push('CURRENT_HARNESS_SHA=' + currentHarnessSha);

  return {
    state: successful ? 'success' : 'failure',
    conclusion: successful ? 'success' : 'failure',
    description: successful
      ? 'Harness freshness passed; tested revision matches current dev.'
      : refreshOutcome !== 'success'
        ? 'Harness refresh or freshness validation failed; refresh the PR branch.'
        : 'Harness freshness evidence is missing or inconsistent; refresh the PR branch.',
    fields,
    narrative,
  };
}

async function publishHarnessFreshnessStatus({ github, owner, repo, pr, refreshOutcome, currentBaseSha, harnessTestedSha, currentHarnessSha, runId, runAttempt }) {
  if (!pr || !Number.isInteger(pr.number) || !pr.head || !SHA_PATTERN.test(String(pr.head.sha || ''))) {
    throw new Error('Cannot publish Harness freshness without an exact PR number and valid head SHA');
  }
  if (!Number.isSafeInteger(runId) || runId <= 0 || !Number.isSafeInteger(runAttempt) || runAttempt <= 0) {
    throw new Error('Cannot link Harness freshness to a workflow run without a valid run ID and attempt');
  }

  const decision = freshnessDecision({ refreshOutcome, currentBaseSha, harnessTestedSha, currentHarnessSha });
  const status = await github.rest.repos.createCommitStatus({
    owner,
    repo,
    sha: pr.head.sha,
    state: decision.state,
    target_url: 'https://github.com/' + owner + '/' + repo + '/actions/runs/' + runId + '/attempts/' + runAttempt,
    description: decision.description,
    context: STATUS_CONTEXT,
  });
  return { ...decision, status: status.data, created: true };
}

module.exports = { STATUS_CONTEXT, freshnessDecision, publishHarnessFreshnessStatus };
