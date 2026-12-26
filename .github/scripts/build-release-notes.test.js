'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { buildReleaseNotes } = require('./build-release-notes');
function pr(number, sha, overrides = {}) {
  return {
    number, title: 'Feature ' + number, url: 'https://github.com/example/harness/pull/' + number,
    baseRefName: 'dev', mergedAt: '2026-12-26T10:00:00Z', mergeCommit: { oid: sha },
    body: '## Problem\n\nSolves issue ' + number + '.\n\n## Impact\n\nImproves the workflow.\n\n## Execution / implementation\n\nDetails.',
    ...overrides
  };
}
test('development notes resolve the exact merged PR', () => {
  const notes = buildReleaseNotes({ mode: 'dev', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a')] });
  assert.match(notes, /Development change/);
  assert.match(notes, /#12 — Feature 12/);
  assert.match(notes, /Solves issue 12\. Improves the workflow\./);
});
test('stable notes summarize all development PRs in merge order', () => {
  const notes = buildReleaseNotes({ mode: 'stable', mergeShas: ['merge-b', 'merge-c'], prs: [pr(13, 'merge-c'), pr(12, 'merge-b')] });
  assert.ok(notes.indexOf('#12') < notes.indexOf('#13'));
  assert.match(notes, /Changes included in this stable release/);
});
test('missing or ambiguous PR metadata fails', () => {
  assert.throws(() => buildReleaseNotes({ mode: 'dev', mergeShas: ['missing'], prs: [] }), /found 0/);
  assert.throws(() => buildReleaseNotes({ mode: 'dev', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a'), pr(13, 'merge-a')] }), /found 2/);
});
test('both Problem and Impact sections are mandatory', () => {
  assert.throws(() => buildReleaseNotes({ mode: 'dev', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a', { body: '## Problem\n\nOnly a problem.' })] }), /requires non-empty Problem and Impact sections/);
  assert.throws(() => buildReleaseNotes({ mode: 'dev', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a', { body: '## Impact\n\nOnly an impact.' })] }), /requires non-empty Problem and Impact sections/);
  assert.throws(() => buildReleaseNotes({ mode: 'dev', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a', { body: 'No summary sections.' })] }), /requires non-empty Problem and Impact sections/);
});
test('PR metadata links must be canonical GitHub pull-request URLs', () => {
  assert.throws(() => buildReleaseNotes({ mode: 'dev', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a', { url: 'https://example.invalid/pull/12' })] }), /incomplete or unsafe/);
});
test('release summaries escape Markdown and HTML from PR bodies', () => {
  const notes = buildReleaseNotes({ mode: 'dev', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a', {
    body: '## Problem\n\nUses [external](https://example.invalid) and <img src=x>.\n\n## Impact\n\nAdds *emphasis* and | table.'
  })] });
  assert.ok(notes.includes('\\[external\\]\\(https://example.invalid\\)'));
  assert.ok(notes.includes('&lt;img src=x&gt;'));
  assert.ok(notes.includes('\\*emphasis\\*'));
  assert.doesNotMatch(notes, /<img src=x>/);
});
test('Markdown-special title text is made safe and non-dev PRs are ignored', () => {
  const notes = buildReleaseNotes({ mode: 'dev', mergeShas: ['merge-a'], prs: [
    pr(12, 'merge-a', { title: 'Feature [12]\nInjected' }), pr(99, 'merge-a', { baseRefName: 'main' })
  ] });
  assert.match(notes, /Feature 12 Injected/);
  assert.doesNotMatch(notes, /\nInjected\]/);
});
test('empty batches and duplicate merge inputs fail', () => {
  assert.throws(() => buildReleaseNotes({ mode: 'stable', mergeShas: [], prs: [] }), /without merged development PRs/);
  assert.throws(() => buildReleaseNotes({ mode: 'stable', mergeShas: ['merge-a', 'merge-a'], prs: [pr(12, 'merge-a')] }), /Duplicate development merge/);
});
