'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { checkDevReleaseTable, parseHeaderTable, validateDescriptionAgainstSource } = require('./check-dev-release-table');

const repository = 'Aeomanate/Harness-for-free-ChatGPT';
const source = (number, title, mergedAt, mergeSha, body = null) => ({
  number, title, merged_at: mergedAt, merge_commit_sha: mergeSha,
  base: { ref: 'dev' }, head: { ref: 'feature/task' },
  body: body || `## Original task\n\n| Severity | Original tasks |\n|---|---|\n| **Substantial** | ${title} |\n| **Additive** | — |\n| **Fixes** | — |\n\n## Execution / implementation\n\n- Done.\n\n## Handoff\n\n- Complete.`
});
const sync = { number: 42, title: 'Synchronize stable into dev', merged_at: '2026-12-20T10:00:00Z', merge_commit_sha: 'sync-sha', base: { ref: 'dev' }, head: { ref: 'main' }, body: 'sync' };
const prs = [
  sync,
  source(45, 'Document standalone patch-applier distribution', '2026-12-20T10:10:42Z', 'merge-45'),
  source(47, 'Add portable PR reviewer role and review workflow', '2026-12-20T10:11:34Z', 'merge-47'),
  source(49, 'Normalize completed task records and active numbering', '2026-12-20T10:12:32Z', 'merge-49'),
  source(51, 'Protect consumer CI from target-controlled runner access', '2026-12-20T10:10:00Z', 'merge-51'),
  source(52, 'Granular task priorities and folder migration', '2026-12-20T10:50:00Z', 'merge-52'),
  { ...source(53, 'Require explicit PR problem and impact sections', '2026-12-20T10:45:00Z', 'merge-53'), base: { ref: 'task/stacked' } }
];
const tableRows = [
  '| PR | Change |', '|---|---|',
  `| [#51](https://github.com/${repository}/pull/51) | Protect consumer CI from target-controlled runner access |`,
  `| [#45](https://github.com/${repository}/pull/45) | Document standalone patch-applier distribution |`,
  `| [#47](https://github.com/${repository}/pull/47) | Add portable PR reviewer role and review workflow |`,
  `| [#49](https://github.com/${repository}/pull/49) | Normalize completed task records and active numbering |`,
  `| [#52](https://github.com/${repository}/pull/52) | Granular task priorities and folder migration |`
];
const rows = tableRows.join('\n');
const promotion = {
  number: 54,
  body: `## Original task\n\n### Changes included in this development release\n\n${rows}\n\n### Problem\n\nPromote the validated development history.\n\n### Impact\n\nConsumers need a traceable stable promotion.\n\n| Severity | Original tasks |\n|---|---|\n| **Substantial** | Promote the validated development history. |\n| **Additive** | — |\n| **Fixes** | — |\n\n## Execution / implementation\n\n- Promote the validated development history.\n\n## Handoff\n\n- User reviews and merges.`,
  head: { ref: 'dev', sha: 'dev-head' }, base: { ref: 'main' }
};
const originalTaskWithHeader = promotion.body
  .slice(promotion.body.indexOf('## Original task'))
  .split('\n\n### Problem')[0];
const modernPromotion = {
  ...promotion,
  body: [
    '## Problem',
    '',
    'The current release promotion description needs to explain the integration issue.',
    '',
    '## Impact',
    '',
    'Without a traceable release table, reviewers cannot verify the complete development batch.',
    '',
    originalTaskWithHeader,
    '',
    '| Severity | Original tasks |',
    '|---|---|',
    '| **Substantial** | Promote the validated development history. |',
    '| **Additive** | — |',
    '| **Fixes** | — |',
    '',
    '## Execution / implementation',
    '',
    '- Promote the validated development history.',
    '',
    '## Handoff',
    '',
    '- User reviews and merges.'
  ].join('\n')
};


function fixture({ eventName = 'pull_request', action = 'ready_for_review', pullRequest = promotion, openPromotions = [promotion], merged = prs, changes = action === 'edited' ? { body: { from: 'old body' } } : {} } = {}) {
  const logs = [];
  const github = {
    rest: { pulls: { list: async () => ({ data: [] }) } },
    paginate: async (_method, args) => args.state === 'open' ? openPromotions : merged
  };
  const context = {
    eventName, ref: eventName === 'push' ? 'refs/heads/dev' : undefined,
    sha: 'dev-head', repo: { owner: 'Aeomanate', repo: 'Harness-for-free-ChatGPT' },
    payload: { action, pull_request: pullRequest, changes }
  };
  const core = { info: (message) => logs.push(message) };
  const isAncestor = (ancestor, descendant) => descendant === 'dev-head' &&
    (ancestor === 'sync-sha' || ancestor === 'sync-new' || /^merge-/.test(ancestor));
  return { logs, run: () => checkDevReleaseTable({ github, context, core, isAncestor }) };
}

test('accepts a complete, ordered table matching every merged PR to dev since sync', async () => {
  const result = await fixture().run();
  assert.equal(result.checked, true);
  assert.deepEqual(result.mergedPrNumbers, [51, 45, 47, 49, 52]);
});

test('accepts the canonical five-section Problem/Impact promotion body', async () => {
  const parsed = parseHeaderTable(modernPromotion.body, repository);
  assert.deepEqual(parsed.map((row) => row.number), [51, 45, 47, 49, 52]);
  const result = await fixture({ pullRequest: modernPromotion }).run();
  assert.equal(result.checked, true);
  assert.deepEqual(result.mergedPrNumbers, [51, 45, 47, 49, 52]);
});

test('rejects a promotion body with Problem and Impact in the wrong order', () => {
  const malformed = modernPromotion.body.replace('## Problem', '## TEMP').replace('## Impact', '## Problem').replace('## TEMP', '## Impact');
  assert.throws(() => parseHeaderTable(malformed, repository), /must begin with/);
});

test('rejects a missing merged dev PR', async () => {
  const body = promotion.body.replace(`${tableRows[6]}\n`, '');
  await assert.rejects(fixture({ pullRequest: { ...promotion, body } }).run(), /missing merged dev PRs: #52/);
});

test('rejects PR-link rows hidden outside the single release inventory table', () => {
  const hidden = promotion.body + '\n\n| [#999](https://github.com/' + repository + '/pull/999) | Hidden release entry |';
  assert.throws(() => parseHeaderTable(hidden, repository), /outside its single release inventory table/);
  const malformedHidden = promotion.body + '\n\n| [#999] | Hidden malformed release entry |';
  assert.throws(() => parseHeaderTable(malformedHidden, repository), /outside its single release inventory table/);
});

test('rejects duplicate release-table headings', () => {
  assert.throws(() => parseHeaderTable(
    promotion.body + '\n\n### Changes included in this development release',
    repository
  ), /exactly one release-table heading/);
});

test('rejects duplicate and unexpected PR numbers', async () => {
  const duplicate = promotion.body.replace(tableRows[6], `${tableRows[5]}\n${tableRows[6]}`);
  await assert.rejects(fixture({ pullRequest: { ...promotion, body: duplicate } }).run(), /duplicate PR numbers/);
  const extra = promotion.body.replace(tableRows[6], tableRows[6] + `\n| [#53](https://github.com/${repository}/pull/53) | PR-body validation sections |`);
  await assert.rejects(fixture({ pullRequest: { ...promotion, body: extra } }).run(), /not in the current dev release window: #53/);
});

test('rejects malformed links and placeholder descriptions', () => {
  const malformed = promotion.body.replace(tableRows[2], '| #51 | useful summary |');
  assert.throws(() => parseHeaderTable(malformed, repository), /Malformed development release header row/);
  const placeholder = promotion.body.replace(
    tableRows[2],
    '| [#51](https://github.com/' + repository + '/pull/51) | TODO |'
  );
  assert.throws(() => parseHeaderTable(placeholder, repository), /placeholder/);
});

test('rejects a paraphrase even when it shares meaningful words with the source PR', async () => {
  const body = promotion.body.replace('Document standalone patch-applier distribution', 'Document standalone patch-applier package');
  await assert.rejects(fixture({ pullRequest: { ...promotion, body } }).run(), /must exactly match its source PR title/);
});

test('requires exact source title after removing only current or historical priority markers', () => {
  const sourcePr = source(51, '[0] Protect consumer CI from target-controlled runner access', '2026-12-20T10:10:00Z', 'merge-51');
  assert.throws(() => validateDescriptionAgainstSource(
    { number: 51, description: 'Target-controlled CI execution' }, sourcePr
  ), /must exactly match its source PR title/);
  assert.doesNotThrow(() => validateDescriptionAgainstSource(
    { number: 51, description: 'Protect consumer CI from target-controlled runner access' }, sourcePr
  ));
  assert.doesNotThrow(() => validateDescriptionAgainstSource(
    { number: 51, description: 'Protect consumer CI from target-controlled runner access' },
    { ...sourcePr, title: 'P1 - Protect consumer CI from target-controlled runner access' }
  ));
});

test('rejects source PR bodies with empty or duplicate severity rows', () => {
  const valid = source(60, 'Require strict source task content', '2026-12-20T11:00:00Z', 'merge-60');
  const empty = { ...valid, body: valid.body.replace('| **Additive** | — |', '| **Additive** | — |').replace('| **Substantial** | Require strict source task content |', '| **Substantial** | — |') };
  assert.throws(() => validateDescriptionAgainstSource(
    { number: 60, description: 'Require strict source task content' }, empty
  ), /no substantive original task/);
  const placeholder = { ...valid, body: valid.body.replace('Require strict source task content', 'N/A') };
  assert.throws(() => validateDescriptionAgainstSource(
    { number: 60, description: 'Require strict source task content' }, placeholder
  ), /no substantive original task/);
  const duplicate = { ...valid, body: valid.body.replace('| **Fixes** | — |', '| **Fixes** | — |\n\n| **Fixes** | — |') };
  const missingHeader = { ...valid, body: valid.body.replace('| Severity | Original tasks |', '| Severity | Task summary |') };
  assert.throws(() => validateDescriptionAgainstSource(
    { number: 60, description: 'Require strict source task content' }, missingHeader
  ), /exactly one Original task severity-table header/);
  assert.throws(() => validateDescriptionAgainstSource(
    { number: 60, description: 'Require strict source task content' }, duplicate
  ), /duplicate Fixes rows/);
});

test('extracts source Original task content from the canonical five-section PR body', () => {
  assert.doesNotThrow(() => validateDescriptionAgainstSource(
    { number: 55, description: 'Require explicit PR problem and impact sections' },
    { number: 55, title: 'P4 - Require explicit PR problem and impact sections', body: modernPromotion.body }
  ));
});

test('uses the latest reachable main-to-dev synchronization as the release window boundary', async () => {
  const newerSync = { ...sync, number: 60, merged_at: '2026-12-20T10:35:00Z', merge_commit_sha: 'sync-new' };
  const merged = [...prs, newerSync];
  const reducedBody = promotion.body
    .replace(tableRows[2] + '\n', '')
    .replace(tableRows[3] + '\n', '')
    .replace(tableRows[4] + '\n', '')
    .replace(tableRows[5] + '\n', '');
  const result = await fixture({ merged, pullRequest: { ...promotion, body: reducedBody } }).run();
  assert.deepEqual(result.mergedPrNumbers, [52]);
});

test('skips a dev push when no promotion PR exists yet', async () => {
  const result = await fixture({ eventName: 'push', openPromotions: [] }).run();
  assert.equal(result.checked, false);
  assert.equal(result.reason, 'no-open-promotion');
});

test('checks the open dev promotion PR on a dev push', async () => {
  const result = await fixture({ eventName: 'push' }).run();
  assert.equal(result.checked, true);
});

test('revalidates the exact release inventory when the dev promotion body is edited', async () => {
  const result = await fixture({ action: 'edited' }).run();
  assert.equal(result.checked, true);
  assert.deepEqual(result.mergedPrNumbers, [51, 45, 47, 49, 52]);
});

test('ignores promotion title-only edits because the release inventory is unchanged', async () => {
  const result = await fixture({ action: 'edited', changes: { title: { from: 'old title' } } }).run();
  assert.equal(result.checked, false);
  assert.equal(result.reason, 'not-applicable');
});

test('ignores unrelated PR-ready events', async () => {
  const unrelated = { ...promotion, base: { ref: 'dev' }, head: { ref: 'feature/other', sha: 'feature-sha' } };
  const result = await fixture({ pullRequest: unrelated }).run();
  assert.equal(result.checked, false);
  assert.equal(result.reason, 'not-applicable');
});

test('fails when a merged dev PR is not reachable from the exact dev head', async () => {
  const isAncestor = (ancestor) => ancestor !== 'merge-52';
  const f = fixture();
  await assert.rejects(checkDevReleaseTable({
    github: { rest: { pulls: { list: async () => ({ data: [] }) } }, paginate: async (_method, args) => args.state === 'open' ? [promotion] : prs },
    context: { eventName: 'pull_request', payload: { action: 'ready_for_review', pull_request: promotion }, repo: { owner: 'Aeomanate', repo: 'Harness-for-free-ChatGPT' } },
    core: { info() {} }, isAncestor
  }), /not reachable from the exact dev head/);
});
