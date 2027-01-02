'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { notifyStaleConsumerPrs, refreshOne } = require('./notify-stale-consumer-prs');
const { formatStatusDescription } = require('./publish-harness-freshness');

const sha = (digit) => digit.repeat(40);

function fixture({ targetFiles = [], harnessFiles = [], marker = {} } = {}) {
  const oldBase = sha('1');
  const currentBase = sha('2');
  const testedHarness = sha('3');
  const currentHarness = sha('4');
  const evidence = {
    currentBaseSha: marker.currentBaseSha || oldBase,
    harnessTestedSha: marker.harnessTestedSha || testedHarness,
    currentHarnessSha: marker.currentHarnessSha || testedHarness,
  };
  const existingStatus = {
    id: 7, context: 'Harness freshness', state: 'success', created_at: '2026-12-28T12:00:00Z',
    description: formatStatusDescription('success', evidence),
  };
  const calls = { created: [], comments: [], currentBase, reads: [], warnings: [] };
  const github = {
    rest: {
      repos: {
        listCommitStatusesForRef: async (args) => { calls.reads.push(args); return { data: [existingStatus] }; },
        createCommitStatus: async (args) => { calls.created.push(args); },
        compareCommits: async ({ owner }) => ({
          data: { status: 'ahead', files: owner === 'Aeomanate' ? harnessFiles : targetFiles },
        }),
        getContent: async () => ({ data: { type: 'file', encoding: 'base64', content: Buffer.from('uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/merge-deleter-reusable.yml@stable').toString('base64') } }),
      },
      git: { getRef: async () => ({ data: { object: { sha: calls.currentBase } } }) },
      issues: {
        listComments: async () => ({ data: calls.comments }),
        createComment: async (args) => { calls.comments.push({ body: args.body }); },
      },
    },
    graphql: async () => { throw new Error('Stale notifications must not mutate PR state'); },
  };
  const pr = { number: 17, head: { sha: sha('5') }, base: { ref: 'dev' }, draft: true };
  const core = { info() {}, warning: (message) => calls.warnings.push(message) };
  return { github, pr, core, calls, oldBase, currentBase, testedHarness, currentHarness };
}

test('fails an open PR when the latest stable Harness release advances', async () => {
  const f = fixture({
    targetFiles: [{ filename: 'src/application.cpp' }],
    harnessFiles: [{ filename: 'app/release-metadata.md' }],
  });
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(f.calls.created[0].state, 'failure');
  assert.equal(f.calls.created[0].context, 'Harness freshness');
  assert.equal(f.calls.created[0].sha, f.pr.head.sha);
  assert.equal(f.calls.created[0].description, 'FAIL b=' + f.oldBase + ' t=' + f.testedHarness + ' c=' + f.testedHarness);
  assert.equal(f.calls.comments.length, 1);
});

test('passes when the validated Harness revision matches the latest stable release', async () => {
  const f = fixture({ marker: { harnessTestedSha: sha('4'), currentHarnessSha: sha('4') } });
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(f.calls.created[0].state, 'success');
  assert.equal(f.calls.created[0].description, 'PASS b=' + f.currentBase + ' t=' + f.currentHarness + ' c=' + f.currentHarness);
});

test('a Harness dev-only advance does not stale a consumer pinned to the same stable release', async () => {
  const f = fixture({ marker: { harnessTestedSha: sha('4'), currentHarnessSha: sha('4') } });
  await refreshOne({
    github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr,
    currentHarnessSha: f.currentHarness, currentHarnessVersion: '1.23.0',
  });
  assert.equal(f.calls.created[0].state, 'success');
  assert.equal(f.calls.comments.length, 0);
});

test('preserves the old baseline when a Harness-owned change is found', async () => {
  const f = fixture({ targetFiles: [{ filename: '.ai/workflows/WORKFLOW.md' }] });
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(f.calls.created[0].state, 'failure');
  assert.equal(f.calls.created[0].description, 'FAIL b=' + f.oldBase + ' t=' + f.testedHarness + ' c=' + f.testedHarness);
  assert.equal(f.calls.comments.length, 1);
  assert.equal(f.calls.warnings.length, 1);
});

test('blocks a consumer merge-deleter caller change', async () => {
  const f = fixture({ targetFiles: [{ filename: '.github/workflows/merge-deleter.yml' }] });
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(f.calls.created[0].state, 'failure');
  assert.equal(f.calls.created[0].description, 'FAIL b=' + f.oldBase + ' t=' + f.testedHarness + ' c=' + f.testedHarness);
  assert.equal(f.calls.comments.length, 1);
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
  assert.equal(f.calls.created[0].state, 'failure');
  assert.equal(f.calls.created[0].description, 'FAIL b=' + f.oldBase + ' t=' + f.testedHarness + ' c=' + f.testedHarness);
  assert.equal(f.calls.comments.length, 1);
});

test('fails closed when no prior commit-status evidence exists', async () => {
  const f = fixture();
  f.github.rest.repos.listCommitStatusesForRef = async () => ({ data: [] });
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(f.calls.created[0].state, 'failure');
  assert.equal(f.calls.created[0].description, 'FAIL b=' + f.currentBase + ' t=- c=-');
});

test('scans every eligible open consumer PR and skips only forks', async () => {
  const currentBase = sha('2');
  const testedHarness = sha('3');
  const oldBase = sha('1');
  const prs = [
    { number: 17, head: { sha: sha('5'), ref: 'feature/one', repo: { full_name: 'consumer/ledger' } }, base: { ref: 'dev' }, draft: true },
    { number: 18, head: { sha: sha('6'), ref: 'feature/two', repo: { full_name: 'consumer/ledger' } }, base: { ref: 'dev' }, draft: false },
    { number: 19, head: { sha: sha('7'), ref: 'feature/fork', repo: { full_name: 'fork/ledger' } }, base: { ref: 'dev' }, draft: true },
  ];
  const created = [];
  const description = formatStatusDescription('success', { currentBaseSha: oldBase, harnessTestedSha: testedHarness, currentHarnessSha: testedHarness });
  const github = {
    paginate: async () => prs,
    rest: {
      repos: {
        listCommitStatusesForRef: async () => ({ data: [{ context: 'Harness freshness', state: 'success', created_at: '2026-12-28T12:00:00Z', description }] }),
        createCommitStatus: async (args) => { created.push(args); },
        compareCommits: async () => ({ data: { status: 'ahead', files: [] } }),
      },
      git: { getRef: async () => ({ data: { object: { sha: currentBase } } }) },
      issues: { listComments: async () => ({ data: [] }), createComment: async () => {} },
      pulls: { list: async () => ({ data: prs }) },
    },
  };
  const core = { info() {}, warning() {} };
  await notifyStaleConsumerPrs({
    github, context: { repo: { owner: 'consumer', repo: 'ledger' }, runId: 123, runAttempt: 2 }, core,
    currentHarnessSha: sha('4'),
    currentHarnessVersion: '1.23.0',
    policyActive: true,
  });
  assert.equal(created.length, 2);
  assert.deepEqual(created.map((entry) => entry.sha), [sha('5'), sha('6')]);
  assert.ok(created.every((entry) => entry.state === 'failure'));
  assert.ok(created.every((entry) => entry.target_url === 'https://github.com/consumer/ledger/actions/runs/123/attempts/2'));
});

test('comment listing permission denial does not fail the published consumer freshness status', async () => {
  const f = fixture();
  const denied = Object.assign(new Error('Resource not accessible by integration'), { status: 403 });
  f.github.rest.issues.listComments = async () => { throw denied; };
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(f.calls.created[0].state, 'failure');
  assert.equal(f.calls.comments.length, 0);
  assert.ok(f.calls.warnings.some((message) => /PR #17.*optional comment was not posted.*comment permission/.test(message)));
});

test('comment creation permission denial does not fail the published consumer freshness status', async () => {
  const f = fixture();
  const denied = Object.assign(new Error('Resource not accessible by integration'), { status: 403 });
  f.github.rest.issues.createComment = async () => { throw denied; };
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(f.calls.created[0].state, 'failure');
  assert.equal(f.calls.comments.length, 0);
  assert.ok(f.calls.warnings.some((message) => /PR #17.*optional comment was not posted.*comment permission/.test(message)));
});

test('non-permission comment listing errors still fail after publishing the freshness status', async () => {
  const f = fixture();
  const failure = Object.assign(new Error('upstream unavailable'), { status: 500 });
  f.github.rest.issues.listComments = async () => { throw failure; };
  await assert.rejects(
    refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness }),
    /upstream unavailable/,
  );
  assert.equal(f.calls.created[0].state, 'failure');
  assert.equal(f.calls.warnings.length, 0);
});

test('non-permission comment creation errors still fail after publishing the freshness status', async () => {
  const f = fixture();
  const failure = Object.assign(new Error('upstream unavailable'), { status: 500 });
  f.github.rest.issues.createComment = async () => { throw failure; };
  await assert.rejects(
    refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness }),
    /upstream unavailable/,
  );
  assert.equal(f.calls.created[0].state, 'failure');
  assert.equal(f.calls.warnings.length, 0);
});


test('skips a stale scan result when a newer freshness status arrives during comparison', async () => {
  const f = fixture({ targetFiles: [{ filename: '.ai/workflows/WORKFLOW.md' }] });
  let reads = 0;
  f.github.rest.repos.listCommitStatusesForRef = async () => {
    reads += 1;
    if (reads === 1) return { data: [{ id: 7, context: 'Harness freshness', created_at: '2026-12-28T12:00:00Z', description: formatStatusDescription('success', { currentBaseSha: f.oldBase, harnessTestedSha: f.testedHarness, currentHarnessSha: f.testedHarness }) }] };
    return { data: [{ id: 8, context: 'Harness freshness', created_at: '2026-12-29T12:00:00Z', description: formatStatusDescription('success', { currentBaseSha: f.currentBase, harnessTestedSha: f.currentHarness, currentHarnessSha: f.currentHarness }) }] };
  };
  await refreshOne({ github: f.github, core: f.core, owner: 'consumer', repo: 'ledger', pr: f.pr, currentHarnessSha: f.currentHarness });
  assert.equal(reads, 2);
  assert.equal(f.calls.created.length, 0);
  assert.equal(f.calls.comments.length, 0);
});

test('keeps pre-policy consumer PRs untouched until a stable release activates the policy', async () => {
  let listed = 0;
  const github = { paginate: async () => { listed += 1; return []; }, rest: {} };
  const core = { info() {}, warning() {} };
  const result = await notifyStaleConsumerPrs({
    github,
    context: { repo: { owner: 'consumer', repo: 'ledger' }, runId: 123, runAttempt: 1 },
    core,
    currentHarnessSha: sha('4'),
    currentHarnessVersion: '1.23.0',
    policyActive: false,
  });
  assert.deepEqual(result, { scanned: 0, policyActive: false });
  assert.equal(listed, 0);
});

test('requires an explicit policy activation state before scanning consumers', async () => {
  await assert.rejects(
    notifyStaleConsumerPrs({
      github: { paginate: async () => [] },
      context: { repo: { owner: 'consumer', repo: 'ledger' } },
      core: { info() {}, warning() {} },
      currentHarnessSha: sha('4'),
      currentHarnessVersion: '1.23.0',
    }),
    /policy activation state is required/,
  );
});
