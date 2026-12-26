'use strict';

const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { createRequire } = require('node:module');
const test = require('node:test');
const assert = require('node:assert/strict');
const { routeConsumerCiEvent } = require('./route-consumer-ci-event.js');

function createHarness({ eventName, ref, defaultBranch = 'main', pullRequests = [], lookupError = null }) {
  const outputs = {};
  const messages = [];
  const calls = [];
  const context = {
    eventName,
    ref,
    repo: { owner: 'Aeomanate', repo: 'Klawing' },
    payload: { repository: { default_branch: defaultBranch } },
  };
  const github = {
    rest: {
      pulls: {
        list: async (args) => {
          calls.push(args);
          if (lookupError) throw lookupError;
          return { data: pullRequests };
        },
      },
    },
  };
  const core = {
    setOutput: (key, value) => { outputs[key] = value; },
    info: (message) => { messages.push(message); },
  };
  return { context, github, core, outputs, messages, calls };
}

test('consumer workspace loads the router from the exact Harness checkout path', () => {
  const workspace = fs.mkdtempSync(path.join(os.tmpdir(), 'consumer-harness-router-'));
  try {
    const sourceScripts = path.join(workspace, '.harness-workflow', '.github', 'scripts');
    fs.mkdirSync(sourceScripts, { recursive: true });
    fs.copyFileSync(path.join(__dirname, 'route-consumer-ci-event.js'), path.join(sourceScripts, 'route-consumer-ci-event.js'));
    fs.copyFileSync(path.join(__dirname, 'route-consumer-ci.js'), path.join(sourceScripts, 'route-consumer-ci.js'));
    const consumerRequire = createRequire(path.join(workspace, 'consumer-entry.js'));
    const loaded = consumerRequire('./.harness-workflow/.github/scripts/route-consumer-ci-event.js');
    assert.equal(typeof loaded.routeConsumerCiEvent, 'function');
    assert.equal(fs.existsSync(path.join(workspace, '.github', 'scripts')), false);
  } finally {
    fs.rmSync(workspace, { recursive: true, force: true });
  }
});

test('dev pushes run scan-only without querying open PRs', async () => {
  const h = createHarness({ eventName: 'push', ref: 'refs/heads/dev' });
  const route = await routeConsumerCiEvent(h);
  assert.deepEqual(route, { run: true, scanOnly: true, message: '[harness-ci] dev push runs current-dev freshness and stale-PR scans only' });
  assert.equal(h.calls.length, 0);
  assert.equal(h.outputs.run, 'true');
  assert.equal(h.outputs.scan_only, 'true');
});

test('scheduled scans run scan-only without querying open PRs', async () => {
  const h = createHarness({ eventName: 'schedule', ref: '' });
  const route = await routeConsumerCiEvent(h);
  assert.equal(route.run, true);
  assert.equal(route.scanOnly, true);
  assert.equal(h.calls.length, 0);
});

test('default-branch pushes are skipped without querying open PRs', async () => {
  const h = createHarness({ eventName: 'push', ref: 'refs/heads/main', defaultBranch: 'main' });
  const route = await routeConsumerCiEvent(h);
  assert.equal(route.run, false);
  assert.equal(h.calls.length, 0);
});

test('standalone feature pushes query open PRs and retain validation', async () => {
  const h = createHarness({ eventName: 'push', ref: 'refs/heads/feature/task' });
  const route = await routeConsumerCiEvent(h);
  assert.equal(route.run, true);
  assert.equal(route.scanOnly, false);
  assert.deepEqual(h.calls, [{
    owner: 'Aeomanate',
    repo: 'Klawing',
    state: 'open',
    head: 'Aeomanate:feature/task',
    per_page: 100,
  }]);
});

test('same-repository feature PRs suppress duplicate push validation', async () => {
  const h = createHarness({
    eventName: 'push',
    ref: 'refs/heads/feature/task',
    pullRequests: [{ head: { ref: 'feature/task', repo: { full_name: 'Aeomanate/Klawing' } } }],
  });
  const route = await routeConsumerCiEvent(h);
  assert.equal(route.run, false);
  assert.equal(route.scanOnly, false);
});

test('fork PRs do not suppress the consumer repository push', async () => {
  const h = createHarness({
    eventName: 'push',
    ref: 'refs/heads/feature/task',
    pullRequests: [{ head: { ref: 'feature/task', repo: { full_name: 'other/Klawing' } } }],
  });
  const route = await routeConsumerCiEvent(h);
  assert.equal(route.run, true);
});

test('pull-request events validate without branch lookup', async () => {
  const h = createHarness({ eventName: 'pull_request', ref: 'refs/pull/12/merge' });
  const route = await routeConsumerCiEvent(h);
  assert.equal(route.run, true);
  assert.equal(route.scanOnly, false);
  assert.equal(h.calls.length, 0);
});

test('failed open-PR lookup fails closed', async () => {
  const h = createHarness({
    eventName: 'push',
    ref: 'refs/heads/feature/task',
    lookupError: new Error('API unavailable'),
  });
  await assert.rejects(routeConsumerCiEvent(h), /API unavailable/);
});

test('push events without a branch ref fail closed', async () => {
  const h = createHarness({ eventName: 'push', ref: 'refs/pull/12/merge' });
  await assert.rejects(routeConsumerCiEvent(h), /refs\/heads branch/);
});
