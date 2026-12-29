'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { publishHarnessFreshnessStatus } = require('./publish-harness-freshness');

const sha = (digit) => digit.repeat(40);

function fixture({ refreshOutcome = 'success', currentBaseSha = sha('a'), harnessTestedSha = sha('b'), currentHarnessSha = sha('b'), runId = 100, runAttempt = 1, pr = { number: 26, head: { sha: sha('c') } } = {}) {
  const calls = { statuses: [] };
  const github = {
    rest: {
      repos: {
        createCommitStatus: async (args) => {
          calls.statuses.push(args);
          return { data: { id: calls.statuses.length, ...args } };
        },
      },
    },
  };
  const args = { github, owner: 'Aeomanate', repo: 'Klawing', pr, refreshOutcome, currentBaseSha, harnessTestedSha, currentHarnessSha, runId, runAttempt };
  return { calls, args, run: () => publishHarnessFreshnessStatus(args) };
}

test('complete matching revision evidence publishes success for the exact PR head and required context', async () => {
  const f = fixture();
  const result = await f.run();
  const status = f.calls.statuses[0];
  assert.equal(result.state, 'success');
  assert.equal(status.sha, sha('c'));
  assert.equal(status.context, 'Harness freshness');
  assert.equal(status.state, 'success');
  assert.equal(status.target_url, 'https://github.com/Aeomanate/Klawing/actions/runs/100/attempts/1');
  assert.ok(status.description.length <= 140);
  assert.match(result.narrative, /passed the freshness gate/);
  assert.ok(result.fields.includes('CURRENT_HARNESS_SHA=' + sha('b')));
});

test('missing current Harness SHA publishes failure', async () => {
  const f = fixture({ currentHarnessSha: null });
  const result = await f.run();
  assert.equal(result.state, 'failure');
  assert.equal(f.calls.statuses[0].state, 'failure');
  assert.match(result.narrative, /missing or invalid current Harness dev SHA/);
  assert.ok(!result.fields.some((line) => line.includes('undefined')));
});

test('tested Harness revision different from current dev publishes failure', async () => {
  const f = fixture({ harnessTestedSha: sha('b'), currentHarnessSha: sha('d') });
  const result = await f.run();
  assert.equal(result.state, 'failure');
  assert.match(result.narrative, /does not match current Harness dev SHA/);
});

test('failed refresh publishes failure and preserves available evidence in workflow diagnostics', async () => {
  const f = fixture({ refreshOutcome: 'failure' });
  const result = await f.run();
  assert.equal(result.state, 'failure');
  assert.match(result.description, /refresh the PR branch/);
  assert.match(result.narrative, /refresh or freshness validation failed/);
  assert.ok(result.fields.includes('CURRENT_HARNESS_SHA=' + sha('b')));
});

test('missing base or tested revision fails closed', async () => {
  const f = fixture({ currentBaseSha: null, harnessTestedSha: 'invalid' });
  const result = await f.run();
  assert.equal(result.state, 'failure');
  assert.match(result.narrative, /current base SHA/);
  assert.match(result.narrative, /tested Harness SHA/);
});

test('repeated attempts publish the same status context on the same head', async () => {
  const f = fixture();
  await f.run();
  f.args.runId = 101;
  f.args.runAttempt = 2;
  await f.run();
  assert.equal(f.calls.statuses.length, 2);
  assert.deepEqual(f.calls.statuses.map((status) => status.context), ['Harness freshness', 'Harness freshness']);
  assert.deepEqual(f.calls.statuses.map((status) => status.sha), [sha('c'), sha('c')]);
  assert.deepEqual(f.calls.statuses.map((status) => status.target_url), [
    'https://github.com/Aeomanate/Klawing/actions/runs/100/attempts/1',
    'https://github.com/Aeomanate/Klawing/actions/runs/101/attempts/2',
  ]);
});

test('invalid PR head refuses to publish a status', async () => {
  const f = fixture({ pr: { number: 26, head: { sha: 'bad' } } });
  await assert.rejects(f.run(), /valid head SHA/);
  assert.equal(f.calls.statuses.length, 0);
});

test('missing workflow run identity refuses to publish a status without an evidence link', async () => {
  const f = fixture({ runId: 0 });
  await assert.rejects(f.run(), /valid run ID and attempt/);
  assert.equal(f.calls.statuses.length, 0);
});
