'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { resolvePrContext } = require('./resolve-pr-context.js');

function makePr(overrides = {}) {
  return {
    number: 41,
    state: 'open',
    merged: false,
    draft: false,
    body: 'PR body',
    base: { sha: 'a'.repeat(40), ref: 'dev' },
    head: { sha: 'b'.repeat(40), ref: 'feature/example' },
    ...overrides,
  };
}

function makeHarness() {
  const outputs = [];
  const logs = [];
  const writes = [];
  const calls = [];
  const getCalls = [];
  const core = {
    setOutput: (name, value) => outputs.push([name, value]),
    info: (message) => logs.push(message),
  };
  const github = {
    rest: {
      pulls: {
        get: async (args) => {
          getCalls.push(args);
          return { data: null };
        },
        list: async (args) => {
          calls.push(args);
          return { data: [] };
        },
      },
    },
  };
  const writeFileSync = (...args) => writes.push(args);
  return { outputs, logs, writes, calls, getCalls, core, github, writeFileSync };
}

function makeContext(pull_request, ref = 'refs/heads/feature/example') {
  return {
    repo: { owner: 'Aeomanate', repo: 'Harness-for-free-ChatGPT' },
    payload: pull_request ? { pull_request } : {},
    ref,
  };
}

test('open PR event publishes its exact context and body file', async () => {
  const h = makeHarness();
  const pr = makePr();
  const result = await resolvePrContext({
    github: h.github,
    context: makeContext(pr),
    core: h.core,
    runnerTemp: '/tmp',
    writeFileSync: h.writeFileSync,
  });
  assert.equal(result, pr);
  assert.deepEqual(h.outputs, [
    ['number', '41'],
    ['base_sha', 'a'.repeat(40)],
    ['base_ref', 'dev'],
    ['head_sha', 'b'.repeat(40)],
    ['head_ref', 'feature/example'],
    ['draft', 'false'],
    ['body_file', '/tmp/pr-body.md'],
  ]);
  assert.deepEqual(h.writes, [['/tmp/pr-body.md', 'PR body', 'utf8']]);
  assert.equal(h.calls.length, 0);
});

test('closed PR event is ignored without writing a body file', async () => {
  const h = makeHarness();
  const pr = makePr({ state: 'closed', merged: false });
  const result = await resolvePrContext({
    github: h.github,
    context: makeContext(pr),
    core: h.core,
    runnerTemp: '/tmp',
    writeFileSync: h.writeFileSync,
  });
  assert.equal(result, null);
  assert.deepEqual(h.outputs, [['number', '']]);
  assert.equal(h.writes.length, 0);
  assert.equal(h.calls.length, 0);
});

test('merged PR is ignored even if its payload state is open', async () => {
  const h = makeHarness();
  const pr = makePr({ merged: true });
  const result = await resolvePrContext({
    github: h.github,
    context: makeContext(pr),
    core: h.core,
    runnerTemp: '/tmp',
    writeFileSync: h.writeFileSync,
  });
  assert.equal(result, null);
  assert.deepEqual(h.outputs, [['number', '']]);
  assert.equal(h.writes.length, 0);
});

test('PR event resolves by root payload number when nested object is absent', async () => {
  const h = makeHarness();
  const pr = makePr();
  h.github.rest.pulls.get = async (args) => {
    h.getCalls.push(args);
    return { data: pr };
  };
  const context = {
    repo: { owner: 'Aeomanate', repo: 'Harness-for-free-ChatGPT' },
    payload: { number: 41 },
    ref: 'refs/pull/41/merge',
  };
  const result = await resolvePrContext({
    github: h.github,
    context,
    core: h.core,
    runnerTemp: '/tmp',
    writeFileSync: h.writeFileSync,
  });
  assert.equal(result, pr);
  assert.deepEqual(h.getCalls, [{
    owner: 'Aeomanate',
    repo: 'Harness-for-free-ChatGPT',
    pull_number: 41,
  }]);
  assert.equal(h.calls.length, 0);
  assert.equal(h.outputs[0][1], '41');
});

test('push resolves an associated open PR for the pushed branch', async () => {
  const h = makeHarness();
  const pr = makePr();
  h.github.rest.pulls.list = async (args) => {
    h.calls.push(args);
    return { data: [pr] };
  };
  const result = await resolvePrContext({
    github: h.github,
    context: makeContext(null),
    core: h.core,
    runnerTemp: '/tmp',
    writeFileSync: h.writeFileSync,
  });
  assert.equal(result, pr);
  assert.deepEqual(h.calls, [{
    owner: 'Aeomanate',
    repo: 'Harness-for-free-ChatGPT',
    state: 'open',
    head: 'Aeomanate:feature/example',
  }]);
  assert.equal(h.outputs[0][1], '41');
});

test('push without an open PR leaves the context empty', async () => {
  const h = makeHarness();
  const result = await resolvePrContext({
    github: h.github,
    context: makeContext(null),
    core: h.core,
    runnerTemp: '/tmp',
    writeFileSync: h.writeFileSync,
  });
  assert.equal(result, null);
  assert.deepEqual(h.outputs, [['number', '']]);
  assert.equal(h.calls.length, 1);
  assert.equal(h.writes.length, 0);
});
