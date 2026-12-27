'use strict';

const CHECK_NAME = 'Harness freshness';
function isHarnessPath(path) {
  if (path.startsWith('.ai/tasks/') || path.startsWith('.ai/artefacts/')) return false;
  return /^(?:INDEX\.md|README\.md|\.ai\/|\.github\/|tools\/harness\/)|(?:^|\/)(?:AGENTS|CLAUDE|GEMINI)\.md$/.test(path)
}
function isExactCurrentSyncPr(pr, owner, repo, mainSha, devSha) {
  return pr.head.ref === 'main'
    && pr.base.ref === 'dev'
    && pr.head.repo
    && pr.head.repo.full_name === owner + '/' + repo
    && pr.head.sha === mainSha
    && pr.base.sha === devSha;
}
async function changedHarnessPaths(github, owner, repo, prHead, devSha) {
  if (prHead === devSha) return [];
  const divergence = await github.rest.repos.compareCommits({ owner, repo, base: prHead, head: devSha });
  const mergeBase = divergence.data.merge_base_commit?.sha;
  if (!mergeBase) throw new Error('GitHub did not return a merge base for PR and dev');
  const diff = await github.rest.repos.compareCommits({ owner, repo, base: mergeBase, head: devSha });
  if (diff.data.status !== 'ahead' && diff.data.status !== 'identical') throw new Error('Cannot compare PR divergence with dev: ' + diff.data.status);
  if (!diff.data.files || diff.data.files.length >= 300) throw new Error('Harness dev comparison is unavailable or truncated');
  return diff.data.files.flatMap((file) => [file.filename, file.previous_filename].filter(Boolean)).filter(isHarnessPath);
}
async function writeFreshnessCheck(github, owner, repo, pr, conclusion, summary) {
  const checks = await github.rest.checks.listForRef({ owner, repo, ref: pr.head.sha, per_page: 100 });
  const previous = checks.data.check_runs
    .filter((run) => run.name === CHECK_NAME)
    .sort((a, b) => new Date(b.completed_at || b.started_at) - new Date(a.completed_at || a.started_at))[0];
  const output = {
    title: conclusion === 'success' ? 'Harness branch is current' : 'Harness branch must be refreshed',
    summary,
  };
  if (previous) {
    await github.rest.checks.update({
      owner, repo, check_run_id: previous.id, status: 'completed', conclusion,
      completed_at: new Date().toISOString(), output,
    });
  } else {
    await github.rest.checks.create({
      owner, repo, name: CHECK_NAME, head_sha: pr.head.sha, status: 'completed',
      conclusion, completed_at: new Date().toISOString(),
      external_id: 'harness-freshness-pr-' + pr.number, output,
    });
  }
}
async function publishCurrentHarnessPrCheck({ github, context, core, pr, outcome, currentDevSha }) {
  const { owner, repo } = context.repo;
  const conclusion = outcome === 'success' ? 'success' : 'failure';
  const summary = conclusion === 'success'
    ? 'No Harness-owned changes have landed on dev since this PR diverged. Unrelated development changes do not stale the PR.'
    : 'Harness freshness gate failed. Update this PR branch with current dev, reread changed Harness instructions and rerun CI.';
  await writeFreshnessCheck(github, owner, repo, pr, conclusion,
    summary + '\n\nCurrent dev: ' + currentDevSha);
}


async function notifyStaleHarnessPrs({ github, context, core }) {
  const { owner, repo } = context.repo;
  const [main, dev] = await Promise.all([
    github.rest.git.getRef({ owner, repo, ref: 'heads/main' }),
    github.rest.git.getRef({ owner, repo, ref: 'heads/dev' }),
  ]);
  const mainSha = main.data.object.sha;
  const devSha = dev.data.object.sha;
  const prs = await github.paginate(github.rest.pulls.list, { owner, repo, state: 'open', base: 'dev', per_page: 100 });
  core.info('[harness-freshness] inspect ' + prs.length + ' open PRs targeting dev at ' + devSha);
  for (const pr of prs) {
    if (!pr.head.repo || pr.head.repo.full_name !== owner + '/' + repo) continue;
    if (isExactCurrentSyncPr(pr, owner, repo, mainSha, devSha)) {
      core.info('[harness-freshness] skip exact current main-to-dev synchronization PR #' + pr.number);
      continue;
    }
    let paths = [];
    try {
      paths = await changedHarnessPaths(github, owner, repo, pr.head.sha, devSha);
    } catch (error) {
      paths = ['comparison unavailable: ' + error.message];
    }
    if (!paths.length) continue;
    const summary = 'Harness-owned content changed on dev after this PR diverged. Update the PR branch with current dev, reread the changed Harness instructions and rerun CI before continuing.\n\n' +
      paths.map((path) => '- ' + path).join('\n');
    await writeFreshnessCheck(github, owner, repo, pr, 'failure', summary);
    const marker = '<!-- harness-dev-freshness:' + pr.number + ':' + devSha + ' -->';
    try {
      const comments = await github.rest.issues.listComments({ owner, repo, issue_number: pr.number, per_page: 100 });
      if (!comments.data.some((comment) => String(comment.body || '').includes(marker))) {
        await github.rest.issues.createComment({
          owner, repo, issue_number: pr.number,
          body: 'Harness freshness check failed. ' + summary + '\n\n' + marker,
        });
      }
    } catch (error) {
      const message = String(error?.message || '');
      const status = Number(error?.status || error?.response?.status || 0);
      if (status !== 403 && !/Resource not accessible by integration/i.test(message)) throw error;
      core.warning('[harness-freshness] PR #' + pr.number + ' freshness check was published, but the optional comment was not posted because the token lacks comment permission');
    }
    core.warning('[harness-freshness] PR #' + pr.number + ' requires update for Harness changes');
  }
}
module.exports = { notifyStaleHarnessPrs, publishCurrentHarnessPrCheck, isExactCurrentSyncPr };
