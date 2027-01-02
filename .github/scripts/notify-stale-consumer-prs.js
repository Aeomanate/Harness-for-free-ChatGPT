'use strict';

const {
  STATUS_CONTEXT,
  formatStatusDescription,
  parseStatusDescription,
} = require('./publish-harness-freshness');
const CHECK_NAME = STATUS_CONTEXT;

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

function parseMarker(description) {
  return parseStatusDescription(description);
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

async function writeStatus({ github, owner, repo, pr, state, evidence, targetUrl }) {
  return github.rest.repos.createCommitStatus({
    owner,
    repo,
    sha: pr.head.sha,
    state,
    target_url: targetUrl,
    description: formatStatusDescription(state, evidence),
    context: CHECK_NAME,
  });
}

async function notifyOnce(github, core, owner, repo, pr, message, marker) {
  try {
    const comments = await github.rest.issues.listComments({ owner, repo, issue_number: pr.number, per_page: 100 });
    if (comments.data.some((comment) => String(comment.body || '').includes(marker))) return;
    await github.rest.issues.createComment({
      owner, repo, issue_number: pr.number,
      body: message + '\n\n' + marker,
    });
  } catch (error) {
    const message = String(error?.message || '');
    const status = Number(error?.status || error?.response?.status || 0);
    if (status !== 403 && !/Resource not accessible by integration/i.test(message)) throw error;
    core.warning('[harness-freshness] PR #' + pr.number + ' freshness status was published, but the optional comment was not posted because the token lacks comment permission');
  }
}

async function refreshOne({ github, core, owner, repo, pr, currentHarnessSha, currentHarnessVersion, syncHeadRef, syncBaseRef, targetUrl }) {
  const statuses = await github.rest.repos.listCommitStatusesForRef({ owner, repo, ref: pr.head.sha, per_page: 100 });
  const previous = statuses.data
    .filter((status) => status.context === CHECK_NAME)
    .sort((a, b) => new Date(b.created_at) - new Date(a.created_at))[0];
  const marker = parseMarker(previous?.description);
  let conclusion = 'success';
  let summary = '';
  let changed = [];
  let currentBaseSha = 'unknown';
  let exactSyncPr = false;
  let evidence = marker || {};
  try {
    const baseRef = await github.rest.git.getRef({ owner, repo, ref: 'heads/' + pr.base.ref });
    currentBaseSha = baseRef.data.object.sha;
    if (!marker) {
      conclusion = 'failure';
      evidence = { currentBaseSha, harnessTestedSha: null, currentHarnessSha: null };
      summary = 'No previous Harness freshness evidence exists for this PR. Current consumer base: ' + currentBaseSha + '. Latest stable Harness release: ' + (currentHarnessVersion || 'unknown') + ' (' + currentHarnessSha + '). Update the branch from its current base, rerun CI, and reread the generated Harness/consumer work context.';
    } else {
      exactSyncPr = await isExactCurrentSyncPr({ github, owner, repo, pr, syncHeadRef, syncBaseRef, currentBaseSha });
      const targetFiles = exactSyncPr ? [] : await comparePaths(github, owner, repo, marker.CURRENT_BASE_SHA, currentBaseSha, () => true);
      const targetChanges = [];
      for (const path of targetFiles) {
        if (await isTargetHarnessPath(github, owner, repo, path, marker.CURRENT_BASE_SHA, currentBaseSha)) targetChanges.push(path);
      }
      const harnessChanges = marker.CURRENT_HARNESS_SHA === currentHarnessSha
        ? []
        : ['Stable Harness release commit advanced from ' + marker.CURRENT_HARNESS_SHA + ' to ' + currentHarnessSha];
      changed = [...targetChanges.map((path) => 'consumer: ' + path), ...harnessChanges.map((path) => 'Harness: ' + path)];
      const evidenceBaseSha = changed.length ? marker.CURRENT_BASE_SHA : currentBaseSha;
      const evidenceHarnessSha = changed.length ? marker.CURRENT_HARNESS_SHA : currentHarnessSha;
      evidence = {
        currentBaseSha: evidenceBaseSha,
        harnessTestedSha: marker.HARNESS_TESTED_SHA,
        currentHarnessSha: evidenceHarnessSha,
      };
      const currentRevisions = 'Current consumer base: ' + currentBaseSha + '. Latest stable Harness release: ' + (currentHarnessVersion || 'unknown') + ' (' + currentHarnessSha + ').';
      const freshnessNote = exactSyncPr
        ? 'Exact current configured synchronization PR: target-base changes are part of the merge candidate; latest stable Harness release remains checked.'
        : 'No Harness-owned changes occurred since the last validated context. Unrelated application changes do not stale this PR.';
      if (changed.length) {
        conclusion = 'failure';
        summary = currentRevisions + '\n\nHarness-owned instructions, scripts or integration changed after this PR was last validated. Update the PR branch from its current base, rerun CI to rebuild the work context, and reread both instruction sets before continuing.\n\nChanged paths:\n' + changed.map((path) => '- ' + path).join('\n');
      } else {
        summary = currentRevisions + '\n\n' + freshnessNote;
      }
    }
  } catch (error) {
    conclusion = 'failure';
    summary = 'Harness freshness comparison failed closed: ' + error.message + '. Current consumer base: ' + currentBaseSha + '. Latest stable Harness release: ' + (currentHarnessVersion || 'unknown') + ' (' + currentHarnessSha + '). Refresh the PR branch and rerun CI.';
  }
  const latestStatuses = await github.rest.repos.listCommitStatusesForRef({ owner, repo, ref: pr.head.sha, per_page: 100 });
  const latest = latestStatuses.data
    .filter((status) => status.context === CHECK_NAME)
    .sort((a, b) => new Date(b.created_at) - new Date(a.created_at))[0];
  if ((previous?.id || null) !== (latest?.id || null)) {
    core.info('[harness-freshness] PR #' + pr.number + ' received a newer freshness status during the scan; skip stale scan publication');
    return;
  }
  await writeStatus({ github, owner, repo, pr, state: conclusion, evidence, targetUrl });
  if (conclusion === 'failure') {
    const markerComment = '<!-- harness-freshness:' + pr.number + ':' + pr.head.sha + ':' + currentBaseSha + ':' + (currentHarnessSha || 'unknown') + ' -->';
    await notifyOnce(github, core, owner, repo, pr,
      'Harness freshness status failed. ' + summary,
      markerComment);
    core.warning('[harness-freshness] PR #' + pr.number + ' requires refresh');
  } else {
    core.info('[harness-freshness] PR #' + pr.number + ' remains current');
  }
}

async function notifyStaleConsumerPrs({ github, context, core, currentHarnessSha, currentHarnessVersion, policyActive, syncHeadRef, syncBaseRef }) {
  if (!/^[0-9a-f]{40}$/.test(currentHarnessSha || '')) throw new Error('Latest stable Harness release SHA is required');
  if (!/^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.0$/.test(currentHarnessVersion || '')) throw new Error('Latest stable Harness release version is required');
  if (typeof policyActive !== 'boolean') throw new Error('Stable consumer policy activation state is required');
  if (!policyActive) {
    core.info('[harness-freshness] latest stable Harness release ' + currentHarnessVersion + ' predates the consumer stable-pin policy; existing consumer PRs remain on their pinned workflow');
    return { scanned: 0, policyActive: false };
  }
  const { owner, repo } = context.repo;
  const targetUrl = context.runId
    ? 'https://github.com/' + owner + '/' + repo + '/actions/runs/' + context.runId + '/attempts/' + (context.runAttempt || 1)
    : undefined;
  const prs = await github.paginate(github.rest.pulls.list, { owner, repo, state: 'open', per_page: 100 });
  const eligible = prs.filter((pr) => pr.head.repo && pr.head.repo.full_name === owner + '/' + repo);
  core.info('[harness-freshness] inspect ' + eligible.length + ' open consumer PRs');
  for (const pr of eligible) {
    await refreshOne({ github, core, owner, repo, pr, currentHarnessSha, currentHarnessVersion, syncHeadRef, syncBaseRef, targetUrl });
  }
  return { scanned: eligible.length, policyActive: true };
}

module.exports = { notifyStaleConsumerPrs, refreshOne, parseMarker, isExactCurrentSyncPr };
