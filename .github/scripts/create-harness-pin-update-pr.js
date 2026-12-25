'use strict';

function hasDevPushTrigger(source) {
  const normalizedSource = source.replace(/\r\n/g, '\n');
  const push = normalizedSource.match(/^ {2}push:[ \t]*\n((?:^ {4,}.*\n?)*)/m);
  if (!push) return false;
  const config = push[1];
  const ignoredInline = config.match(/^ {4}branches-ignore:[ \t]*(.*)$/m);
  const ignoredBlock = config.match(/^ {4}branches-ignore:[ \t]*\n((?:^ {6}.*\n?)*)/m);
  const ignored = [ignoredInline ? ignoredInline[1] : '', ignoredBlock ? ignoredBlock[1] : ''].join('\n');
  if (/\bdev\b/.test(ignored)) return false;
  const branchesInline = config.match(/^ {4}branches:[ \t]*(.*)$/m);
  if (!branchesInline) return true;
  const branchesBlock = config.match(/^ {4}branches:[ \t]*\n((?:^ {6}.*\n?)*)/m);
  const branchSpec = [branchesInline[1], branchesBlock ? branchesBlock[1] : ''].join('\n');
  const excludesDev = /!\s*['"]?dev(?:\/\*\*)?['"]?(?:\s|,|$)/m.test(branchSpec);
  if (excludesDev) return false;
  return /(?:^|[\s,['])dev(?:['"]?\s*(?:,|\]|$)|\/\*\*)/m.test(branchSpec)
    || /^\s*-\s*['"]?\*\*?['"]?\s*$/m.test(branchSpec)
    || /\[\s*['"]?\*\*?['"]?\s*(?:,|\])/.test(branchSpec);
}

async function createHarnessPinUpdatePr({ github, context, core, harnessDir, stableSha, configuredBase }) {
  const { owner, repo } = context.repo;
  if (!/^[0-9a-f]{40}$/.test(stableSha || '')) throw new Error('Stable Harness revision must be a full commit SHA');
  if (!harnessDir || harnessDir.startsWith('/') || harnessDir.includes('\\') || /[\x00-\x20\x7f]/.test(harnessDir) || harnessDir.split('/').some((part) => !/^[A-Za-z0-9._-]+$/.test(part) || part === '.' || part === '..')) {
    throw new Error('Harness submodule path is unsafe');
  }
  if ((context.payload.pull_request && context.payload.pull_request.head.ref.startsWith('automation/harness-pin-update-')) || context.ref.startsWith('refs/heads/automation/harness-pin-update-')) {
    core.info('[harness-pin] skip the generated pin-update PR itself');
    return;
  }

  const repository = await github.rest.repos.get({ owner, repo });
  const baseRef = configuredBase || context.payload.pull_request?.base.ref || repository.data.default_branch;
  if (!/^[A-Za-z0-9._/-]+$/.test(baseRef) || baseRef === '@' || baseRef.startsWith('/') || baseRef.endsWith('/') || baseRef.includes('..') || baseRef.includes('//') || baseRef.includes('@{') || baseRef.split('/').some((part) => !part || part.startsWith('.') || part.endsWith('.'))) {
    throw new Error('Consumer pin-update base branch is unsafe: ' + baseRef);
  }
  const base = await github.rest.git.getRef({ owner, repo, ref: 'heads/' + baseRef });
  const baseSha = base.data.object.sha;
  const baseCommit = await github.rest.git.getCommit({ owner, repo, commit_sha: baseSha });
  const tree = await github.rest.git.getTree({ owner, repo, tree_sha: baseCommit.data.tree.sha, recursive: 'true' });
  if (tree.data.truncated) throw new Error('Cannot safely inspect a truncated consumer tree');

  const current = tree.data.tree.find((entry) => entry.path === harnessDir);
  if (!current || current.type !== 'commit' || current.mode !== '160000') {
    throw new Error('Configured Harness path is not a direct submodule gitlink: ' + harnessDir);
  }

  const workflowEntries = tree.data.tree.filter((entry) =>
    entry.type === 'blob' && /^\.github\/workflows\/.*\.ya?ml$/i.test(entry.path)
  );
  const callerUpdates = [];
  let callerFound = false;
  let scheduledCallerFound = false;
  const callerPaths = [];
  for (const entry of workflowEntries) {
    const file = await github.rest.repos.getContent({ owner, repo, path: entry.path, ref: baseSha });
    if (file.data.type !== 'file' || file.data.encoding !== 'base64') continue;
    const source = Buffer.from(file.data.content, 'base64').toString('utf8');
    const normalizedSource = source.replace(/\r\n/g, '\n');
    const consumerCallerPattern = /uses:\s*Aeomanate\/Harness-for-free-ChatGPT\/\.github\/workflows\/consumer-ci\.yml@[^\s#]+/;
    const mergeDeleterPattern = /uses:\s*Aeomanate\/Harness-for-free-ChatGPT\/\.github\/workflows\/merge-deleter-reusable\.yml@[^\s#]+/;
    const hasConsumerCaller = consumerCallerPattern.test(normalizedSource);
    const hasMergeDeleterCaller = mergeDeleterPattern.test(normalizedSource);
    if (!hasConsumerCaller && !hasMergeDeleterCaller) continue;

    if (hasConsumerCaller) {
      callerFound = true;
      callerPaths.push(entry.path);
      if (!hasDevPushTrigger(source)) {
        throw new Error('Consumer caller ' + entry.path + ' must include a push trigger that includes dev so Harness pin updates immediately notify older PRs');
      }
      const pullRequest = normalizedSource.match(/^ {2}pull_request:[ \t]*(?:\n((?:^ {4,}.*\n?)*)|$)/m);
      if (!pullRequest) {
        throw new Error('Consumer caller ' + entry.path + ' must include a pull_request trigger so older PRs rerun Harness freshness validation');
      }
      const pullConfig = pullRequest[1] || '';
      const pullTypesInline = pullConfig.match(/^ {4}types:[ \t]*(.*)$/m);
      const pullTypesBlock = pullConfig.match(/^ {4}types:[ \t]*\n((?:^ {6}.*\n?)*)/m);
      if ((pullTypesInline || pullTypesBlock) && !/\bsynchronize\b/.test([pullTypesInline ? pullTypesInline[1] : '', pullTypesBlock ? pullTypesBlock[1] : ''].join('\n'))) {
        throw new Error('Consumer caller ' + entry.path + ' must include synchronize in pull_request types so refreshed PR branches rerun Harness freshness validation');
      }
      if (!/^\s*workflow_dispatch:\s*$/m.test(normalizedSource)) {
        throw new Error('Consumer caller ' + entry.path + ' must include workflow_dispatch so generated pin PRs receive validation');
      }
      if (/^\s*schedule:\s*$/m.test(normalizedSource)) scheduledCallerFound = true;

      const permissionBlock = normalizedSource.match(/^permissions:\s*\n((?:^[ \t].*\n?)*)/m);
      const requiredPermissions = ['contents', 'pull-requests', 'checks', 'issues', 'actions'];
      if (!permissionBlock || requiredPermissions.some((permission) =>
        !new RegExp('^  ' + permission + ':\\s*write\\s*$', 'm').test(permissionBlock[0])
      )) {
        throw new Error('Consumer caller ' + entry.path + ' must grant contents, pull-requests, checks, issues and actions write permissions before automated Harness pin updates can run');
      }
    }

    const updated = source.replace(
      /uses:\s*Aeomanate\/Harness-for-free-ChatGPT\/\.github\/workflows\/(?:consumer-ci\.yml|merge-deleter-reusable\.yml)@[^\s#]+/g,
      (match) => match.slice(0, match.lastIndexOf('@')) + '@stable'
    );
    if (updated !== source) {
      const blob = await github.rest.git.createBlob({ owner, repo, content: updated, encoding: 'utf-8' });
      callerUpdates.push({ path: entry.path, mode: entry.mode || '100644', type: 'blob', sha: blob.data.sha });
    }
  }
  if (!callerFound) throw new Error('No consumer reusable-workflow caller was found under .github/workflows');
  if (!scheduledCallerFound) throw new Error('At least one consumer reusable-workflow caller must include a schedule trigger for automatic stable refresh and stale-PR scans');

  if (current.sha === stableSha && callerUpdates.length === 0) {
    core.info('[harness-pin] consumer gitlink and callers already use the latest stable Harness revision');
    return;
  }

  const branch = 'automation/harness-pin-update-' + baseRef.replace(/[^A-Za-z0-9._-]+/g, '-');
  const updatedTree = await github.rest.git.createTree({
    owner, repo, base_tree: baseCommit.data.tree.sha,
    tree: [{ path: harnessDir, mode: '160000', type: 'commit', sha: stableSha }, ...callerUpdates],
  });
  const commit = await github.rest.git.createCommit({
    owner, repo,
    message: '[Harness pin update] Advance shared Harness to latest stable release',
    tree: updatedTree.data.sha,
    parents: [baseSha],
  });

  try {
    await github.rest.git.getRef({ owner, repo, ref: 'heads/' + branch });
    await github.rest.git.updateRef({ owner, repo, ref: 'heads/' + branch, sha: commit.data.sha, force: true });
  } catch (error) {
    if (error.status !== 404) throw error;
    await github.rest.git.createRef({ owner, repo, ref: 'refs/heads/' + branch, sha: commit.data.sha });
  }

  const existing = await github.rest.pulls.list({
    owner, repo, state: 'open', head: owner + ':' + branch, base: baseRef, per_page: 100,
  });
  const body = [
    '## Problem',
    'The consumer Harness gitlink or reusable-workflow callers do not select the latest stable release channel.',
    '',
    '## Impact',
    'The consumer can remain on older shared instructions, validation scripts and reusable tooling.',
    '',
    '## Original task',
    '| Severity | Original tasks |',
    '|---|---|',
    '| **Substantial** | Keep the consumer Harness pin current with published stable releases |',
    '| **Additive** | — |',
    '| **Fixes** | — |',
    '',
    '## Execution / implementation',
    '- Advances the configured Harness submodule gitlink to the exact stable release revision.',
    '- Moves consumer-ci and merge-deleter reusable-workflow callers from their prior refs to @stable.',
    '- Changes no application files; review and merge remain under consumer-owner control.',
    '',
    '## Handoff',
    '- Harness stable revision: ' + stableSha,
    '- Consumer base: ' + baseRef + ' at ' + baseSha,
    '- Merge this PR to apply the new Harness instructions/scripts and stable workflow channel; CI will validate the refreshed pin.',
  ].join('\n');

  if (existing.data.length) {
    const existingPull = existing.data[0];
    await github.rest.pulls.update({
      owner, repo, pull_number: existingPull.number,
      title: 'P1 - Update shared Harness pin',
      body,
      maintainer_can_modify: true,
    });
    if (!existingPull.draft) {
      await github.graphql(
        'mutation($pullRequestId: ID!) { convertPullRequestToDraft(input: {pullRequestId: $pullRequestId}) { pullRequest { id isDraft } } }',
        { pullRequestId: existingPull.node_id }
      );
    }
    core.info('[harness-pin] refreshed existing draft pin PR #' + existingPull.number + ' on ' + baseRef);
    for (const callerPath of callerPaths) {
      await github.rest.actions.createWorkflowDispatch({ owner, repo, workflow_id: callerPath, ref: branch });
      core.info('[harness-pin] dispatched ' + callerPath + ' for the updated pin PR branch');
    }
    return;
  }
  const pull = await github.rest.pulls.create({
    owner, repo, title: 'P1 - Update shared Harness pin', head: branch, base: baseRef,
    body, draft: true, maintainer_can_modify: true,
  });
  core.info('[harness-pin] created draft pin PR #' + pull.data.number + ' targeting ' + baseRef);
  for (const callerPath of callerPaths) {
    await github.rest.actions.createWorkflowDispatch({ owner, repo, workflow_id: callerPath, ref: branch });
    core.info('[harness-pin] dispatched ' + callerPath + ' for the generated pin PR branch');
  }
}

module.exports = { createHarnessPinUpdatePr };
