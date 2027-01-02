'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { validateStableHarnessRelease, resolveLatestStableHarnessRelease } = require('./resolve-stable-harness-release');
const sha = 'a'.repeat(40);
test('resolves the latest published stable release to its commit', async () => {
  const calls = [];
  const github = { rest: { repos: {
    getLatestRelease: async (args) => { calls.push(['release', args]); return { data: { tag_name: '1.23.0', draft: false, prerelease: false } }; },
    getCommit: async (args) => { calls.push(['commit', args]); return { data: { sha } }; },
  } } };
  assert.deepEqual(await resolveLatestStableHarnessRelease({ github }), { version: '1.23.0', sha });
  assert.deepEqual(calls, [
    ['release', { owner: 'Aeomanate', repo: 'Harness-for-free-ChatGPT' }],
    ['commit', { owner: 'Aeomanate', repo: 'Harness-for-free-ChatGPT', ref: '1.23.0' }],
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
  } } };
  await assert.rejects(resolveLatestStableHarnessRelease({ github }), /tag lookup failed/);
});
