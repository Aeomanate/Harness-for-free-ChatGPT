'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { buildReleaseNotes, parsePromotionRows, promotionRowIndex, taskSeverity } = require('./build-release-notes');
const EM_DASH = String.fromCharCode(0x2014);

function pr(number, sha, overrides = {}) {
  return {
    number, title: 'Feature ' + number, url: 'https://github.com/example/harness/pull/' + number,
    author: { login: 'author' + number },
    baseRefName: 'dev', mergedAt: '2026-12-26T10:00:00Z', mergeCommit: { oid: sha },
    body: `## Problem\n\nFixes problem ${number}.\n\n## Impact\n\nExplains the consequence of problem ${number}.\n\n## Original task\n\n| Severity | Original tasks |\n|---|---|\n| **Substantial** | Substantial task ${number} |\n| **Additive** | ${EM_DASH} |\n| **Fixes** | ${EM_DASH} |\n\n## Release summary\n\nAdds behavior ${number}.\n\n## Execution log\n\nThis execution log records the implementation and validation work performed for this PR.\n\n- Execution detail ${number}.`,
    ...overrides
  };
}
const promotion = {
  number: 176, mergedAt: '2026-12-26T10:00:00Z', baseRefName: 'main', headRefName: 'dev',
  body: '## Original task\n\n### Changes included in this development release\n\n' +
    '| PR | Problem | Change |\n|---|---|---|\n' +
    '| [#12](https://github.com/example/harness/pull/12) | Stops stale routing | Adds exact routing |\n' +
    '| [#13](https://github.com/example/harness/pull/13) | Prevents lost work | Preserves all commits |\n'
};
const laterPromotion = {
  number: 177, mergedAt: '2026-12-27T10:30:00Z', baseRefName: 'main', headRefName: 'dev',
  body: '## Original task\n\n### Changes included in this development release\n\n' +
    '| PR | Problem | Change |\n|---|---|---|\n' +
    '| [#12](https://github.com/example/harness/pull/12) | Updated stale routing | Refines exact routing |\n' +
    '| [#13](https://github.com/example/harness/pull/13) | Preserves newly tracked work | Preserves all commits |\n' +
    '| [#14](https://github.com/example/harness/pull/14) | Missing batch coverage | Adds batch coverage |\n'
};

test('development notes render promotion wording and source author over the interim PR summary', () => {
  const notes = buildReleaseNotes({ mode: 'dev', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a')], promotions: [promotion] });
  assert.match(notes, /\| PR \| Severity \| Problem \| Change \| Author \|/);
  assert.match(notes, /Stops stale routing/);
  assert.match(notes, /Adds exact routing/);
  assert.match(notes, /@author12/);
  assert.match(notes, /harness-release-notes:v5;source=table/);
  assert.doesNotMatch(notes, /Adds behavior 12/);
});
test('unpromoted development release uses a concise interim summary and author', () => {
  const notes = buildReleaseNotes({ mode: 'dev', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a')] });
  assert.match(notes, /Fixes problem 12\./);
  assert.match(notes, /Adds behavior 12\./);
  assert.doesNotMatch(notes, /Execution detail 12/);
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
test('generated stable-promotion branches can provide the exact stable batch table', () => {
  const releasePromotion = { ...promotion, headRefName: 'release/harness-1.6.1-stable-promotion' };
  const notes = buildReleaseNotes({ mode: 'stable', mergeShas: ['merge-b', 'merge-c'], prs: [
    pr(13, 'merge-c'), pr(12, 'merge-b')
  ], promotions: [releasePromotion] });
  assert.ok(notes.indexOf('#12') < notes.indexOf('#13'));
  assert.match(notes, /Stops stale routing/);
});
test('feature branches cannot provide stable promotion wording', () => {
  const featurePromotion = { ...promotion, headRefName: 'feature/merge-only-pr-range-fix' };
  assert.throws(() => buildReleaseNotes({ mode: 'stable', mergeShas: ['merge-b', 'merge-c'], prs: [
    pr(13, 'merge-c'), pr(12, 'merge-b')
  ], promotions: [featurePromotion] }), /missing its authoritative Problem/);
});
test('legacy promotion tables keep their change row and derive problem from the PR', () => {
  const legacy = { number: 175, mergedAt: '2026-12-26T09:00:00Z', baseRefName: 'main', headRefName: 'dev',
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

test('new stable releases reject a promotion table for a different PR batch with diagnostics', () => {
  assert.throws(() => buildReleaseNotes({ mode: 'stable', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a')],
    promotions: [laterPromotion] }), /No promotion table matches stable release batch \[#12\]; available batches: \[#12, #13, #14\]/);
});

test('legacy backfill ignores later promotion tables when no exact historical batch exists', () => {
  const notes = buildReleaseNotes({ mode: 'stable', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a')],
    promotions: [laterPromotion], allowLegacy: true });
  assert.match(notes, /Fixes problem 12\./)
  assert.doesNotMatch(notes, /Updated stale routing/);
  assert.match(notes, /source=legacy/);
});

test('parses a three-column promotion inventory', () => {
  assert.deepEqual(parsePromotionRows(promotion.body), [
    { number: 12, problem: 'Stops stale routing', change: 'Adds exact routing' },
    { number: 13, problem: 'Prevents lost work', change: 'Preserves all commits' }
  ]);
});
test('conflicting exact promotion tables for the same stable batch fail closed', () => {
  const other = { ...promotion, body: promotion.body.replace('Adds exact routing', 'Changes routing differently') };
  assert.throws(() => buildReleaseNotes({ mode: 'stable', mergeShas: ['merge-a', 'merge-b'],
    prs: [pr(12, 'merge-a'), pr(13, 'merge-b')], promotions: [promotion, other] }), /Conflicting exact promotion tables/);
});

test('stable backfill selects the promotion table whose PR set exactly matches the historical release batch', () => {
  const earlier = buildReleaseNotes({ mode: 'stable', mergeShas: ['merge-a', 'merge-b'],
    prs: [pr(12, 'merge-a'), pr(13, 'merge-b')], promotions: [laterPromotion, promotion], allowLegacy: true });
  assert.match(earlier, /Stops stale routing/);
  assert.doesNotMatch(earlier, /Updated stale routing/);
  const later = buildReleaseNotes({ mode: 'stable', mergeShas: ['merge-a', 'merge-b', 'merge-c'],
    prs: [pr(12, 'merge-a'), pr(13, 'merge-b'), pr(14, 'merge-c')], promotions: [promotion, laterPromotion] });
  assert.match(later, /Updated stale routing/);
  assert.match(later, /Missing batch coverage/);
  assert.match(later, /source=table/);
});

test('stable exact batch prefers modern rows over an earlier legacy inventory', () => {
  const legacy = { number: 175, mergedAt: '2026-12-26T09:00:00Z', baseRefName: 'main', headRefName: 'dev',
    body: `### Changes included in this development release

| PR | Change |
|---|---|
| [#12](https://github.com/example/harness/pull/12) | Legacy change 12 |
| [#13](https://github.com/example/harness/pull/13) | Legacy change 13 |
` };
  const notes = buildReleaseNotes({ mode: 'stable', mergeShas: ['merge-a', 'merge-b'],
    prs: [pr(12, 'merge-a'), pr(13, 'merge-b')], promotions: [legacy, promotion], allowLegacy: true });
  assert.match(notes, /Stops stale routing/);
  assert.match(notes, /Adds exact routing/);
  assert.doesNotMatch(notes, /Legacy change/);
  assert.match(notes, /source=table/);
  const conflictingLegacy = { ...legacy, body: legacy.body.replace('Legacy change 12', 'Different legacy change') };
  assert.notEqual(conflictingLegacy.body, legacy.body);
  assert.deepEqual(parsePromotionRows(conflictingLegacy.body).map((row) => row.change),
    ['Different legacy change', 'Legacy change 13']);
  assert.throws(() => promotionRowIndex([legacy, conflictingLegacy], {
    mode: 'stable', expectedNumbers: [12, 13], allowLegacy: true
  }), /Conflicting exact promotion tables/);
  assert.throws(() => buildReleaseNotes({ mode: 'stable', mergeShas: ['merge-a', 'merge-b'],
    prs: [pr(12, 'merge-a'), pr(13, 'merge-b')], promotions: [legacy, conflictingLegacy], allowLegacy: true }),
  /Conflicting exact promotion tables/);
});

test('development notes use the earliest later promotion inventory containing their PR', () => {
  const notes = buildReleaseNotes({ mode: 'dev', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a')],
    promotions: [laterPromotion, promotion] });
  assert.match(notes, /Stops stale routing/);
  assert.doesNotMatch(notes, /Updated stale routing/);
  assert.match(notes, /source=table/);
});

test('development notes prefer the earliest modern row over an earlier legacy row', () => {
  const legacy = { number: 175, mergedAt: '2026-12-26T09:00:00Z', baseRefName: 'main', headRefName: 'dev',
    body: '### Changes included in this development release\n\n| PR | Change |\n|---|---|\n' +
      '| [#12](https://github.com/example/harness/pull/12) | Legacy change wording |\n' };
  const notes = buildReleaseNotes({ mode: 'dev', mergeShas: ['merge-a'], prs: [pr(12, 'merge-a')],
    promotions: [legacy, promotion] });
  assert.match(notes, /Stops stale routing/);
  assert.match(notes, /Adds exact routing/);
  assert.doesNotMatch(notes, /Legacy change wording/);
  assert.match(notes, /source=table/);
});

test('duplicate PR rows inside one promotion table fail closed', () => {
  const duplicate = { ...promotion, body: promotion.body +
    '| [#12](https://github.com/example/harness/pull/12) | Duplicate row | Duplicate change |\n' };
  assert.throws(() => buildReleaseNotes({ mode: 'stable', mergeShas: ['merge-a', 'merge-b'],
    prs: [pr(12, 'merge-a'), pr(13, 'merge-b')], promotions: [duplicate] }), /Duplicate promotion table row/);
});
test('distinct development merge SHAs cannot resolve to the same PR identity', () => {
  assert.throws(() => buildReleaseNotes({
    mode: 'stable',
    mergeShas: ['merge-a', 'merge-b'],
    prs: [pr(12, 'merge-a'), pr(12, 'merge-b')]
  }), /Duplicate PR identity #12 maps to development merges merge-a and merge-b/);
});
test('missing release summary fails closed for an unpromoted development release', () => {
  const original = pr(28, 'm-no-summary');
  const missing = { ...original, body: original.body.replace(/## Release summary[\s\S]*?## Execution log/, '## Execution log') };
  assert.throws(() => buildReleaseNotes({ mode: 'dev', mergeShas: ['m-no-summary'], prs: [missing] }), /exactly one Release summary paragraph/);
});

test('release summary exceeding the display limit fails closed', () => {
  const original = pr(29, 'm-long-summary');
  const long = { ...original, body: original.body.replace('Adds behavior 29.', 'x'.repeat(121)) };
  assert.throws(() => buildReleaseNotes({ mode: 'dev', mergeShas: ['m-long-summary'], prs: [long] }), /at most 120 characters/);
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
    body: `## Problem\n\nUses [unsafe](https://bad).\n\n| Severity | Original tasks |\n|---|---|\n| **Substantial** | ${EM_DASH} |\n| **Additive** | Escaping fixture metadata. |\n| **Fixes** | ${EM_DASH} |\n\n## Release summary\n\nAdds <img src=x> and *formatting*.\n\n## Execution log\n\nThis execution log records the implementation and validation work performed for this PR.\n\n- PRIVATE EXECUTION DETAIL.`
  })] });
  assert.ok(notes.includes('\\[unsafe\\]'));
  assert.ok(notes.includes('&lt;img src=x&gt;'));
  assert.ok(notes.includes('\\*formatting\\*'));
  assert.doesNotMatch(notes, /PRIVATE EXECUTION DETAIL/);
});

test('release rows sort by severity and preserve merge order within each severity', () => {
  const make = (number, sha, severity) => {
    const body = '## Problem\n\nProblem ' + number + '.\n\n' +
      '| Severity | Original tasks |\n|---|---|\n' +
      '| **Substantial** | ' + (severity === 'Substantial' ? 'S' : EM_DASH) + ' |\n' +
      '| **Additive** | ' + (severity === 'Additive' ? 'A' : EM_DASH) + ' |\n' +
      '| **Fixes** | ' + (severity === 'Fixes' ? 'F' : EM_DASH) + ' |\n\n' +
      '## Release summary\n\nChanges behavior ' + number + '.\n\n' +
      '## Execution log\n\nThis execution log records the implementation and validation work performed for this PR.\n\n- Execution detail ' + number + '.';
    return pr(number, sha, { body });
  };
  const notes = buildReleaseNotes({ mode: 'dev', mergeShas: ['m-fix', 'm-add-a', 'm-sub', 'm-add-b', 'm-unknown'],
    prs: [make(21, 'm-fix', 'Fixes'), make(22, 'm-add-a', 'Additive'), make(23, 'm-sub', 'Substantial'),
      make(24, 'm-add-b', 'Additive'), make(25, 'm-unknown', 'Fixes')] });
  const numbers = [...notes.matchAll(/\[#(\d+)\]/g)].map((match) => Number(match[1]));
  assert.deepEqual(numbers, [23, 22, 24, 21, 25]);
  assert.match(notes, /\| \[#25\]\([^)]*\) \| Fixes \|/);
});

test('release generation fails closed when a merged PR has no severity table', () => {
  const legacy = pr(26, 'm-no-severity', {
    body: '## Problem\n\nLegacy problem.\n\n## Impact\n\nLegacy impact description.\n\n## Original task\n\nNo severity table.\n\n## Release summary\n\nLegacy release summary.\n\n## Execution log\n\nThis execution log records the implementation and validation work performed for this PR.\n\n- Legacy execution detail.'
  });
  assert.throws(
    () => buildReleaseNotes({ mode: 'dev', mergeShas: ['m-no-severity'], prs: [legacy] }),
    /exactly one Severity \/ Original tasks table/
  );
});

test('release generation rejects a severity table with no actual original task', () => {
  const body = '## Problem\n\nProblem.\n\n' +
    '| Severity | Original tasks |\n|---|---|\n' +
    '| **Substantial** | ' + EM_DASH + ' |\n' +
    '| **Additive** | ' + EM_DASH + ' |\n' +
    '| **Fixes** | ' + EM_DASH + ' |\n\n' +
    '## Release summary\n\nChange.\n\n## Execution log\n\nThis execution log records the implementation and validation work performed for this PR.\n\n- Execution detail.';
  assert.throws(
    () => buildReleaseNotes({ mode: 'dev', mergeShas: ['m-empty-severity'], prs: [pr(27, 'm-empty-severity', { body })] }),
    /no actual original task/
  );
});

test('severity selection uses the highest category among actual requested outcomes', () => {
  const body = '| Severity | Original tasks |\n|---|---|\n' +
    '| **Substantial** | Changes an established contract. |\n' +
    '| **Additive** | Adds a distinct capability. |\n' +
    '| **Fixes** | Repairs an existing defect. |';
  assert.equal(taskSeverity(body), 'Substantial');
});
