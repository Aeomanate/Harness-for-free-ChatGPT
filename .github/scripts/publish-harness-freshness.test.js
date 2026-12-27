'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { publishHarnessFreshnessCheck } = require('./publish-harness-freshness');

const sha = (digit) => digit.repeat(40);

function fixture({ existing = [], refreshOutcome = 'success', currentBaseSha = sha('a'), harnessTestedSha = sha('b'), currentHarnessSha = sha('b'), runId = 100, runAttempt = 1 } = {}) {
  const calls = { created: [], updated: [], listed: [] };
  const github = {
    rest: {
      checks: {
        listForRef: async (args) => { calls.listed.push(args); return { data: { check_runs: existing } }; },
        create: async (args) => calls.created.push(args),
        update: async (args) => calls.updated.push(args),
      },
    },
  };
  const args = {
    github, owner: 'Aeomanate', repo: 'Klawing',
    pr: { number: 26, head: { sha: sha('c') } },
    refreshOutcome, currentBaseSha, harnessTestedSha, currentHarnessSha, runId, runAttempt,
  };
  return { calls, run: () => publishHarnessFreshnessCheck(args) };
}

test('complete matching revision evidence publishes a successful required check', async () => {
  const f = fixture();
  const result = await f.run();
  assert.equal(result.conclusion, 'success');
  assert.equal(f.calls.created.length, 1);
  assert.equal(f.calls.created[0].name, 'Harness freshness');
  assert.equal(f.calls.created[0].head_sha, sha('c'));
  assert.equal(f.calls.created[0].external_id, 'harness-freshness-pr-26-run-100-attempt-1');
  assert.ok(Date.parse(f.calls.created[0].started_at) < Date.parse(f.calls.created[0].completed_at));
  assert.match(f.calls.created[0].output.summary, new RegExp('CURRENT_HARNESS_SHA=' + sha('b')));
  assert.doesNotMatch(f.calls.created[0].output.summary, /undefined|null/);
});

test('missing current Harness SHA fails closed instead of publishing green', async () => {
  const f = fixture({ currentHarnessSha: null });
  const result = await f.run();
  assert.equal(result.conclusion, 'failure');
  assert.equal(f.calls.created[0].conclusion, 'failure');
  assert.match(f.calls.created[0].output.summary, /missing or invalid current Harness dev SHA/);
  assert.doesNotMatch(f.calls.created[0].output.summary, /CURRENT_HARNESS_SHA=undefined/);
});

test('a selected Harness revision different from current dev fails closed', async () => {
  const f = fixture({ harnessTestedSha: sha('b'), currentHarnessSha: sha('d') });
  const result = await f.run();
  assert.equal(result.conclusion, 'failure');
  assert.match(f.calls.created[0].output.summary, /does not match current Harness dev SHA/);
});

test('failed refresh creates a fresh failed check and preserves the prior revision marker', async () => {
  const previous = {
    id: 123, name: 'Harness freshness', started_at: '2026-12-27T12:00:00Z',
    output: { summary: ['HARNESS_FRESHNESS_V1', 'TARGET_BASE_SHA=' + sha('a'), 'HARNESS_TESTED_SHA=' + sha('b'), 'CURRENT_BASE_SHA=' + sha('a'), 'CURRENT_HARNESS_SHA=' + sha('b')].join('\n') },
  };
  const f = fixture({ existing: [previous], refreshOutcome: 'failure' });
  const result = await f.run();
  assert.equal(result.conclusion, 'failure');
  assert.equal(f.calls.created.length, 1);
  assert.equal(f.calls.updated.length, 0);
  assert.equal(f.calls.created[0].conclusion, 'failure');
  assert.equal(f.calls.created[0].external_id, 'harness-freshness-pr-26-run-100-attempt-1');
  assert.match(f.calls.created[0].output.summary, /CURRENT_HARNESS_SHA=/);
  assert.match(f.calls.created[0].output.summary, /freshness validation failed/);
});

test('valid evidence creates a fresh check for the new validation attempt', async () => {
  const previous = { id: 456, name: 'Harness freshness', started_at: '2026-12-27T12:00:00Z', output: { summary: '' } };
  const f = fixture({ existing: [previous] });
  const result = await f.run();
  assert.equal(result.conclusion, 'success');
  assert.equal(f.calls.created.length, 1);
  assert.equal(f.calls.updated.length, 0);
  assert.equal(f.calls.created[0].external_id, 'harness-freshness-pr-26-run-100-attempt-1');
  assert.match(f.calls.created[0].output.summary, /CURRENT_HARNESS_SHA=/);
});

test('a workflow rerun receives a distinct check identity on the same PR head', async () => {
  const previous = { id: 789, name: 'Harness freshness', started_at: '2026-12-27T12:00:00Z', output: { summary: '' } };
  const f = fixture({ existing: [previous], runId: 101, runAttempt: 2 });
  const result = await f.run();
  assert.equal(result.conclusion, 'success');
  assert.equal(f.calls.created.length, 1);
  assert.equal(f.calls.updated.length, 0);
  assert.equal(f.calls.created[0].external_id, 'harness-freshness-pr-26-run-101-attempt-2');
});

test('missing workflow run identity refuses to publish a non-unique check', async () => {
  const f = fixture({ runId: 0 });
  await assert.rejects(f.run(), /valid workflow run ID and attempt/);
  assert.equal(f.calls.created.length, 0);
  assert.equal(f.calls.updated.length, 0);
});
