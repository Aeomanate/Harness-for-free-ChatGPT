'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { shouldRunValidation } = require('./should-run-validation.js');

test('protected long-lived branch pushes run maintenance scans only', () => {
  assert.equal(shouldRunValidation({ eventName: 'push', ref: 'refs/heads/dev' }), false);
  assert.equal(shouldRunValidation({ eventName: 'push', ref: 'refs/heads/main' }), false);
});

test('short-lived branch pushes retain validation', () => {
  assert.equal(shouldRunValidation({ eventName: 'push', ref: 'refs/heads/feature/work' }), true);
  assert.equal(shouldRunValidation({ eventName: 'push', ref: 'refs/heads/audit/review' }), true);
});

test('pull-request events retain validation for all branch directions', () => {
  assert.equal(shouldRunValidation({ eventName: 'pull_request', ref: 'refs/pull/1/merge' }), true);
  assert.equal(shouldRunValidation({ eventName: 'pull_request', ref: 'refs/pull/2/merge' }), true);
});

test('non-validation events do not start repository validation', () => {
  assert.equal(shouldRunValidation({ eventName: 'schedule', ref: 'refs/heads/dev' }), false);
  assert.equal(shouldRunValidation({ eventName: 'workflow_dispatch', ref: 'refs/heads/feature/work' }), false);
});
