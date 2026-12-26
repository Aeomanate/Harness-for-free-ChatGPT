'use strict';

const assert = require('node:assert/strict');
const { notifyStaleConsumerPrs } = require('../../../.github/scripts/notify-stale-consumer-prs.js');
const { notifyStaleHarnessPrs } = require('../../../.github/scripts/notify-stale-harness-prs.js');

const owner = 'Aeomanate';
const consumerRepo = 'Docs';
const harnessRepo = 'Harness-for-free-ChatGPT';
const consumerFullName = owner + '/' + consumerRepo;
const harnessFullName = owner + '/' + harnessRepo;
const mainSha = 'a'.repeat(40);
const devSha = 'b'.repeat(40);
const oldBaseSha = 'c'.repeat(40);
const staleHeadSha = 'd'.repeat(40);
const featureHeadSha = 'e'.repeat(40);
const stableHarnessSha = 'f'.repeat(40);
const changedPath = '.ai/workflows/WORKFLOW.md';

function marker() {
  return [
    'HARNESS_FRESHNESS_V1',
    'TARGET_BASE_SHA=' + oldBaseSha,
    'HARNESS_TESTED_SHA=' + stableHarnessSha,
    'CURRENT_BASE_SHA=' + oldBaseSha,
    'CURRENT_HARNESS_SHA=' + stableHarnessSha,
  ].join('\n');
}

function makePr(number, headRef, headSha, baseSha = devSha, fullName = consumerFullName) {
  return {
    number,
    draft: true,
    head: { ref: headRef, sha: headSha, repo: { full_name: fullName } },
    base: { ref: 'dev', sha: baseSha },
  };
}

function mockGitHub({ prs, refs, previousChecks = false }) {
  const state = { created: [], updated: [], comments: [], comparisons: [] };
  const github = {
    paginate: async () => prs,
    graphql: async () => ({}),
    rest: {
      git: {
        getRef: async ({ ref }) => {
          if (!refs[ref]) throw new Error('missing ref ' + ref);
          return { data: { object: { sha: refs[ref] } } };
        },
      },
      pulls: {
        list: async () => ({ data: prs }),
        get: async ({ pull_number }) => ({ data: prs.find((pr) => pr.number === pull_number) }),
      },
      checks: {
        listForRef: async ({ ref }) => ({
          data: {
            check_runs: previousChecks
              ? [{ id: ref, name: 'Harness freshness', completed_at: '2026-12-01T00:00:00Z', output: { summary: marker() } }]
              : [],
          },
        }),
        create: async (args) => { state.created.push(args); return { data: args }; },
        update: async (args) => { state.updated.push(args); return { data: args }; },
      },
      repos: {
        compareCommits: async ({ base, head }) => {
          state.comparisons.push({ base, head });
          return {
            data: {
              status: 'ahead',
              merge_base_commit: { sha: oldBaseSha },
              files: [{ filename: changedPath }],
            },
          };
        },
        getContent: async () => ({
          data: { type: 'file', encoding: 'base64', content: Buffer.from('name: application workflow').toString('base64') },
        }),
      },
      issues: {
        listComments: async () => ({ data: [] }),
        createComment: async (args) => { state.comments.push(args); return { data: args }; },
      },
    },
  };
  return { github, state };
}

async function testConsumerScanner() {
  const prs = [
    makePr(1, 'main', mainSha),
    makePr(2, 'main', staleHeadSha),
    makePr(3, 'feature/task', featureHeadSha),
  ];
  const { github, state } = mockGitHub({
    prs,
    refs: { 'heads/main': mainSha, 'heads/dev': devSha },
    previousChecks: true,
  });
  await notifyStaleConsumerPrs({
    github,
    context: { repo: { owner, repo: consumerRepo } },
    core: { info() {}, warning() {} },
    currentHarnessSha: stableHarnessSha,
    syncHeadRef: 'main',
    syncBaseRef: 'dev',
  });
  assert.equal(state.updated.length, 3);
  assert.equal(state.updated.find((check) => check.check_run_id === mainSha)?.conclusion, 'success',
    'exact current main-to-dev sync PR should remain current');
  assert.equal(state.updated.find((check) => check.check_run_id === staleHeadSha)?.conclusion, 'failure',
    'stale main-to-dev PR must fail freshness');
  assert.equal(state.updated.find((check) => check.check_run_id === featureHeadSha)?.conclusion, 'failure',
    'ordinary feature PR must fail when target Harness instructions changed');
  assert.equal(state.comparisons.length, 2, 'only stale sync and feature PRs should compare target paths');
  assert.equal(state.comments.length, 2, 'only stale sync and feature PRs should be notified');
}

async function testHarnessScanner() {
  const prs = [
    makePr(11, 'main', mainSha, devSha, harnessFullName),
    makePr(12, 'main', staleHeadSha, devSha, harnessFullName),
    makePr(13, 'feature/task', featureHeadSha, devSha, harnessFullName),
  ];
  const { github, state } = mockGitHub({
    prs,
    refs: { 'heads/main': mainSha, 'heads/dev': devSha },
    previousChecks: false,
  });
  await notifyStaleHarnessPrs({
    github,
    context: { repo: { owner, repo: harnessRepo } },
    core: { info() {}, warning() {} },
  });
  assert.equal(state.created.length, 2, 'exact current main-to-dev sync must be skipped; stale sync and feature PRs must fail');
  assert.equal(state.created.every((check) => check.conclusion === 'failure'), true);
  assert.equal(state.comments.length, 2);
  assert.equal(state.comparisons.length, 4, 'only stale sync and feature PRs should compare Harness paths');
}

async function main() {
  await testConsumerScanner();
  await testHarnessScanner();
  process.stdout.write('[harness-freshness] exact synchronization PR scanner tests passed\n');
}

main().catch((error) => {
  process.stderr.write('[harness-freshness] scanner test failed: ' + error.stack + '\n');
  process.exitCode = 1;
});
