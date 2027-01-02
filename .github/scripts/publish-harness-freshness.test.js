'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { publishHarnessFreshnessStatus, parseStatusDescription, formatStatusDescription } = require('./publish-harness-freshness');

const sha = (digit) => digit.repeat(40);

function fixture({ existing = [], refreshOutcome = 'success', currentBaseSha = sha('a'), harnessTestedSha = sha('b'), currentHarnessSha = sha('b'), runId = 100, runAttempt = 1, pr = { number: 26, head: { sha: sha('c') } } } = {}) {
  const calls = { statuses: [], reads: [] };
  const github = {
    rest: {
      repos: {
        listCommitStatusesForRef: async (args) => { calls.reads.push(args); return { data: existing }; },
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
  assert.equal(status.description, 'PASS b=' + sha('a') + ' t=' + sha('b') + ' c=' + sha('b'));
  assert.ok(status.description.length <= 140);
  assert.match(result.narrative, /passed the freshness gate/);
  assert.equal(f.calls.reads[0].ref, sha('c'));
});

test('missing current Harness SHA publishes failure', async () => {
  const f = fixture({ currentHarnessSha: null });
  const result = await f.run();
  assert.equal(result.state, 'failure');
  assert.equal(f.calls.statuses[0].state, 'failure');
  assert.match(result.narrative, /missing or invalid latest stable Harness release SHA/);
  assert.equal(f.calls.statuses[0].description, 'FAIL b=- t=- c=-');
});

test('tested Harness revision different from latest stable release publishes failure', async () => {
  const f = fixture({ harnessTestedSha: sha('b'), currentHarnessSha: sha('d') });
  const result = await f.run();
  assert.equal(result.state, 'failure');
  assert.match(result.narrative, /does not match latest stable Harness release SHA/);
});

test('failed refresh preserves the previous successful revision marker', async () => {
  const previous = {
    context: 'Harness freshness', state: 'success', created_at: '2026-12-28T12:00:00Z',
    description: 'PASS b=' + sha('1') + ' t=' + sha('2') + ' c=' + sha('2'),
  };
  const f = fixture({ existing: [previous], refreshOutcome: 'failure', currentBaseSha: null, harnessTestedSha: null, currentHarnessSha: null });
  const result = await f.run();
  assert.equal(result.state, 'failure');
  assert.equal(f.calls.statuses[0].description, 'FAIL b=' + sha('1') + ' t=' + sha('2') + ' c=' + sha('2'));
  assert.deepEqual(result.evidence, { TARGET_BASE_SHA: sha('1'), HARNESS_TESTED_SHA: sha('2'), CURRENT_BASE_SHA: sha('1'), CURRENT_HARNESS_SHA: sha('2') });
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

test('status description preserves and parses all three revision fields within GitHub limit', () => {
  const description = formatStatusDescription('success', { currentBaseSha: sha('a'), harnessTestedSha: sha('b'), currentHarnessSha: sha('c') });
  assert.equal(description.length, 133);
  assert.deepEqual(parseStatusDescription(description), {
    TARGET_BASE_SHA: sha('a'), HARNESS_TESTED_SHA: sha('b'), CURRENT_BASE_SHA: sha('a'), CURRENT_HARNESS_SHA: sha('c'),
  });
  assert.equal(parseStatusDescription('FAIL b=' + sha('a') + ' t=- c=' + sha('c')), null);
});


test('failed evidence without a previous marker cannot become a future freshness baseline', async () => {
  const f = fixture({ harnessTestedSha: sha('b'), currentHarnessSha: sha('d') });
  const result = await f.run();
  assert.equal(result.state, 'failure');
  assert.equal(f.calls.statuses[0].description, 'FAIL b=- t=- c=-');
  assert.equal(parseStatusDescription(f.calls.statuses[0].description), null);
});
