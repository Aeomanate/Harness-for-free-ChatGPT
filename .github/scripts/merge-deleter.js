'use strict';

function parsePatterns(value) {
  return String(value || '').split(/[\n,]/).map((part) => part.trim()).filter(Boolean);
}

function matchesProtectedBranch(branch, patterns) {
  return patterns.some((pattern) => {
    const expression = pattern
      .split('*')
      .map((part) => part.replace(/[|\\{}()[\\]^$+?.]/g, '\\\\function matchesProtectedBranch(branch, patterns) {
  return patterns.some((pattern) => {
    const special = new Set(['.', '+', '^', '$', '{', '}', '(', ')', '|', '[', ']', '\\\\']);
    const expression = [...pattern].map((character) => {
      if (character === '*') return '.*';
      return special.has(character) ? '\\\\' + character : character;
    }).join('');
    return new RegExp('^' + expression + '$').test(branch);
  });
}'))
      .join('.*');
    return new RegExp('^' + expression + '

async function mergeDeleter({ github, context, core, protectedBranches }) {
  if (context.eventName !== 'pull_request' || context.payload.action !== "closed") {
    core.info('[merge-deleter] skipped: event is not a closed pull request');
    return { deleted: false, reason: 'not-closed-pr' };
  }
  const pr = context.payload.pull_request;
  if (!pr || !pr.head || !pr.base || !pr.head.repo || !pr.base.repo) {
    core.warning('[merge-deleter] skipped: pull request repository metadata is incomplete');
    return { deleted: false, reason: 'missing-repository-metadata' };
  }
  const { owner, repo } = context.repo;
  const currentRepo = context.payload.repository;
  const headRepo = pr.head.repo;
  const baseRepo = pr.base.repo;
  const branch = pr.head.ref;
  if (!currentRepo || baseRepo.id !== currentRepo.id || headRepo.id !== baseRepo.id) {
    core.info('[merge-deleter] skipped: source branch belongs to a fork or a different repository');
    return { deleted: false, reason: 'fork-or-cross-repository' };
  }
  if (!branch || branch === pr.base.ref) {
    core.info('[merge-deleter] skipped: source branch is empty or equals the PR base branch');
    return { deleted: false, reason: 'invalid-source-branch' };
  }
  const repository = await github.rest.repos.get({ owner, repo });
  const patterns = [...parsePatterns(protectedBranches), repository.data.default_branch];
  if (matchesProtectedBranch(branch, patterns)) {
    core.info('[merge-deleter] skipped: source branch matches a protected branch pattern: ' + branch);
    return { deleted: false, reason: 'protected-branch' };
  }
  const openPullRequests = await github.rest.pulls.list({
    owner, repo, state: 'open', head: owner + ':' + branch, per_page: 100
  });
  const stillUsed = openPullRequests.data.some((openPr) =>
    openPr.number !== pr.number && openPr.head && openPr.head.ref === branch &&
    openPr.head.repo && openPr.head.repo.id === headRepo.id
  );
  if (stillUsed) {
    core.info('[merge-deleter] skipped: another open PR still uses ' + branch);
    return { deleted: false, reason: 'branch-used-by-open-pr' };
  }
  let branchRef;
  try {
    branchRef = await github.rest.git.getRef({ owner, repo, ref: 'heads/' + branch });
  } catch (error) {
    if (error.status === 404) {
      core.info('[merge-deleter] skipped: source branch is already absent: ' + branch);
      return { deleted: false, reason: 'branch-already-absent' };
    }
    throw error;
  }
  if (branchRef.data.object.sha !== pr.head.sha) {
    core.warning('[merge-deleter] skipped: source branch advanced after PR closure; refusing to delete newer work: ' + branch);
    return { deleted: false, reason: 'branch-head-changed' };
  }
  try {
    await github.rest.git.deleteRef({ owner, repo, ref: 'heads/' + branch });
  } catch (error) {
    if (error.status === 404) {
      core.info('[merge-deleter] source branch was already deleted: ' + branch);
      return { deleted: false, reason: 'branch-already-absent' };
    }
    if (error.status === 422) {
      core.warning('[merge-deleter] GitHub refused deletion, likely because the branch is protected: ' + branch);
      return { deleted: false, reason: 'github-refused-deletion' };
    }
    throw error;
  }
  core.info('[merge-deleter] deleted closed-PR source branch: ' + branch + ' (PR #' + pr.number + ', merged=' + Boolean(pr.merged) + ')');
  return { deleted: true, branch };
}

module.exports = mergeDeleter;
).test(branch);
  });
}

async function mergeDeleter({ github, context, core, protectedBranches }) {
  if (context.eventName !== 'pull_request' || context.payload.action !== "closed") {
    core.info('[merge-deleter] skipped: event is not a closed pull request');
    return { deleted: false, reason: 'not-closed-pr' };
  }
  const pr = context.payload.pull_request;
  if (!pr || !pr.head || !pr.base || !pr.head.repo || !pr.base.repo) {
    core.warning('[merge-deleter] skipped: pull request repository metadata is incomplete');
    return { deleted: false, reason: 'missing-repository-metadata' };
  }
  const { owner, repo } = context.repo;
  const currentRepo = context.payload.repository;
  const headRepo = pr.head.repo;
  const baseRepo = pr.base.repo;
  const branch = pr.head.ref;
  if (!currentRepo || baseRepo.id !== currentRepo.id || headRepo.id !== baseRepo.id) {
    core.info('[merge-deleter] skipped: source branch belongs to a fork or a different repository');
    return { deleted: false, reason: 'fork-or-cross-repository' };
  }
  if (!branch || branch === pr.base.ref) {
    core.info('[merge-deleter] skipped: source branch is empty or equals the PR base branch');
    return { deleted: false, reason: 'invalid-source-branch' };
  }
  const repository = await github.rest.repos.get({ owner, repo });
  const patterns = [...parsePatterns(protectedBranches), repository.data.default_branch];
  if (matchesProtectedBranch(branch, patterns)) {
    core.info('[merge-deleter] skipped: source branch matches a protected branch pattern: ' + branch);
    return { deleted: false, reason: 'protected-branch' };
  }
  const openPullRequests = await github.rest.pulls.list({
    owner, repo, state: 'open', head: owner + ':' + branch, per_page: 100
  });
  const stillUsed = openPullRequests.data.some((openPr) =>
    openPr.number !== pr.number && openPr.head && openPr.head.ref === branch &&
    openPr.head.repo && openPr.head.repo.id === headRepo.id
  );
  if (stillUsed) {
    core.info('[merge-deleter] skipped: another open PR still uses ' + branch);
    return { deleted: false, reason: 'branch-used-by-open-pr' };
  }
  let branchRef;
  try {
    branchRef = await github.rest.git.getRef({ owner, repo, ref: 'heads/' + branch });
  } catch (error) {
    if (error.status === 404) {
      core.info('[merge-deleter] skipped: source branch is already absent: ' + branch);
      return { deleted: false, reason: 'branch-already-absent' };
    }
    throw error;
  }
  if (branchRef.data.object.sha !== pr.head.sha) {
    core.warning('[merge-deleter] skipped: source branch advanced after PR closure; refusing to delete newer work: ' + branch);
    return { deleted: false, reason: 'branch-head-changed' };
  }
  try {
    await github.rest.git.deleteRef({ owner, repo, ref: 'heads/' + branch });
  } catch (error) {
    if (error.status === 404) {
      core.info('[merge-deleter] source branch was already deleted: ' + branch);
      return { deleted: false, reason: 'branch-already-absent' };
    }
    if (error.status === 422) {
      core.warning('[merge-deleter] GitHub refused deletion, likely because the branch is protected: ' + branch);
      return { deleted: false, reason: 'github-refused-deletion' };
    }
    throw error;
  }
  core.info('[merge-deleter] deleted closed-PR source branch: ' + branch + ' (PR #' + pr.number + ', merged=' + Boolean(pr.merged) + ')');
  return { deleted: true, branch };
}

module.exports = mergeDeleter;
