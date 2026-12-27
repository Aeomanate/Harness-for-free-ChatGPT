'use strict';

const CHECK_NAME = 'Harness freshness';
const SHA_PATTERN = /^[0-9a-f]{40}$/;

function freshnessDecision({ refreshOutcome, currentBaseSha, harnessTestedSha, currentHarnessSha }) {
  const missing = [];
  for (const [label, value] of [
    ['current base SHA', currentBaseSha],
    ['tested Harness SHA', harnessTestedSha],
    ['current Harness dev SHA', currentHarnessSha],
  ]) {
    if (!SHA_PATTERN.test(String(value || ''))) missing.push(label);
  }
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
  return {
    conclusion: successful ? 'success' : 'failure',
    fields: successful ? [
      'HARNESS_FRESHNESS_V1',
      'TARGET_BASE_SHA=' + currentBaseSha,
      'HARNESS_TESTED_SHA=' + harnessTestedSha,
      'CURRENT_BASE_SHA=' + currentBaseSha,
      'CURRENT_HARNESS_SHA=' + currentHarnessSha,
    ] : [],
    narrative,
  };
}

async function publishHarnessFreshnessCheck({ github, owner, repo, pr, refreshOutcome, currentBaseSha, harnessTestedSha, currentHarnessSha, runId, runAttempt }) {
  if (!pr || !Number.isInteger(pr.number) || !pr.head || !pr.head.sha) {
    throw new Error('Cannot publish Harness freshness without an exact PR number and head SHA');
  }
  if (!Number.isSafeInteger(runId) || runId <= 0 || !Number.isSafeInteger(runAttempt) || runAttempt <= 0) {
    throw new Error('Cannot publish a unique Harness freshness check without a valid workflow run ID and attempt');
  }
  const checks = await github.rest.checks.listForRef({ owner, repo, ref: pr.head.sha, per_page: 100 });
  const previous = checks.data.check_runs
    .filter((run) => run.name === CHECK_NAME)
    .sort((a, b) => new Date(b.completed_at || b.started_at) - new Date(a.completed_at || a.started_at))[0];
  const marker = (previous && previous.output && previous.output.summary || '')
    .split(/\r?\n/)
    .filter((line) => line === 'HARNESS_FRESHNESS_V1' || /^(TARGET_BASE_SHA|HARNESS_TESTED_SHA|CURRENT_BASE_SHA|CURRENT_HARNESS_SHA)=/.test(line));
  const decision = freshnessDecision({ refreshOutcome, currentBaseSha, harnessTestedSha, currentHarnessSha });
  const fields = decision.conclusion === 'success' ? decision.fields : marker;
  const output = {
    title: decision.conclusion === 'success' ? 'Harness context is current' : 'Harness context must be refreshed',
    summary: fields.concat(['', decision.narrative]).join('\n'),
  };
  const completedAt = new Date();
  const startedAt = new Date(completedAt.getTime() - 1000);
  await github.rest.checks.create({
    owner, repo, status: 'completed', conclusion: decision.conclusion,
    started_at: startedAt.toISOString(), completed_at: completedAt.toISOString(), output,
    name: CHECK_NAME, head_sha: pr.head.sha,
    external_id: 'harness-freshness-pr-' + pr.number + '-run-' + runId + '-attempt-' + runAttempt,
  });
  return { ...decision, output, created: true, updated: false };
}

module.exports = { freshnessDecision, publishHarnessFreshnessCheck };
