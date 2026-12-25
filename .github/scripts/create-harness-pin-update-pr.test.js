'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { createHarnessPinUpdatePr } = require('./create-harness-pin-update-pr');

const sha = (digit) => digit.repeat(40);

function fixture({ currentPin = sha('2'), stableSha = sha('3'), source = null, secondarySource = null, existingBranch = false, existingPull = null } = {}) {
  const caller = source || [
    'name: Consumer CI',
    'on:',
    '  push:',
    '    branches:',
    "      - '**'",
    "      - '!main'",
    '  pull_request:',
    '    types: [opened, synchronize, reopened, ready_for_review]',
    '  workflow_dispatch:',
    '  schedule:',
    "    - cron: '0 4 * * *'",
    'permissions:',
    '  contents: write',
    '  pull-requests: write',
    '  checks: write',
    '  issues: write',
    '  actions: write',
    'jobs:',
    '  harness:',
    '    uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/consumer-ci.yml@1.4.0',
    '',
  ].join('\n');
  const secondary = secondarySource || [
    'name: Secondary',
    'jobs:',
    '  harness:',
    '    uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/merge-deleter-reusable.yml@main',
  ].join('\\n');
  const calls = { tree: null, createdRef: false, updatedRef: null, pull: null, updatedPull: null, graphql: null, dispatches: [], updatedCallers: [] };
  const github = {
    rest: {
      repos: {
        get: async () => ({ data: { default_branch: 'main' } }),
        getContent: async ({ path }) => {
          const source = path.endsWith('secondary.yml') ? secondary : caller;
          return { data: { type: 'file', encoding: 'base64', content: Buffer.from(source).toString('base64') } };
        },
      },
      git: {
        getRef: async ({ ref }) => {
          if (ref === 'heads/main') return { data: { object: { sha: sha('1') } } };
          if (existingBranch) return { data: { object: { sha: sha('9') } } };
          const error = new Error('missing automation branch');
          error.status = 404;
          throw error;
        },
        getCommit: async () => ({ data: { tree: { sha: sha('4') } } }),
        getTree: async () => ({ data: { truncated: false, tree: [
          { path: '.harness', type: 'commit', mode: '160000', sha: currentPin },
          { path: '.github/workflows/ci.yml', type: 'blob', mode: '100644' },
          { path: '.github/workflows/secondary.yml', type: 'blob', mode: '100644' },
        ] } }),
        createBlob: async ({ content }) => {
          calls.updatedCallers.push(content);
          return { data: { sha: sha(String(5 + calls.updatedCallers.length)) } };
        },
        createTree: async (args) => {
          calls.tree = args;
          return { data: { sha: sha('7') } };
        },
        createCommit: async () => ({ data: { sha: sha('8') } }),
        createRef: async () => { calls.createdRef = true; },
        updateRef: async (args) => { calls.updatedRef = args; },
      },
      pulls: {
        list: async () => ({ data: existingPull ? [existingPull] : [] }),
        create: async (args) => { calls.pull = args; return { data: { number: 42 } }; },
        update: async (args) => { calls.updatedPull = args; },
      },
      actions: {
        createWorkflowDispatch: async (args) => { calls.dispatches.push(args); },
      },
    },
    graphql: async (query, variables) => { calls.graphql = { query, variables }; return {}; },
  };
  const context = { repo: { owner: 'consumer', repo: 'ledger' }, payload: {}, ref: 'refs/heads/main' };
  const core = { info() {}, warning() {} };
  return { github, context, core, calls, stableSha };
}

test('accepts documented write permissions and creates a stable pin PR', async () => {
  const f = fixture();
  await createHarnessPinUpdatePr({ ...f, harnessDir: '.harness', stableSha: f.stableSha });
  assert.equal(f.calls.createdRef, true);
  assert.equal(f.calls.pull.draft, true);
  assert.equal(f.calls.pull.base, 'main');
  assert.equal(f.calls.tree.tree.some((entry) => entry.path === '.harness' && entry.sha === f.stableSha), true);
  assert.equal(f.calls.updatedCallers.length, 2);
  assert.equal(f.calls.updatedCallers.some((content) => content.includes('merge-deleter-reusable.yml@stable')), true);
  assert.equal(f.calls.tree.tree.some((entry) => entry.path === '.github/workflows/secondary.yml'), true);
  assert.equal(f.calls.dispatches.length, 1);
});

test('rejects a caller missing a required write permission', async () => {
  const f = fixture({ source: [
    'on:', '  push:', '    branches: [dev]', '  pull_request:', '    types: [synchronize]', '  workflow_dispatch:', '  schedule:', 'permissions:',
    '  contents: write', '  pull-requests: write', '  checks: write', '  issues: write',
    'jobs:', '  harness:',
    '    uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/consumer-ci.yml@1.4.0',
  ].join('\n') });
  await assert.rejects(
    createHarnessPinUpdatePr({ ...f, harnessDir: '.harness', stableSha: f.stableSha }),
    /must grant contents, pull-requests, checks, issues and actions write permissions/
  );
  assert.equal(f.calls.createdRef, false);
  assert.equal(f.calls.pull, null);
});

test('does not create a PR when the gitlink and all callers already use stable', async () => {
  const source = [
    'on:', '  push:', '    branches: [dev]', '  pull_request:', '    types: [synchronize]', '  workflow_dispatch:', '  schedule:', 'permissions:',
    '  contents: write', '  pull-requests: write', '  checks: write', '  issues: write', '  actions: write',
    'jobs:', '  harness:',
    '    uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/consumer-ci.yml@stable',
  ].join('\n');
  const secondarySource = [
    'name: Secondary', 'jobs:', '  harness:',
    '    uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/merge-deleter-reusable.yml@stable',
  ].join('\\n');
  const f = fixture({ currentPin: sha('3'), source, secondarySource });
  await createHarnessPinUpdatePr({ ...f, harnessDir: '.harness', stableSha: f.stableSha });
  assert.equal(f.calls.createdRef, false);
  assert.equal(f.calls.pull, null);
  assert.equal(f.calls.dispatches.length, 0);
});

test('refreshes an existing pin PR and returns it to draft after updating the branch', async () => {
  const f = fixture({
    existingBranch: true,
    existingPull: { number: 42, node_id: 'PR_node_42', draft: false },
  });
  await createHarnessPinUpdatePr({ ...f, harnessDir: '.harness', stableSha: f.stableSha });
  assert.equal(f.calls.updatedRef.force, true);
  assert.equal(f.calls.updatedPull.pull_number, 42);
  assert.match(f.calls.updatedPull.body, new RegExp(f.stableSha));
  assert.equal(f.calls.graphql.variables.pullRequestId, 'PR_node_42');
  assert.match(f.calls.graphql.query, /convertPullRequestToDraft/);
  assert.equal(f.calls.dispatches.length, 1);
});

test('rejects a consumer caller whose push filter excludes dev', async () => {
  const source = [
    'on:', '  push:', '    branches: [main]',
    '  pull_request:', '    types: [synchronize]',
    '  workflow_dispatch:', '  schedule:',
    'permissions:', '  contents: write', '  pull-requests: write', '  checks: write', '  issues: write', '  actions: write',
    'jobs:', '  harness:',
    '    uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/consumer-ci.yml@1.4.0',
  ].join('\n');
  const f = fixture({ source });
  await assert.rejects(
    createHarnessPinUpdatePr({ ...f, harnessDir: '.harness', stableSha: f.stableSha }),
    /must include a push trigger that includes dev/
  );
  assert.equal(f.calls.createdRef, false);
  assert.equal(f.calls.pull, null);
});

test('rejects a consumer caller without pull_request validation', async () => {
  const source = [
    'on:', '  push:', '    branches: [dev]',
    '  schedule:', '  workflow_dispatch:',
    'permissions:', '  contents: write', '  pull-requests: write', '  checks: write', '  issues: write', '  actions: write',
    'jobs:', '  harness:',
    '    uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/consumer-ci.yml@1.4.0',
  ].join('\n');
  const f = fixture({ source });
  await assert.rejects(
    createHarnessPinUpdatePr({ ...f, harnessDir: '.harness', stableSha: f.stableSha }),
    /must include a pull_request trigger/
  );
});

test('rejects custom pull_request types without synchronize', async () => {
  const source = [
    'on:', '  push:', '    branches: [dev]',
    '  pull_request:', '    types: [opened, reopened]',
    '  schedule:', '  workflow_dispatch:',
    'permissions:', '  contents: write', '  pull-requests: write', '  checks: write', '  issues: write', '  actions: write',
    'jobs:', '  harness:',
    '    uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/consumer-ci.yml@1.4.0',
  ].join('\n');
  const f = fixture({ source });
  await assert.rejects(
    createHarnessPinUpdatePr({ ...f, harnessDir: '.harness', stableSha: f.stableSha }),
    /must include synchronize in pull_request types/
  );
});

test('accepts CRLF consumer caller workflow files', async () => {
  const source = [
    'on:', '  push:', '    branches: [dev]',
    '  pull_request:', '    types: [synchronize]',
    '  workflow_dispatch:', '  schedule:',
    'permissions:', '  contents: write', '  pull-requests: write', '  checks: write', '  issues: write', '  actions: write',
    'jobs:', '  harness:',
    '    uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/consumer-ci.yml@1.4.0',
  ].join('\r\n');
  const f = fixture({ source });
  await createHarnessPinUpdatePr({ ...f, harnessDir: '.harness', stableSha: f.stableSha });
  assert.equal(f.calls.createdRef, true);
  assert.equal(f.calls.pull.draft, true);
  assert.equal(f.calls.updatedCallers.length, 2);
});

test('rejects a wildcard push filter that explicitly excludes dev', async () => {
  const source = [
    'on:', '  push:', '    branches:', "      - '**'", "      - '!dev'",
    '  pull_request:', '    types: [synchronize]', '  workflow_dispatch:', '  schedule:',
    'permissions:', '  contents: write', '  pull-requests: write', '  checks: write', '  issues: write', '  actions: write',
    'jobs:', '  harness:',
    '    uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/consumer-ci.yml@1.4.0',
  ].join('\n');
  const f = fixture({ source });
  await assert.rejects(
    createHarnessPinUpdatePr({ ...f, harnessDir: '.harness', stableSha: f.stableSha }),
    /must include a push trigger that includes dev/
  );
});

test('accepts an explicit dev branch alongside other branches', async () => {
  const source = [
    'on:', '  push:', '    branches: [main, dev]',
    '  pull_request:', '    types: [synchronize]', '  workflow_dispatch:', '  schedule:',
    'permissions:', '  contents: write', '  pull-requests: write', '  checks: write', '  issues: write', '  actions: write',
    'jobs:', '  harness:',
    '    uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/consumer-ci.yml@1.4.0',
  ].join('\n');
  const f = fixture({ source });
  await createHarnessPinUpdatePr({ ...f, harnessDir: '.harness', stableSha: f.stableSha });
  assert.equal(f.calls.createdRef, true);
});

test('rejects unsafe Harness paths before creating refs', async () => {
  const f = fixture();
  await assert.rejects(
    createHarnessPinUpdatePr({ ...f, harnessDir: '.harness\\..\\other', stableSha: f.stableSha }),
    /Harness submodule path is unsafe/
  );
  assert.equal(f.calls.createdRef, false);
});

test('rejects unsafe configured pin-update base refs', async () => {
  const f = fixture();
  await assert.rejects(
    createHarnessPinUpdatePr({ ...f, harnessDir: '.harness', stableSha: f.stableSha, configuredBase: "dev'; throw new Error('injected')" }),
    /Consumer pin-update base branch is unsafe/
  );
  assert.equal(f.calls.createdRef, false);
});
