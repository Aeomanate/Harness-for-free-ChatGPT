'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { POLICY_MARKER_PATH, validateStableHarnessRelease, resolveLatestStableHarnessRelease, resolveConsumerHarnessBaseline } = require('./resolve-stable-harness-release');
const sha = 'a'.repeat(40);
test('resolves the latest published stable release to its commit', async () => {
  const calls = [];
  const github = { rest: { repos: {
    getLatestRelease: async (args) => { calls.push(['release', args]); return { data: { tag_name: '1.23.0', draft: false, prerelease: false } }; },
    getCommit: async (args) => { calls.push(['commit', args]); return { data: { sha } }; },
    getContent: async (args) => { calls.push(['policy', args]); return { data: { type: 'file', encoding: 'base64', content: Buffer.from(JSON.stringify({ schema_version: 1, policy: 'stable-release', active: true })).toString('base64') } }; },
  } } };
  assert.deepEqual(await resolveLatestStableHarnessRelease({ github }), { version: '1.23.0', sha, policyActive: true });
  assert.deepEqual(calls, [
    ['release', { owner: 'Aeomanate', repo: 'Harness-for-free-ChatGPT' }],
    ['commit', { owner: 'Aeomanate', repo: 'Harness-for-free-ChatGPT', ref: '1.23.0' }],
    ['policy', { owner: 'Aeomanate', repo: 'Harness-for-free-ChatGPT', path: POLICY_MARKER_PATH, ref: '1.23.0' }],
  ]);
});
test('rejects draft and prerelease metadata', () => {
  assert.throws(() => validateStableHarnessRelease({ tag_name: '1.23.0', draft: true }, { sha }), /published and non-prerelease/);
  assert.throws(() => validateStableHarnessRelease({ tag_name: '1.23.0', prerelease: true }, { sha }), /published and non-prerelease/);
});
test('rejects development and malformed version tags', () => {
  for (const tag_name of ['1.23.20-dev', '1.23.0-rc.1', '1.23.1', 'v1.23.0', '']) {
    assert.throws(() => validateStableHarnessRelease({ tag_name, draft: false, prerelease: false }, { sha }), /invalid stable version tag/);
  }
});
test('rejects a missing or invalid release commit', () => {
  const release = { tag_name: '1.23.0', draft: false, prerelease: false };
  assert.throws(() => validateStableHarnessRelease(release, null), /full commit SHA/);
  assert.throws(() => validateStableHarnessRelease(release, { sha: 'not-a-sha' }), /full commit SHA/);
});
test('fails when GitHub cannot resolve the latest stable release', async () => {
  const github = { rest: { repos: {
    getLatestRelease: async () => ({ data: { tag_name: '1.23.0', draft: false, prerelease: false } }),
    getCommit: async () => { throw new Error('tag lookup failed'); },
    getContent: async () => { throw new Error('marker lookup should not run after tag resolution fails'); },
  } } };
  await assert.rejects(resolveLatestStableHarnessRelease({ github }), /tag lookup failed/);
});

test('keeps pre-policy consumers in legacy mode when the latest stable release has no marker', async () => {
  const github = { rest: { repos: {
    getLatestRelease: async () => ({ data: { tag_name: '1.23.0', draft: false, prerelease: false } }),
    getCommit: async () => ({ data: { sha } }),
    getContent: async () => { throw Object.assign(new Error('Not Found'), { status: 404 }); },
  } } };
  assert.deepEqual(await resolveLatestStableHarnessRelease({ github }), { version: '1.23.0', sha, policyActive: false });
});

test('fails closed when the stable policy marker is malformed', async () => {
  const github = { rest: { repos: {
    getLatestRelease: async () => ({ data: { tag_name: '1.23.0', draft: false, prerelease: false } }),
    getCommit: async () => ({ data: { sha } }),
    getContent: async () => ({ data: { type: 'file', encoding: 'base64', content: Buffer.from('{bad json').toString('base64') } }),
  } } };
  await assert.rejects(resolveLatestStableHarnessRelease({ github }), /invalid JSON/);
});

test('fails closed when stable policy marker lookup fails for reasons other than a missing file', async () => {
  const github = { rest: { repos: {
    getLatestRelease: async () => ({ data: { tag_name: '1.23.0', draft: false, prerelease: false } }),
    getCommit: async () => ({ data: { sha } }),
    getContent: async () => { throw Object.assign(new Error('upstream unavailable'), { status: 500 }); },
  } } };
  await assert.rejects(resolveLatestStableHarnessRelease({ github }), /upstream unavailable/);
});

test('selects the legacy dev baseline while the latest stable release lacks the policy marker', async () => {
  const devSha = 'd'.repeat(40);
  const github = { rest: {
    repos: {
      getLatestRelease: async () => ({ data: { tag_name: '1.23.0', draft: false, prerelease: false } }),
      getCommit: async () => ({ data: { sha } }),
      getContent: async () => { throw Object.assign(new Error('Not Found'), { status: 404 }); },
    },
    git: { getRef: async (args) => {
      assert.deepEqual(args, { owner: 'Aeomanate', repo: 'Harness-for-free-ChatGPT', ref: 'heads/dev' });
      return { data: { object: { sha: devSha } } };
    } },
  } };
  assert.deepEqual(await resolveConsumerHarnessBaseline({ github }), {
    version: 'legacy-dev', sha: devSha, policyActive: false, channel: 'dev',
    stableVersion: '1.23.0', stableSha: sha,
  });
});

test('selects the stable release baseline after the policy marker activates', async () => {
  const calls = [];
  const github = { rest: {
    repos: {
      getLatestRelease: async () => ({ data: { tag_name: '1.24.0', draft: false, prerelease: false } }),
      getCommit: async () => ({ data: { sha } }),
      getContent: async () => ({ data: { type: 'file', encoding: 'base64', content: Buffer.from(JSON.stringify({ schema_version: 1, policy: 'stable-release', active: true })).toString('base64') } }),
    },
    git: { getRef: async () => { calls.push('dev-ref'); throw new Error('dev ref must not be read after activation'); } },
  } };
  assert.deepEqual(await resolveConsumerHarnessBaseline({ github }), {
    version: '1.24.0', sha, policyActive: true, channel: 'stable',
    stableVersion: '1.24.0', stableSha: sha,
  });
  assert.deepEqual(calls, []);
});

test('fails closed when the legacy dev baseline cannot be resolved', async () => {
  const github = { rest: {
    repos: {
      getLatestRelease: async () => ({ data: { tag_name: '1.23.0', draft: false, prerelease: false } }),
      getCommit: async () => ({ data: { sha } }),
      getContent: async () => { throw Object.assign(new Error('Not Found'), { status: 404 }); },
    },
    git: { getRef: async () => ({ data: { object: { sha: 'invalid' } } }) },
  } };
  await assert.rejects(resolveConsumerHarnessBaseline({ github }), /does not resolve to a full commit SHA/);
});

test('keeps the policy activation marker present in every Harness source release', () => {
  const markerPath = path.resolve(__dirname, '../../tools/harness/core/consumer-pin-policy.json');
  const marker = JSON.parse(fs.readFileSync(markerPath, 'utf8'));
  assert.deepEqual(marker, { schema_version: 1, policy: 'stable-release', active: true });
});
