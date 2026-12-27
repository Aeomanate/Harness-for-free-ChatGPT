const test = require('node:test');
const assert = require('node:assert/strict');
const { routeConsumerCi } = require('./route-consumer-ci.js');

test('dev pushes run scan-only freshness checks', () => {
  assert.deepEqual(routeConsumerCi({ eventName: 'push', ref: 'refs/heads/dev', defaultBranch: 'main' }), {
    run: true,
    scanOnly: true,
    message: '[harness-ci] dev push runs current-dev freshness and stale-PR scans only',
  });
});

test('scheduled scans run without repository validation', () => {
  assert.equal(routeConsumerCi({ eventName: 'schedule', ref: '', defaultBranch: 'main' }).scanOnly, true);
});

test('protected default-branch pushes are skipped after pre-merge validation', () => {
  assert.equal(routeConsumerCi({ eventName: 'push', ref: 'refs/heads/main', defaultBranch: 'main' }).run, false);
});

test('standalone feature pushes run fast validation', () => {
  assert.deepEqual(routeConsumerCi({ eventName: 'push', ref: 'refs/heads/feature/task', defaultBranch: 'main' }), {
    run: true,
    scanOnly: false,
    message: '[harness-ci] validate standalone feature-branch push',
  });
});

test('feature pushes owned by an open PR do not duplicate PR validation', () => {
  assert.equal(routeConsumerCi({
    eventName: 'push',
    ref: 'refs/heads/feature/task',
    defaultBranch: 'main',
    associatedPullRequest: true,
  }).run, false);
});

test('pull-request events always enter the validation workflow', () => {
  assert.equal(routeConsumerCi({ eventName: 'pull_request', ref: 'refs/pull/12/merge', defaultBranch: 'main' }).run, true);
  assert.equal(routeConsumerCi({ eventName: 'pull_request', ref: 'refs/pull/12/merge', defaultBranch: 'main' }).scanOnly, false);
});
