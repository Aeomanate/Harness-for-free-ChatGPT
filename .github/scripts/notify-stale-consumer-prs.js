'use strict';

const HARNESS_OWNER = 'Aeomanate';
const HARNESS_REPO = 'Harness-for-free-ChatGPT';
const CHECK_NAME = 'Harness freshness';
const MARKER = 'HARNESS_FRESHNESS_V1';

function targetHarnessPath(path) {
  if (path.startsWith('.ai/tasks/') || path.startsWith('.ai/artefacts/')) return false;
  return /^(\.harness(?:\/|$)|\.github\/harness(?:\/|$)|\.github\/scripts\/|\.github\/instructions\/|\.github\/copilot-instructions\.md$|(?:AGENTS|CLAUDE|GEMINI)\.md$|INDEX\.md$|\.ai\/|tools\/harness\/)/.test(path)
    || /\/(?:AGENTS|CLAUDE|GEMINI)\.md$/.test(path)
    || /\/\.github\/copilot-instructions\.md$/.test(path);
}

async function isTargetHarnessPath(github, owner, repo, path, from, to) {
  if (targetHarnessPath(path)) return true;
  if (!path.startsWith('.github/')) return false;
  if (!path.startsWith('.github/workflows/')) {
    return !/^\.github\/(?:ISSUE_TEMPLATE\/|PULL_REQUEST_TEMPLATE\/|CODEOWNERS$|FUNDING\.yml$|dependabot\.yml$)/i.test(path);
  }
  let readable = false;
  for (const ref of [from, to]) {
    try {
      const file = await github.rest.repos.getContent({ owner, repo, path, ref });
      if (file.data.type === 'file' && file.data.encoding === 'base64') {
        readable = true;
        const content = Buffer.from(file.data.content, 'base64').toString('utf8');
        if (content.includes('Aeomanate/Harness-for-free-ChatGPT/.github/workflows/consumer-ci.yml') || content.includes('Aeomanate/Harness-for-free-ChatGPT/.github/workflows/merge-deleter-reusable.yml')) return true;
      }
    } catch (error) {
      if (error.status !== 404) throw error;
    }
  }
  return !readable;
}

function harnessPath(path) {
  if (path.startsWith('.ai/tasks/') || path.startsWith('.ai/artefacts/')) return false;
  return /^(?:AGENTS\.md|INDEX\.md|README\.md|\.ai\/|\.github\/|tools\/harness\/)/.test(path)
}
function parseMarker(summary) {
  const lines = String(summary || '').split(/\r?\n/);
  if (!lines.includes(MARKER)) return null;
  const values = {};
  for (const line of lines) {
    const match = line.match(/^(TARGET_BASE_SHA|HARNESS_TESTED_SHA|CURRENT_BASE_SHA|CURRENT_HARNESS_SHA)=([0-9a-f]{40})$/);
    if (match) values[match[1]] = match[2];
  }
  if (!values.CURRENT_BASE_SHA || !values.HARNESS_TESTED_SHA || !values.CURRENT_HARNESS_SHA) return null;
  return values;
}
async function comparePaths(github, owner, repo, base, head, predicate) {
  if (base === head) return [];
  const result = await github.rest.repos.compareCommits({ owner, repo, base, head });
  if (result.data.status !== 'ahead' && result.data.status !== 'identical') {
    throw new Error('Comparison is not a forward update (' + result.data.status + ')');
  }
  if (result.data.files === undefined || result.data.files.length >= 300) {
    throw new Error('Comparison file list is unavailable or truncated');
  }
  return result.data.files.flatMap((file) => [file.filename, file.previous_filename].filter(Boolean)).filter(predicate);
}
async function isExactCurrentSyncPr({ github, owner, repo, pr, syncHeadRef, syncBaseRef, currentBaseSha }) {
  if (!syncHeadRef || !syncBaseRef || pr.head.ref !== syncHeadRef || pr.base.ref !== syncBaseRef) return false;
  if (!pr.head.repo || pr.head.repo.full_name !== owner + '/' + repo) return false;
  const source = await github.rest.git.getRef({ owner, repo, ref: 'heads/' + syncHeadRef });
  return source.data.object.sha === pr.head.sha && pr.base.sha === currentBaseSha;
}

async function writeCheck({ github, owner, repo, pr, conclusion, summary, previous }) {
  const output = { title: conclusion === 'success' ? 'Harness context is current' : 'Harness context must be refreshed', summary };
  if (previous) {
    await github.rest.checks.update({
      owner, repo, check_run_id: previous.id, status: 'completed', conclusion,
      completed_at: new Date().toISOString(), output,
    });
  } else {
    await github.rest.checks.create({
      owner, repo, name: CHECK_NAME, head_sha: pr.head.sha,
      status: 'completed', conclusion, completed_at: new Date().toISOString(),
      external_id: 'harness-freshness-pr-' + pr.number, output,
    });
  }
}
async function notifyOnce(github, owner, repo, pr, message, marker) {
  const comments = await github.rest.issues.listComments({ owner, repo, issue_number: pr.number, per_page: 100 });
  if (comments.data.some((comment) => String(comment.body || '').includes(marker))) return;
  await github.rest.issues.createComment({
    owner, repo, issue_number: pr.number,
    body: message + '\n\n' + marker,
  });
}

async function restoreDraftWhenStale(github, owner, repo, pr) {
  if (pr.draft) return;
  const current = await github.rest.pulls.get({ owner, repo, pull_number: pr.number });
  if (current.data.draft) return;
  await github.graphql(
    'mutation($id: ID!) { convertPullRequestToDraft(input: { pullRequestId: $id }) { pullRequest { number isDraft } } }',
    { id: current.data.node_id }
  );
}

async function refreshOne({ github, core, owner, repo, pr, currentHarnessSha, syncHeadRef, syncBaseRef }) {
  const checks = await github.rest.checks.listForRef({ owner, repo, ref: pr.head.sha, per_page: 100 });
  const previous = checks.data.check_runs
    .filter((run) => run.name === CHECK_NAME)
    .sort((a, b) => new Date(b.completed_at || b.started_at) - new Date(a.completed_at || a.started_at))[0];
  const marker = parseMarker(previous?.output?.summary);
  let conclusion = 'success';
  let summary = '';
  let changed = [];
  let currentBaseSha = 'unknown';
  let exactSyncPr = false;
  try {
    const baseRef = await github.rest.git.getRef({ owner, repo, ref: 'heads/' + pr.base.ref });
    currentBaseSha = baseRef.data.object.sha;
    if (!marker) {
      conclusion = 'failure';
      summary = 'No previous Harness freshness evidence exists for this PR. Current consumer base: ' + currentBaseSha + '. Current stable Harness: ' + currentHarnessSha + '. Update the branch from its current base, rerun CI, and reread the generated Harness/consumer work context.';
    } else {
      exactSyncPr = await isExactCurrentSyncPr({ github, owner, repo, pr, syncHeadRef, syncBaseRef, currentBaseSha });
      const targetFiles = exactSyncPr ? [] : await comparePaths(github, owner, repo, marker.CURRENT_BASE_SHA, currentBaseSha, () => true);
      const targetChanges = [];
      for (const path of targetFiles) {
        if (await isTargetHarnessPath(github, owner, repo, path, marker.CURRENT_BASE_SHA, currentBaseSha)) targetChanges.push(path);
      }
      const harnessChanges = await comparePaths(github, HARNESS_OWNER, HARNESS_REPO, marker.CURRENT_HARNESS_SHA, currentHarnessSha, harnessPath);
      changed = [...targetChanges.map((path) => 'consumer: ' + path), ...harnessChanges.map((path) => 'Harness: ' + path)];
      const evidenceBaseSha = changed.length ? marker.CURRENT_BASE_SHA : currentBaseSha;
      const evidenceHarnessSha = changed.length ? marker.CURRENT_HARNESS_SHA : currentHarnessSha;
      const preservedEvidence = [
        MARKER,
        'TARGET_BASE_SHA=' + evidenceBaseSha,
        'HARNESS_TESTED_SHA=' + marker.HARNESS_TESTED_SHA,
        'CURRENT_BASE_SHA=' + evidenceBaseSha,
        'CURRENT_HARNESS_SHA=' + evidenceHarnessSha,
      ].join('\n');
      const currentRevisions = 'Current consumer base: ' + currentBaseSha + '. Current stable Harness: ' + currentHarnessSha + '.';
      const freshnessNote = exactSyncPr
        ? 'Exact current configured synchronization PR: target-base changes are part of the merge candidate; current stable Harness changes remain checked.'
        : 'No Harness-owned changes occurred since the last validated context. Unrelated application changes do not stale this PR.';
      if (changed.length) {
        conclusion = 'failure';
        summary = preservedEvidence + '\n\n' + currentRevisions + '\n\nHarness-owned instructions, scripts or integration changed after this PR was last validated. Update the PR branch from its current base, rerun CI to rebuild the work context, and reread both instruction sets before continuing.\n\nChanged paths:\n' + changed.map((path) => '- ' + path).join('\n');
      } else {
        summary = preservedEvidence + '\n\n' + currentRevisions + '\n\n' + freshnessNote;
      }
    }
  } catch (error) {
    conclusion = 'failure';
    summary = 'Harness freshness comparison failed closed: ' + error.message + '. Current consumer base: ' + currentBaseSha + '. Current stable Harness: ' + currentHarnessSha + '. Refresh the PR branch and rerun CI.';
  }
  await writeCheck({ github, owner, repo, pr, conclusion, summary, previous });
  if (conclusion === 'failure') {
    await restoreDraftWhenStale(github, owner, repo, pr);
    const markerComment = '<!-- harness-freshness:' + pr.number + ':' + pr.head.sha + ':' + currentBaseSha + ':' + (currentHarnessSha || 'unknown') + ' -->';
    await notifyOnce(github, owner, repo, pr,
      'Harness freshness check failed. ' + summary,
      markerComment);
    core.warning('[harness-freshness] PR #' + pr.number + ' requires refresh');
  } else {
    core.info('[harness-freshness] PR #' + pr.number + ' remains current');
  }
}
async function notifyStaleConsumerPrs({ github, context, core, currentHarnessSha, syncHeadRef, syncBaseRef }) {
  if (!/^[0-9a-f]{40}$/.test(currentHarnessSha || '')) throw new Error('Current stable Harness SHA is required');
  const { owner, repo } = context.repo;
  const prs = await github.paginate(github.rest.pulls.list, { owner, repo, state: 'open', per_page: 100 });
  const eligible = prs.filter((pr) => pr.head.repo && pr.head.repo.full_name === owner + '/' + repo && !pr.head.ref.startsWith('automation/harness-pin-update-'));
  core.info('[harness-freshness] inspect ' + eligible.length + ' open consumer PRs');
  for (const pr of eligible) {
    await refreshOne({ github, core, owner, repo, pr, currentHarnessSha, syncHeadRef, syncBaseRef });
  }
}
module.exports = { notifyStaleConsumerPrs, refreshOne, parseMarker, isExactCurrentSyncPr };
