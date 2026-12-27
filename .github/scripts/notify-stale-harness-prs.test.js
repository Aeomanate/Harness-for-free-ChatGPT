'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { notifyStaleHarnessPrs } = require('./notify-stale-harness-prs');

const sha = (digit) => digit.repeat(40);

test('marks a PR stale when a nested Harness agent entrypoint changes on dev', async () => {
  const pr = {
    number: 23,
    head: { sha: sha('1'), ref: 'feature/example', repo: { full_name: 'Aeomanate/Harness-for-free-ChatGPT' } },
    base: { ref: 'dev' },
    draft: false,
  };
  const calls = { checks: [], comments: [], graphql: 0 };
  let compareCount = 0;
  const github = {
    rest: {
      git: { getRef: async () => ({ data: { object: { sha: sha('2') } } }) },
      repos: {
        compareCommits: async () => {
          compareCount += 1;
          if (compareCount === 1) return { data: { merge_base_commit: { sha: sha('3') }, status: 'ahead' } };
          return { data: { status: 'ahead', files: [{ filename: 'docs/AGENTS.md' }] } };
        },
      },
      pulls: { list: async () => ({ data: [pr] }) },
      checks: {
        listForRef: async () => ({ data: { check_runs: [] } }),
        create: async (args) => { calls.checks.push(args); },
      },
      issues: {
        listComments: async () => ({ data: [] }),
        createComment: async (args) => { calls.comments.push(args); },
      },
    },
    paginate: async () => [pr],
    graphql: async () => { calls.graphql += 1; throw new Error('Stale notifications must not mutate PR draft state'); },
  };
  const core = { info() {}, warning() {} };
  await notifyStaleHarnessPrs({ github, context: { repo: { owner: 'Aeomanate', repo: 'Harness-for-free-ChatGPT' } }, core });
  assert.equal(calls.checks.length, 1);
  assert.equal(calls.checks[0].conclusion, 'failure');
  assert.match(calls.checks[0].output.summary, /docs\/AGENTS\.md/);
  assert.equal(calls.comments.length, 1);
  assert.equal(calls.graphql, 0);
});


function permissionFixture({ listComments, createComment } = {}) {
  const pr = {
    number: 23,
    head: { sha: sha('1'), ref: 'feature/example', repo: { full_name: 'Aeomanate/Harness-for-free-ChatGPT' } },
    base: { ref: 'dev' },
  };
  const calls = { checks: [], warnings: [] };
  let compareCount = 0;
  const github = {
    rest: {
      pulls: { list: async () => ({ data: [pr] }) },
      git: { getRef: async () => ({ data: { object: { sha: sha('2') } } }) },
      repos: {
        compareCommits: async () => {
          compareCount += 1;
          if (compareCount === 1) return { data: { merge_base_commit: { sha: sha('3') }, status: 'ahead' } };
          return { data: { status: 'ahead', files: [{ filename: 'docs/AGENTS.md' }] } };
        },
      },
      checks: {
        listForRef: async () => ({ data: { check_runs: [] } }),
        create: async (args) => { calls.checks.push(args); },
      },
      issues: {
        listComments: listComments || (async () => ({ data: [] })),
        createComment: createComment || (async () => {}),
      },
    },
    paginate: async () => [pr],
  };
  const core = { info() {}, warning: (message) => calls.warnings.push(message) };
  return {
    calls,
    run: () => notifyStaleHarnessPrs({
      github, context: { repo: { owner: 'Aeomanate', repo: 'Harness-for-free-ChatGPT' } }, core,
    }),
  };
}

test('comment creation permission denial does not fail the published freshness check', async () => {
  const denied = Object.assign(new Error('Resource not accessible by integration'), { status: 403 });
  const fixture = permissionFixture({ createComment: async () => { throw denied; } });
  await fixture.run();
  assert.equal(fixture.calls.checks.length, 1);
  assert.equal(fixture.calls.checks[0].conclusion, 'failure');
  assert.ok(fixture.calls.warnings.some((message) => /PR #23.*optional comment was not posted/.test(message)));
});

test('comment listing permission denial does not fail the published freshness check', async () => {
  const denied = Object.assign(new Error('Resource not accessible by integration'), { status: 403 });
  const fixture = permissionFixture({ listComments: async () => { throw denied; } });
  await fixture.run();
  assert.equal(fixture.calls.checks.length, 1);
  assert.equal(fixture.calls.checks[0].conclusion, 'failure');
  assert.ok(fixture.calls.warnings.some((message) => /PR #23.*optional comment was not posted/.test(message)));
});

test('non-permission comment API failures still fail the stale-PR scan', async () => {
  const failure = Object.assign(new Error('upstream unavailable'), { status: 500 });
  const fixture = permissionFixture({ listComments: async () => { throw failure; } });
  await assert.rejects(fixture.run(), /upstream unavailable/);
  assert.equal(fixture.calls.checks.length, 1);
  assert.equal(fixture.calls.checks[0].conclusion, 'failure');
});
