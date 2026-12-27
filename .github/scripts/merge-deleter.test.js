'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const mergeDeleter = require('./merge-deleter');

function fixture(options = {}) {
  const calls = [];
  const pr = {
    number: 12, merged: options.merged ?? false, state: options.prState || 'closed',
    head: { ref: options.branch || 'feature/example', sha: options.prHeadSha || 'head-at-close',
      repo: { id: options.headRepoId ?? 10, full_name: options.headRepoName || 'owner/repo' } },
    base: { ref: options.baseBranch || 'dev', repo: { id: options.baseRepoId ?? 10, full_name: 'owner/repo' } }
  };
  const github = { rest: {
    repos: { get: async () => ({ data: { default_branch: options.defaultBranch || 'main' } }) },
    pulls: {
      get: async () => { calls.push('getPull'); return { data: options.resolvedPr || pr }; },
      list: async () => ({ data: options.openPullRequests || [] })
    },
    git: {
      getRef: async () => {
        calls.push('getRef');
        if (options.missingBranch) { const error = new Error('missing'); error.status = 404; throw error; }
        return { data: { object: { sha: options.currentSha || 'head-at-close' } } };
      },
      deleteRef: async () => { calls.push('deleteRef'); }
    }
  }};
  const eventName = options.eventName || 'pull_request';
  const payload = { action: options.action || (eventName === 'issue_comment' ? 'created' : 'closed'), repository: { id: options.currentRepoId ?? 10 } };
  if (eventName === 'issues' || eventName === 'issue_comment') {
    payload.issue = { number: 12, ...(options.issueIsPr === false ? {} : { pull_request: { url: 'https://api.github.com/repos/owner/repo/pulls/12' } }) };
  }
  if (eventName === 'issue_comment') {
    payload.comment = {
      body: options.commentBody ?? '/delete-branch',
      author_association: options.authorAssociation ?? 'OWNER',
    };
  }
  if (eventName === 'pull_request') {
    payload.pull_request = pr;
  }
  const context = { eventName, repo: { owner: 'owner', repo: 'repo' }, payload };
  const messages = [];
  const core = { info: (message) => messages.push(message), warning: (message) => messages.push(message) };
  return { calls, messages, pr, github, context,
    run: (protectedBranches = 'main,dev') => mergeDeleter({ github, context, core, protectedBranches }) };
}

test('deletes a closed unmerged PR source branch', async () => {
  const f = fixture({ merged: false }); const result = await f.run();
  assert.equal(result.deleted, true); assert.deepEqual(f.calls, ['getRef', 'deleteRef']);
});
test('deletes a closed merged PR source branch', async () => {
  const f = fixture({ merged: true }); assert.equal((await f.run()).deleted, true);
});
test('deletes a closed PR source branch from a connector issue-close event', async () => {
  const f = fixture({ eventName: 'issues', merged: false });
  const result = await f.run();
  assert.equal(result.deleted, true);
  assert.deepEqual(f.calls, ['getPull', 'getRef', 'deleteRef']);
});

test('deletes a closed PR source branch from an explicit trusted connector comment', async () => {
  const f = fixture({ eventName: 'issue_comment', merged: false });
  const result = await f.run();
  assert.equal(result.deleted, true);
  assert.deepEqual(f.calls, ['getPull', 'getRef', 'deleteRef']);
});

test('ignores edited issue comments even when the body contains the command', async () => {
  const f = fixture({ eventName: 'issue_comment', action: 'edited' });
  const result = await f.run();
  assert.equal(result.reason, 'not-created-comment');
  assert.deepEqual(f.calls, []);
});

test('ignores ordinary comments and non-exact cleanup commands', async () => {
  const f = fixture({ eventName: 'issue_comment', commentBody: '/delete-branch now' });
  const result = await f.run();
  assert.equal(result.reason, 'not-delete-command');
  assert.deepEqual(f.calls, []);
});

test('ignores untrusted cleanup-command commenters', async () => {
  const f = fixture({ eventName: 'issue_comment', authorAssociation: 'CONTRIBUTOR' });
  const result = await f.run();
  assert.equal(result.reason, 'untrusted-commenter');
  assert.deepEqual(f.calls, []);
});

test('does not delete an open PR from a cleanup-command comment', async () => {
  const f = fixture({ eventName: 'issue_comment', prState: 'open' });
  const result = await f.run();
  assert.equal(result.reason, 'pull-request-not-closed');
  assert.deepEqual(f.calls, ['getPull']);
});

test('ignores cleanup-command comments on ordinary issues', async () => {
  const f = fixture({ eventName: 'issue_comment', issueIsPr: false });
  const result = await f.run();
  assert.equal(result.reason, 'not-a-pull-request');
  assert.deepEqual(f.calls, []);
});
test('ignores an ordinary closed issue', async () => {
  const f = fixture({ eventName: 'issues', issueIsPr: false });
  const result = await f.run();
  assert.equal(result.reason, 'not-a-pull-request');
  assert.deepEqual(f.calls, []);
});
test('does not delete when issue-close lookup resolves to an open PR', async () => {
  const f = fixture({ eventName: 'issues', prState: 'open' });
  const result = await f.run();
  assert.equal(result.reason, 'pull-request-not-closed');
  assert.deepEqual(f.calls, ['getPull']);
});
test('never deletes the repository default branch', async () => {
  const f = fixture({ branch: 'main' }); const result = await f.run('dev');
  assert.equal(result.reason, 'protected-branch'); assert.deepEqual(f.calls, []);
});
test('accepts newline-separated protected branch patterns', async () => {
  const f = fixture({ branch: 'release/2.0' });
  assert.equal((await f.run('main\ndev\nrelease/*')).reason, 'protected-branch');
});
test('respects configured protected branch globs', async () => {
  const f = fixture({ branch: 'release/2.0' });
  assert.equal((await f.run('main,dev,release/*')).reason, 'protected-branch');
});
test('treats regex metacharacters literally in protected branch patterns', async () => {
  const f = fixture({ branch: 'release/2x0' });
  assert.equal((await f.run('main,dev,release/2.0')).deleted, true);
});
test('defers deletion while another open PR uses the branch', async () => {
  const f = fixture({ openPullRequests: [{ number: 13, head: { ref: 'feature/example', repo: { id: 10 } } }] });
  assert.equal((await f.run()).reason, 'branch-used-by-open-pr'); assert.deepEqual(f.calls, []);
});
test('never deletes a fork-owned source branch', async () => {
  const f = fixture({ headRepoId: 20, headRepoName: 'contributor/repo' });
  assert.equal((await f.run()).reason, 'fork-or-cross-repository'); assert.deepEqual(f.calls, []);
});
test('preserves newer work pushed after PR closure', async () => {
  const f = fixture({ currentSha: 'newer-commit' });
  assert.equal((await f.run()).reason, 'branch-head-changed'); assert.deepEqual(f.calls, ['getRef']);
});
test('treats an already-absent branch as a safe no-op', async () => {
  const f = fixture({ missingBranch: true });
  assert.equal((await f.run()).reason, 'branch-already-absent'); assert.deepEqual(f.calls, ['getRef']);
});
