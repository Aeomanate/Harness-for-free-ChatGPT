'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { checkDevReleaseTable, parseHeaderTable } = require('./check-dev-release-table');

const repository = 'Aeomanate/Harness-for-free-ChatGPT';
const source = (number, title, mergedAt, mergeSha, overrides = {}) => ({
  number,
  title,
  merged_at: mergedAt,
  merge_commit_sha: mergeSha,
  base: { ref: 'dev' },
  head: { ref: 'feature/task' },
  body: 'This source body intentionally has no Original task section or severity table.',
  ...overrides
});
const sync = {
  number: 42, title: 'Synchronize stable into dev', merged_at: '2026-12-20T10:00:00Z',
  merge_commit_sha: 'sync-sha', base: { ref: 'dev' }, head: { ref: 'main' }, body: 'sync'
};
const prs = [
  sync,
  source(45, 'Document standalone patch-applier distribution', '2026-12-20T10:10:42Z', 'merge-45'),
  source(47, 'Add portable PR reviewer role and review workflow', '2026-12-20T10:11:34Z', 'merge-47'),
  source(49, 'Normalize completed task records and active numbering', '2026-12-20T10:12:32Z', 'merge-49'),
  source(51, 'Protect consumer CI from target-controlled runner access', '2026-12-20T10:10:00Z', 'merge-51'),
  source(52, 'Granular task priorities and folder migration', '2026-12-20T10:50:00Z', 'merge-52'),
  source(53, 'Require explicit PR problem and impact sections', '2026-12-20T10:45:00Z', 'merge-53', { base: { ref: 'task/stacked' } })
];
const tableRows = [
  '| PR | Problem | Change |', '|---|---|---|',
  `| [#51](https://github.com/${repository}/pull/51) | Prevents target-controlled runner access | Security hardening |`,
  `| [#45](https://github.com/${repository}/pull/45) | Makes patch application portable | Portable patch distribution |`,
  `| [#47](https://github.com/${repository}/pull/47) | Standardizes PR review ownership | Reviewer workflow |`,
  `| [#49](https://github.com/${repository}/pull/49) | Prevents ambiguous completed task records | Task record cleanup |`,
  `| [#52](https://github.com/${repository}/pull/52) | Clarifies task priority and organization | Priority and folder migration |`
].map((line) => line.trimEnd());
const rows = tableRows.join('\n');
const promotion = {
  number: 54,
  body: `## Original task

### Changes included in this development release

${rows}

### Problem

Promote the validated development history.

### Impact

Consumers need a traceable stable promotion.

| Severity | Original tasks |
|---|---|
| **Substantial** | Promote the validated development history. |
| **Additive** | — |
| **Fixes** | — |

## Execution / implementation

- Promote the validated development history.

## Handoff

- User reviews and merges.`,
  head: { ref: 'dev', sha: 'dev-head' },
  base: { ref: 'main' }
};
const originalTaskWithHeader = promotion.body
  .slice(promotion.body.indexOf('## Original task'))
  .split('\n\n### Problem')[0];
const modernPromotion = {
  ...promotion,
  body: [
    '## Problem', '',
    'The release promotion needs a concise explanation.', '',
    '## Impact', '',
    'Reviewers need the exact merged development batch.', '',
    originalTaskWithHeader, '',
    '| Severity | Original tasks |',
    '|---|---|',
    '| **Substantial** | Promote the validated development history. |',
    '| **Additive** | — |',
    '| **Fixes** | — |',
    '',
    '## Execution / implementation', '',
    '- Promote the validated development history.', '',
    '## Handoff', '',
    '- User reviews and merges.'
  ].join('\n')
};

function fixture({
  eventName = 'pull_request',
  action = 'ready_for_review',
  pullRequest = promotion,
  openPromotions = [promotion],
  merged = prs,
  changes = action === 'edited' ? { body: { from: 'old body' } } : {},
  isAncestor = (ancestor, descendant) => {
    if (descendant === 'dev-head') return ancestor === 'sync-sha' || ancestor === 'sync-new' || /^merge-/.test(ancestor);
    if (descendant === 'main-parent-new') return ['merge-51', 'merge-45', 'merge-47', 'merge-49'].includes(ancestor);
    return false;
  },
  getSecondParent = (mergeSha) => mergeSha === 'sync-new' ? 'main-parent-new' : 'main-parent-old'
} = {}) {
  const logs = [];
  const calls = { sourceGet: 0 };
  const github = {
    rest: {
      pulls: {
        list: async () => ({ data: [] }),
        get: async () => {
          calls.sourceGet += 1;
          throw new Error('Source PR titles and bodies must not be fetched.');
        }
      }
    },
    paginate: async (_method, args) => args.state === 'open' ? openPromotions : merged
  };
  const context = {
    eventName,
    ref: eventName === 'push' ? 'refs/heads/dev' : undefined,
    sha: 'dev-head',
    repo: { owner: 'Aeomanate', repo: 'Harness-for-free-ChatGPT' },
    payload: { action, pull_request: pullRequest, changes }
  };
  const core = { info: (message) => logs.push(message) };
  return { logs, calls, run: () => checkDevReleaseTable({ github, context, core, isAncestor, getSecondParent }) };
}

test('accepts a complete ordered table matching every merged PR to dev since sync', async () => {
  const f = fixture();
  const result = await f.run();
  assert.equal(result.checked, true);
  assert.deepEqual(result.mergedPrNumbers, [51, 45, 47, 49, 52]);
  assert.equal(f.calls.sourceGet, 0);
});

test('accepts the canonical five-section Problem/Impact promotion body', async () => {
  const parsed = parseHeaderTable(modernPromotion.body, repository);
  assert.deepEqual(parsed.map((row) => row.number), [51, 45, 47, 49, 52]);
  const result = await fixture({ pullRequest: modernPromotion }).run();
  assert.equal(result.checked, true);
});

test('accepts editorial summaries that differ from source titles and source bodies', async () => {
  const merged = prs.map((pr) => pr.number === 51
    ? { ...pr, title: 'A completely different source title', body: '' }
    : pr);
  const result = await fixture({ merged }).run();
  assert.equal(result.checked, true);
});

test('accepts one-word and placeholder-like editorial summaries', () => {
  const body = promotion.body.replace(
    tableRows[2],
    `| [#51](https://github.com/${repository}/pull/51) | N/A | N/A | `
  );
  assert.doesNotThrow(() => parseHeaderTable(body, repository));
});

test('rejects empty and overlong Problem and Change cells', () => {
  const empty = promotion.body.replace(
    tableRows[2],
    `| [#51](https://github.com/${repository}/pull/51) | valid problem |    | `
  );
  assert.throws(() => parseHeaderTable(empty, repository), /Change must be non-empty/);
  const emptyProblem = promotion.body.replace(tableRows[2], `| [#51](https://github.com/${repository}/pull/51) |    | valid change |`);
  assert.throws(() => parseHeaderTable(emptyProblem, repository), /Problem must be non-empty/);
  const long = 'x'.repeat(121);
  const overlong = promotion.body.replace(
    tableRows[2],
    `| [#51](https://github.com/${repository}/pull/51) | valid problem | ${long} | `
  );
  assert.throws(() => parseHeaderTable(overlong, repository), /Change must be at most 120 characters/);
  const longProblem = 'x'.repeat(121);
  const overlongProblem = promotion.body.replace(tableRows[2], `| [#51](https://github.com/${repository}/pull/51) | ${longProblem} | valid change |`);
  assert.throws(() => parseHeaderTable(overlongProblem, repository), /Problem must be at most 120 characters/);
});

test('rejects malformed links and wrong repository links', () => {
  const malformed = promotion.body.replace(tableRows[2], '| #51 | useful problem | useful summary |');
  assert.throws(() => parseHeaderTable(malformed, repository), /Malformed development release header row/);
  const wrongRepo = promotion.body.replace(
    tableRows[2],
    '| [#51](https://github.com/other/repo/pull/51) | Problem summary | Editorial summary |'
  );
  assert.throws(() => parseHeaderTable(wrongRepo, repository), /must link to its exact/);
});

test('rejects a missing merged dev PR', async () => {
  const body = promotion.body.replace(tableRows[6] + '\n', '');
  await assert.rejects(fixture({ pullRequest: { ...promotion, body } }).run(), /missing merged dev PRs: #52/);
});

test('rejects PR-link rows hidden outside the single release inventory table', () => {
  const hidden = promotion.body + '\n\n| [#999](https://github.com/' + repository + '/pull/999) | Hidden problem | Hidden release entry |';
  assert.throws(() => parseHeaderTable(hidden, repository), /outside its single release inventory table/);
  const malformedHidden = promotion.body + '\n\n| [#999] | Hidden problem | Hidden malformed release entry |';
  assert.throws(() => parseHeaderTable(malformedHidden, repository), /outside its single release inventory table/);
});

test('rejects duplicate release-table headings', () => {
  assert.throws(() => parseHeaderTable(
    promotion.body + '\n\n### Changes included in this development release',
    repository
  ), /exactly one release-table heading/);
});

test('rejects duplicate, unexpected and out-of-order PR numbers', async () => {
  const duplicate = promotion.body.replace(tableRows[6], `${tableRows[5]}\n${tableRows[6]}`);
  await assert.rejects(fixture({ pullRequest: { ...promotion, body: duplicate } }).run(), /duplicate PR numbers/);
  const extra = promotion.body.replace(tableRows[6], tableRows[6] + `\n| [#53](https://github.com/${repository}/pull/53) | Stacked problem | Stacked PR | `);
  await assert.rejects(fixture({ pullRequest: { ...promotion, body: extra } }).run(), /not in the current dev release window: #53/);
  const reordered = promotion.body.replace(tableRows[2], 'TEMP').replace(tableRows[3], tableRows[2]).replace('TEMP', tableRows[3]);
  await assert.rejects(fixture({ pullRequest: { ...promotion, body: reordered } }).run(), /must follow merge order/);
});

test('preserves pre-sync dev PRs that the main parent has not promoted', async () => {
  const newerSync = { ...sync, number: 60, merged_at: '2026-12-20T10:35:00Z', merge_commit_sha: 'sync-new' };
  const merged = [...prs, newerSync];
  const result = await fixture({
    merged,
    getSecondParent: (sha) => sha === 'sync-new' ? 'main-parent-empty' : 'main-parent-old',
    pullRequest: promotion
  }).run();
  assert.deepEqual(result.mergedPrNumbers, [51, 45, 47, 49, 52]);
});

test('removes only pre-sync dev PRs already present in the main parent', async () => {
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
  const isAncestor = (ancestor, descendant) => descendant === 'dev-head' &&
    (ancestor === 'sync-sha' || ancestor !== 'merge-52');
  const f = fixture();
  await assert.rejects(checkDevReleaseTable({
    github: { rest: { pulls: { list: async () => ({ data: [] }) } }, paginate: async (_method, args) => args.state === 'open' ? [promotion] : prs },
    context: { eventName: 'pull_request', payload: { action: 'ready_for_review', pull_request: promotion }, repo: { owner: 'Aeomanate', repo: 'Harness-for-free-ChatGPT' } },
    core: { info() {} },
    isAncestor,
    getSecondParent: () => 'main-parent-empty'
  }), /not reachable from the exact dev head/);
});
