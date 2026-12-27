'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { buildReleaseNotes, parsePromotionRows } = require('./build-release-notes');

function pr(number, sha, overrides = {}) {
  return {
    number, title: 'Feature ' + number, url: 'https://github.com/example/harness/pull/' + number,
    author: { login: 'author' + number },
    baseRefName: 'dev', mergedAt: '2026-12-26T10:00:00Z', mergeCommit: { oid: sha },
    body: '## Problem\n\nFixes problem ' + number + '.\n\n## Execution / implementation\n\n- Changes behavior ' + number + '.',
    ...overrides
  };
}
const promotion = {
  baseRefName: 'main', headRefName: 'dev',
  body: '## Original task\n\n### Changes included in this development release\n\n' +
    '| PR | Problem | Change |\n|---|---|---|\n' +
    '| [#12](https://github.com/example/harness/pull/12) | Stops stale routing | Adds exact routing |\n' +
    '| [#13](https://github.com/example/harness/pull/13) | Prevents lost work | Preserves all commits |\n'
};

test('development notes render a four-column row from the promotion inventory and source author', () => {
  const notes = buildReleaseNotes({ mode: 'dev', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a')], promotions: [promotion] });
  assert.match(notes, /\| PR \| Problem \| Change \| Author \|/);
  assert.match(notes, /Stops stale routing/);
  assert.match(notes, /Adds exact routing/);
  assert.match(notes, /@author12/);
  assert.match(notes, /source=table/);
});
test('unpromoted development release uses a concise interim summary and author', () => {
  const notes = buildReleaseNotes({ mode: 'dev', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a')] });
  assert.match(notes, /Fixes problem 12\./);
  assert.match(notes, /Changes behavior 12\./);
  assert.match(notes, /@author12/);
  assert.match(notes, /source=interim/);
});
test('stable notes preserve exact table rows and development merge order', () => {
  const notes = buildReleaseNotes({ mode: 'stable', mergeShas: ['merge-b', 'merge-c'], prs: [
    pr(13, 'merge-c'), pr(12, 'merge-b')
  ], promotions: [promotion] });
  assert.ok(notes.indexOf('#12') < notes.indexOf('#13'));
  assert.match(notes, /Stops stale routing/);
  assert.match(notes, /@author13/);
  assert.match(notes, /source=table/);
});
test('legacy promotion tables keep their change row and derive problem from the PR', () => {
  const legacy = { baseRefName: 'main', headRefName: 'dev',
    body: '### Changes included in this development release\n\n| PR | Change |\n|---|---|\n' +
      '| [#12](https://github.com/example/harness/pull/12) | Editorial change |\n' };
  const notes = buildReleaseNotes({ mode: 'stable', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a')], promotions: [legacy], allowLegacy: true });
  assert.match(notes, /Fixes problem 12\./);
  assert.match(notes, /Editorial change/);
  assert.match(notes, /source=legacy/);
});

test('new stable releases fail when a PR has no authoritative promotion-table row', () => {
  assert.throws(() => buildReleaseNotes({ mode: 'stable', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a')] }), /missing its authoritative Problem\/Change row/);
});

test('parses a three-column promotion inventory', () => {
  assert.deepEqual(parsePromotionRows(promotion.body), [
    { number: 12, problem: 'Stops stale routing', change: 'Adds exact routing' },
    { number: 13, problem: 'Prevents lost work', change: 'Preserves all commits' }
  ]);
});
test('modern promotion rows override legacy rows regardless of inventory order', () => {
  const legacy = { baseRefName: 'main', headRefName: 'dev',
    body: '### Changes included in this development release\\n\\n| PR | Change |\\n|---|---|\\n' +
      '| [#12](https://github.com/example/harness/pull/12) | Old editorial wording |\\n' };
  const modern = { ...promotion, body: promotion.body.replaceAll('#13', '#14').replaceAll('pull/13', 'pull/14')
    .replace('Stops stale routing', 'Current concise problem').replace('Adds exact routing', 'Current concise change') };
  for (const promotions of [[legacy, modern], [modern, legacy]]) {
    const notes = buildReleaseNotes({ mode: 'stable', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a')], promotions });
    assert.match(notes, /Current concise problem/);
    assert.match(notes, /Current concise change/);
    assert.doesNotMatch(notes, /Old editorial wording/);
    assert.match(notes, /source=table/);
  }
});
test('conflicting modern promotion rows fail closed even when legacy rows exist', () => {
  const other = { ...promotion, body: promotion.body.replace('Adds exact routing', 'Changes routing differently') };
  const legacy = { baseRefName: 'main', headRefName: 'dev',
    body: '### Changes included in this development release\\n\\n| PR | Change |\\n|---|---|\\n' +
      '| [#12](https://github.com/example/harness/pull/12) | Old editorial wording |\\n' };
  assert.throws(() => buildReleaseNotes({ mode: 'dev', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a')], promotions: [legacy, promotion, other] }), /Conflicting modern promotion table rows/);
});
test('missing and ambiguous merge metadata fail', () => {
  assert.throws(() => buildReleaseNotes({ mode: 'dev', mergeShas: ['missing'], prs: [] }), /found 0/);
  assert.throws(() => buildReleaseNotes({ mode: 'dev', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a'), pr(13, 'merge-a')] }), /found 2/);
});
test('missing author metadata fails closed', () => {
  assert.throws(() => buildReleaseNotes({ mode: 'dev', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a', { author: null })] }), /no author metadata/);
});
test('empty batches and duplicate merge inputs fail', () => {
  assert.throws(() => buildReleaseNotes({ mode: 'stable', mergeShas: [], prs: [] }), /without merged development PRs/);
  assert.throws(() => buildReleaseNotes({ mode: 'stable', mergeShas: ['merge-a', 'merge-a'], prs: [pr(12, 'merge-a')] }), /Duplicate development merge/);
});
test('Markdown and HTML in source data are escaped', () => {
  const notes = buildReleaseNotes({ mode: 'dev', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a', {
    body: '## Problem\n\nUses [unsafe](https://bad).\n\n## Execution / implementation\n\n- Adds <img src=x> and *formatting*.'
  })] });
  assert.ok(notes.includes('\\[unsafe\\]'));
  assert.ok(notes.includes('&lt;img src=x&gt;'));
  assert.ok(notes.includes('\\*formatting\\*'));
});
