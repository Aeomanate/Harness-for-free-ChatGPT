'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { notifyStaleConsumerPrs, refreshOne } = require('./notify-stale-consumer-prs');

const sha = (digit) => digit.repeat(40);

function fixture({ targetFiles = [], harnessFiles = [] } = {}) {
  const oldBase = sha('1');
  const currentBase = sha('2');
  const testedHarness = sha('3');
  const currentHarness = sha('4');
  const summary = [
    'HARNESS_FRESHNESS_V1',
    'TARGET_BASE_SHA=' + oldBase,
    'HARNESS_TESTED_SHA=' + testedHarness,
    'CURRENT_BASE_SHA=' + oldBase,
    'CURRENT_HARNESS_SHA=' + testedHarness,
  ].join('\n');
  const calls = { updated: null, comments: [], currentBase, graphql: 0, warnings: [] };
  const github = {
    rest: {
      checks: {
        listForRef: async () => ({ data: { check_runs: [{ id: 7, name: 'Harness freshness', output: { summary } }] } }),
        update: async (args) => { calls.updated = args; },
      },
      git: { getRef: async () => ({ data: { object: { sha: calls.currentBase } } }) },
      repos: {
        compareCommits: async ({ owner }) => ({
          data: { status: 'ahead', files: owner === 'Aeomanate' ? harnessFiles : targetFiles },
        }),
        getContent: async () => ({ data: { type: 'file', encoding: 'base64', content: Buffer.from('uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/merge-deleter-reusable.yml@stable').toString('base64') } }),
      },
      issues: {
        listComments: async () => ({ data: calls.comments }),
        createComment: async (args) => { calls.comments.push({ body: args.body }); },
      },
    },
    graphql: async () => { calls.graphql += 1; throw new Error('Stale notifications must not mutate PR state'); },
  };
  const pr = { number: 17, head: { sha: sha('5') }, base: { ref: 'dev' }, draft: true };
  const core = { info() {}, warning: (message) => calls.warnings.push(message) };
  return { github, pr, core, calls, oldBase, currentBase, testedHarness, currentHarness };
}

test('fails an open PR when the Harness dev revision advances', async () => {
  const f = fixture({
    targetFiles: [{ filename: 'src/application.cpp' }],
    harnessFiles: [{ filename: 'app/release-metadata.md' }],
  });
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(f.calls.updated.conclusion, 'failure');
  assert.match(f.calls.updated.output.summary, /Harness dev revision advanced/);
  assert.match(f.calls.updated.output.summary, new RegExp('CURRENT_HARNESS_SHA=' + f.testedHarness));
});

test('passes only when the validated Harness revision equals current dev', async () => {
  const f = fixture();
  const currentSummary = [
    'HARNESS_FRESHNESS_V1',
    'TARGET_BASE_SHA=' + f.oldBase,
    'HARNESS_TESTED_SHA=' + f.currentHarness,
    'CURRENT_BASE_SHA=' + f.oldBase,
    'CURRENT_HARNESS_SHA=' + f.currentHarness,
  ].join('\n');
  f.github.rest.checks.listForRef = async () => ({ data: { check_runs: [{ id: 7, name: 'Harness freshness', output: { summary: currentSummary } }] } });
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(f.calls.updated.conclusion, 'success');
});

test('preserves the old baseline when a Harness-owned change is found', async () => {
  const f = fixture({ targetFiles: [{ filename: '.ai/workflows/WORKFLOW.md' }] });
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(f.calls.updated.conclusion, 'failure');
  assert.match(f.calls.updated.output.summary, new RegExp('CURRENT_BASE_SHA=' + f.oldBase));
  assert.match(f.calls.updated.output.summary, new RegExp('CURRENT_HARNESS_SHA=' + f.testedHarness));
  assert.equal(f.calls.comments.length, 1);
  assert.equal(f.calls.graphql, 0);
});

test('blocks a consumer merge-deleter caller change', async () => {
  const f = fixture({ targetFiles: [{ filename: '.github/workflows/merge-deleter.yml' }] });
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(f.calls.updated.conclusion, 'failure');
  assert.match(f.calls.updated.output.summary, new RegExp('CURRENT_BASE_SHA=' + f.oldBase));
  assert.equal(f.calls.comments.length, 1);
  assert.equal(f.calls.graphql, 0);
});

test('includes the current base in stale notices and deduplicates by base revision', async () => {
  const f = fixture({ targetFiles: [{ filename: '.ai/workflows/WORKFLOW.md' }] });
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.match(f.calls.comments[0].body, new RegExp(f.currentBase));
  f.calls.currentBase = sha('6');
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(f.calls.comments.length, 2);
  assert.match(f.calls.comments[1].body, new RegExp(f.calls.currentBase));
});

test('fails closed with current revision context when the consumer base ref is unavailable', async () => {
  const f = fixture();
  f.github.rest.git.getRef = async () => { const error = new Error('base ref missing'); error.status = 404; throw error; };
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(f.calls.updated.conclusion, 'failure');
  assert.match(f.calls.updated.output.summary, /Current consumer base: unknown/);
  assert.match(f.calls.updated.output.summary, new RegExp(f.currentHarness));
});

test('scans every eligible open consumer PR and skips only forks', async () => {
  const oldBase = sha('1');
  const testedHarness = sha('3');
  const currentBase = sha('2');
  const prs = [
    { number: 17, head: { sha: sha('5'), ref: 'feature/one', repo: { full_name: 'consumer/ledger' } }, base: { ref: 'dev' }, draft: true },
    { number: 18, head: { sha: sha('6'), ref: 'feature/two', repo: { full_name: 'consumer/ledger' } }, base: { ref: 'dev' }, draft: false },
    { number: 19, head: { sha: sha('7'), ref: 'feature/fork', repo: { full_name: 'fork/ledger' } }, base: { ref: 'dev' }, draft: true },
  ];
  const updates = [];
  const comments = [];
  const summary = [
    'HARNESS_FRESHNESS_V1',
    'TARGET_BASE_SHA=' + oldBase,
    'HARNESS_TESTED_SHA=' + testedHarness,
    'CURRENT_BASE_SHA=' + oldBase,
    'CURRENT_HARNESS_SHA=' + testedHarness,
  ].join('\n');
  const github = {
    paginate: async () => prs,
    rest: {
      checks: {
        listForRef: async ({ ref }) => ({ data: { check_runs: [{ id: ref, name: 'Harness freshness', output: { summary } }] } }),
        update: async (args) => { updates.push(args); },
      },
      git: { getRef: async () => ({ data: { object: { sha: currentBase } } }) },
      repos: { compareCommits: async () => ({ data: { status: 'ahead', files: [] } }) },
      issues: { listComments: async () => ({ data: [] }), createComment: async (args) => { comments.push(args); } },
      pulls: { get: async () => ({ data: { draft: true } }) },
    },
    graphql: async () => ({}),
  };
  const core = { info() {}, warning() {} };
  await notifyStaleConsumerPrs({
    github, context: { repo: { owner: 'consumer', repo: 'ledger' } }, core,
    currentHarnessSha: sha('4'),
  });
  assert.equal(updates.length, 2);
  assert.deepEqual(updates.map((entry) => entry.check_run_id), [sha('5'), sha('6')]);
  assert.ok(updates.every((entry) => entry.conclusion === 'failure'));
  assert.equal(comments.length, 2);
});


test('comment listing permission denial does not fail the published consumer freshness check', async () => {
  const f = fixture();
  const denied = Object.assign(new Error('Resource not accessible by integration'), { status: 403 });
  f.github.rest.issues.listComments = async () => { throw denied; };
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(f.calls.updated.conclusion, 'failure');
  assert.equal(f.calls.comments.length, 0);
  assert.ok(f.calls.warnings.some((message) => /PR #17.*optional comment was not posted.*comment permission/.test(message)));
});

test('comment creation permission denial does not fail the published consumer freshness check', async () => {
  const f = fixture();
  const denied = Object.assign(new Error('Resource not accessible by integration'), { status: 403 });
  f.github.rest.issues.createComment = async () => { throw denied; };
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(f.calls.updated.conclusion, 'failure');
  assert.equal(f.calls.comments.length, 0);
  assert.ok(f.calls.warnings.some((message) => /PR #17.*optional comment was not posted.*comment permission/.test(message)));
});

test('non-permission comment listing errors still fail after publishing the freshness check', async () => {
  const f = fixture();
  const failure = Object.assign(new Error('upstream unavailable'), { status: 500 });
  f.github.rest.issues.listComments = async () => { throw failure; };
  await assert.rejects(
    refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness }),
    /upstream unavailable/,
  );
  assert.equal(f.calls.updated.conclusion, 'failure');
  assert.equal(f.calls.warnings.length, 0);
});

test('non-permission comment creation errors still fail after publishing the freshness check', async () => {
  const f = fixture();
  const failure = Object.assign(new Error('upstream unavailable'), { status: 500 });
  f.github.rest.issues.createComment = async () => { throw failure; };
  await assert.rejects(
    refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness }),
    /upstream unavailable/,
  );
  assert.equal(f.calls.updated.conclusion, 'failure');
  assert.equal(f.calls.warnings.length, 0);
});
