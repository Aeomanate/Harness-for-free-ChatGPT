'use strict';

function parsePatterns(value) {
  return String(value || '').split(/[\n,]/).map((part) => part.trim()).filter(Boolean);
}

function matchesProtectedBranch(branch, patterns) {
  return patterns.some((pattern) => {
    const special = new Set(['.', '+', '?', '^', '$', '{', '}', '(', ')', '|', '[', ']', '\\']);
    const expression = [...pattern].map((character) => {
      if (character === '*') return '.*';
      return special.has(character) ? '\\' + character : character;
    }).join('');
    return new RegExp('^' + expression + '$').test(branch);
  });
}

async function resolveClosedPullRequest({ github, context, core }) {
  if (context.eventName === 'issue_comment') {
    if (context.payload.action !== 'created') {
      core.info('[merge-deleter] skipped: cleanup command must be a newly created comment');
      return { pr: null, reason: 'not-created-comment' };
    }
    const issue = context.payload.issue;
    if (!issue || !issue.pull_request) {
      core.info('[merge-deleter] skipped: comment is not on a pull request');
      return { pr: null, reason: 'not-a-pull-request' };
    }
    const comment = context.payload.comment;
    if (String(comment && comment.body || '').trim() !== '/delete-branch') {
      core.info('[merge-deleter] skipped: comment is not the exact /delete-branch command');
      return { pr: null, reason: 'not-delete-command' };
    }
    const trustedAuthors = new Set(['OWNER', 'MEMBER', 'COLLABORATOR']);
    if (!trustedAuthors.has(String(comment && comment.author_association || ''))) {
      core.info('[merge-deleter] skipped: /delete-branch requires a trusted repository collaborator');
      return { pr: null, reason: 'untrusted-commenter' };
    }
    const { owner, repo } = context.repo;
    const response = await github.rest.pulls.get({ owner, repo, pull_number: issue.number });
    if (!response.data || response.data.state !== 'closed') {
      core.warning('[merge-deleter] skipped: /delete-branch only applies to closed pull requests');
      return { pr: null, reason: 'pull-request-not-closed' };
    }
    core.info('[merge-deleter] accepted explicit /delete-branch request for closed PR #' + issue.number);
    return { pr: response.data, reason: null };
  }

  if (context.payload.action !== 'closed') {
    core.info('[merge-deleter] skipped: event action is not closed');
    return { pr: null, reason: 'not-closed-pr' };
  }

  if (context.eventName === 'pull_request') {
    return { pr: context.payload.pull_request, reason: null };
  }

  if (context.eventName === 'issues') {
    const issue = context.payload.issue;
    if (!issue || !issue.pull_request) {
      core.info('[merge-deleter] skipped: closed issue is not a pull request');
      return { pr: null, reason: 'not-a-pull-request' };
    }
    const { owner, repo } = context.repo;
    const response = await github.rest.pulls.get({ owner, repo, pull_number: issue.number });
    if (!response.data || response.data.state !== 'closed') {
      core.warning('[merge-deleter] skipped: issue-close event did not resolve to a closed pull request');
      return { pr: null, reason: 'pull-request-not-closed' };
    }
    core.info('[merge-deleter] resolved closed PR #' + issue.number + ' from issue-close event');
    return { pr: response.data, reason: null };
  }

  core.info('[merge-deleter] skipped: event is not a closed pull request or issue');
  return { pr: null, reason: 'not-closed-pr' };
}
async function mergeDeleter({ github, context, core, protectedBranches }) {
  const resolved = await resolveClosedPullRequest({ github, context, core });
  if (!resolved.pr) return { deleted: false, reason: resolved.reason };

  const pr = resolved.pr;
  if (!pr.head || !pr.base || !pr.head.repo || !pr.base.repo) {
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
