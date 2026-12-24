'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { refreshOne } = require('./notify-stale-consumer-prs');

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
  const calls = { updated: null, comments: 0 };
  const github = {
    rest: {
      checks: {
        listForRef: async () => ({ data: { check_runs: [{ id: 7, name: 'Harness freshness', output: { summary } }] } }),
        update: async (args) => { calls.updated = args; },
      },
      git: { getRef: async () => ({ data: { object: { sha: currentBase } } }) },
      repos: {
        compareCommits: async ({ owner }) => ({
          data: { status: 'ahead', files: owner === 'Aeomanate' ? harnessFiles : targetFiles },
        }),
        getContent: async () => ({ data: { type: 'file', encoding: 'base64', content: Buffer.from('uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/merge-deleter-reusable.yml@stable').toString('base64') } }),
      },
      issues: {
        listComments: async () => ({ data: [] }),
        createComment: async () => { calls.comments += 1; },
      },
      pulls: { get: async () => ({ data: { draft: true } }) },
    },
    graphql: async () => ({}),
  };
  const pr = { number: 17, head: { sha: sha('5') }, base: { ref: 'dev' }, draft: true };
  const core = { info() {}, warning() {} };
  return { github, pr, core, calls, oldBase, currentBase, testedHarness, currentHarness };
}

test('advances both scan baselines after unrelated changes and a no-op stable release', async () => {
  const f = fixture({
    targetFiles: [{ filename: 'src/application.cpp' }],
    harnessFiles: [{ filename: 'app/release-metadata.md' }],
  });
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(f.calls.updated.conclusion, 'success');
  assert.match(f.calls.updated.output.summary, new RegExp('CURRENT_BASE_SHA=' + f.currentBase));
  assert.match(f.calls.updated.output.summary, new RegExp('CURRENT_HARNESS_SHA=' + f.currentHarness));
});

test('preserves the old baseline when a Harness-owned change is found', async () => {
  const f = fixture({ targetFiles: [{ filename: '.ai/workflows/WORKFLOW.md' }] });
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(f.calls.updated.conclusion, 'failure');
  assert.match(f.calls.updated.output.summary, new RegExp('CURRENT_BASE_SHA=' + f.oldBase));
  assert.match(f.calls.updated.output.summary, new RegExp('CURRENT_HARNESS_SHA=' + f.testedHarness));
  assert.equal(f.calls.comments, 1);
});

test('blocks a consumer merge-deleter caller change', async () => {
  const f = fixture({ targetFiles: [{ filename: '.github/workflows/merge-deleter.yml' }] });
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(f.calls.updated.conclusion, 'failure');
  assert.match(f.calls.updated.output.summary, new RegExp('CURRENT_BASE_SHA=' + f.oldBase));
  assert.equal(f.calls.comments, 1);
});
