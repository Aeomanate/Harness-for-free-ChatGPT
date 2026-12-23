'use strict';

const STOP_WORDS = new Set([
  'the', 'and', 'for', 'from', 'into', 'with', 'that', 'this', 'these', 'those',
  'its', 'their', 'our', 'your', 'was', 'were', 'are', 'is', 'be', 'been',
  'add', 'added', 'additive', 'fix', 'fixes', 'fixed', 'make', 'made', 'use',
  'used', 'using', 'require', 'requires', 'required', 'ensure', 'ensures',
  'update', 'updated', 'change', 'changes', 'work', 'works', 'task', 'tasks',
  'pull', 'request', 'requests', 'pr', 'mr', 'all', 'every', 'each', 'into',
  'after', 'before', 'under', 'over', 'only', 'keep', 'keeps', 'keep', 'new'
]);

function tokenize(value) {
  return String(value || '').toLowerCase().match(/[a-z0-9]+/g) || [];
}

function extractOriginalTask(body, number) {
  const sourceBody = String(body || '');
  const headingMatches = sourceBody.match(/^##\s+Original task\s*$/gim) || [];
  const match = sourceBody.match(/(?:^|\n)##\s+Original task\s*\n([\s\S]*?)(?=\n##\s+|$)/i);
  if (headingMatches.length !== 1 || !match || !match[1].trim()) {
    throw new Error('Merged PR #' + number + ' must contain exactly one substantive Original task section');
  }
  const lines = match[1].split(/\r?\n/);
  const tableHeader = '| Severity | Original tasks |';
  const headerIndexes = lines.map((line, index) => line.trim() === tableHeader ? index : -1).filter((index) => index >= 0);
  if (headerIndexes.length !== 1) {
    throw new Error('Merged PR #' + number + ' must contain exactly one Original task severity-table header');
  }
  const headerIndex = headerIndexes[0];
  if (!/^\|\s*:?-{3,}:?\s*\|\s*:?-{3,}:?\s*\|$/.test(lines[headerIndex + 1] || '')) {
    throw new Error('Merged PR #' + number + ' has a malformed Original task severity-table separator');
  }
  const severityRows = new Map();
  for (let index = headerIndex + 2; index < lines.length && lines[index].trim().startsWith('|'); index += 1) {
    const row = lines[index].trim().match(/^\|\s*\*\*(Substantial|Additive|Fixes)\*\*\s*\|\s*(.*?)\s*\|$/);
    if (!row) throw new Error('Merged PR #' + number + ' has a malformed Original task severity row: ' + lines[index].trim());
    if (severityRows.has(row[1])) throw new Error('Merged PR #' + number + ' has duplicate ' + row[1] + ' rows in its Original task table');
    severityRows.set(row[1], row[2].trim());
  }
  const allSeverityLabels = lines
    .map((line) => line.match(/^\|\s*\*\*(Substantial|Additive|Fixes)\*\*/))
    .filter(Boolean)
    .map((row) => row[1]);
  const duplicateSeverities = allSeverityLabels.filter((severity, index) => allSeverityLabels.indexOf(severity) !== index);
  if (duplicateSeverities.length) {
    throw new Error('Merged PR #' + number + ' has duplicate ' + [...new Set(duplicateSeverities)].join(', ') + ' rows in its Original task table');
  }
  if (allSeverityLabels.length !== 3) {
    throw new Error('Merged PR #' + number + ' must contain exactly three severity rows in its Original task table');
  }
  for (const severity of ['Substantial', 'Additive', 'Fixes']) {
    if (!severityRows.has(severity)) {
      throw new Error('Merged PR #' + number + ' is missing the ' + severity + ' row in its Original task table');
    }
  }
  const taskValues = [...severityRows.values()].filter((value) => value && !/^[-—–]+$/.test(value));
  if (taskValues.length === 0 || taskValues.some((value) => /\b(?:TODO|TBD|PLACEHOLDER)\b/i.test(value))) {
    throw new Error('Merged PR #' + number + ' has no substantive original task in its severity table');
  }
  return match[1];
}

function parseHeaderTable(body, repository) {
  const lines = String(body || ' ').trimStart().split(/\r?\n/);
  const topHeadings = lines.filter((line) => line.startsWith('## '));
  const legacyHeadings = ['## Original task', '## Execution / implementation', '## Handoff'];
  const canonicalHeadings = ['## Problem', '## Impact', '## Original task', '## Execution / implementation', '## Handoff'];
  const legacyBody = topHeadings.join('\n') === legacyHeadings.join('\n');
  const canonicalBody = topHeadings.join('\n') === canonicalHeadings.join('\n');
  if (!legacyBody && !canonicalBody) {
    throw new Error('Development promotion PR must begin with the legacy Original task section or canonical Problem/Impact sections and use exactly the required heading order');
  }
  const originalTaskIndex = lines.indexOf('## Original task');
  if (originalTaskIndex < 0 || lines.filter((line) => line === '## Original task').length !== 1) {
    throw new Error('Development promotion PR must contain exactly one Original task section');
  }
  const heading = '### Changes included in this development release';
  const headingIndexes = lines.map((line, index) => line === heading ? index : -1).filter((index) => index >= 0);
  if (headingIndexes.length !== 1) throw new Error('Development promotion PR must contain exactly one release-table heading');
  let headingIndex = originalTaskIndex + 1;
  while (headingIndex < lines.length && !lines[headingIndex].trim()) headingIndex += 1;
  if (lines[headingIndex] !== heading) throw new Error('Original task section must begin with the development release header table');
  const severityIndexes = lines.map((line, index) => line.trim() === '| Severity | Original tasks |' ? index : -1).filter((index) => index >= 0);
  if (severityIndexes.length !== 1) throw new Error('Development promotion PR must contain exactly one severity table');
  let tableIndex = headingIndex + 1;
  while (tableIndex < lines.length && !lines[tableIndex].trim()) tableIndex += 1;
  const headerIndexes = lines.map((line, index) => line.trim() === '| PR | Change |' ? index : -1).filter((index) => index >= 0);
  if (headerIndexes.length !== 1 || headerIndexes[0] !== tableIndex ||
      !/^\|\s*:?-{3,}:?\s*\|\s*:?-{3,}:?\s*\|$/.test(lines[tableIndex + 1] || '')) {
    throw new Error('Development release header table must use exactly the columns: PR, Change');
  }
  const rows = [];
  let index = tableIndex + 2;
  while (index < lines.length && lines[index].trim().startsWith('|')) {
    const line = lines[index].trim();
    const match = line.match(/^\|\s*\[#(\d+)\]\((https:\/\/github\.com\/[^/]+\/[^/]+\/pull\/(\d+))\)\s*\|\s*([^|]+?)\s*\|$/);
    if (!match) throw new Error('Malformed development release header row ' + (index + 1) + ': ' + line);
    const number = Number(match[1]);
    if (Number(match[3]) !== number || !match[2].startsWith('https://github.com/' + repository + '/pull/')) {
      throw new Error('Header row for PR #' + number + ' must link to its exact ' + repository + ' pull request');
    }
    const description = match[4].trim();
    const words = tokenize(description);
    if (/^(todo|tbd|n\/a|misc|changes|updates?)$/i.test(description)) throw new Error('PR #' + number + ' description is a placeholder');
    if (description.length < 8 || description.length > 120 || words.length > 12 || words.length < 2) {
      throw new Error('PR #' + number + ' description must contain 2–12 words and be 8–120 characters');
    }
    rows.push({ number, description });
    index += 1;
  }
  if (rows.length === 0) throw new Error('Development release header table must contain at least one PR row');
  const allPrLinkRows = lines.filter((line) => /^\|\s*\[#\d+\]\(/.test(line));
  if (allPrLinkRows.length !== rows.length) {
    throw new Error('Development promotion body contains PR-link rows outside its single release inventory table');
  }
  if (severityIndexes[0] <= index) throw new Error('Development release header table must precede the severity table');
  return rows;
}

function normalizeSourceTitle(title) {
  return String(title || '').replace(/^(?:P[0-4]\s*-\s*|\[[0-4]\]\s+)/, '').replace(/\s+/g, ' ').trim();
}

function validateDescriptionAgainstSource(row, sourcePr) {
  extractOriginalTask(sourcePr.body, sourcePr.number);
  const expected = normalizeSourceTitle(sourcePr.title);
  if (!expected) throw new Error(`Merged PR #${row.number} has no usable source title`);
  if (row.description !== expected) {
    throw new Error(`PR #${row.number} Change must exactly match its source PR title after removing only the leading priority prefix; expected "${expected}", got "${row.description}"`);
  }
}

function isAncestorByGit(ancestor, descendant) {
  const { execFileSync } = require('node:child_process');
  try {
    execFileSync('git', ['merge-base', '--is-ancestor', ancestor, descendant], { stdio: 'ignore' });
    return true;
  } catch {
    return false;
  }
}

async function checkDevReleaseTable({ github, context, core, isAncestor = isAncestorByGit }) {
  const { owner, repo } = context.repo;
  const isDevPush = context.eventName === 'push' && context.ref === 'refs/heads/dev';
  const eventPr = context.payload.pull_request;
  const isPromotionBodyEdit = context.eventName === 'pull_request' && context.payload.action === 'edited' &&
    Object.prototype.hasOwnProperty.call(context.payload.changes || {}, 'body');
  const isReadyPromotion = context.eventName === 'pull_request' &&
    (context.payload.action === 'ready_for_review' || isPromotionBodyEdit) &&
    eventPr && eventPr.base.ref === 'main' && eventPr.head.ref === 'dev';

  if (!isDevPush && !isReadyPromotion) {
    core.info('[dev-release-table] skipped: event is not a dev push or a ready dev-to-main promotion');
    return { checked: false, reason: 'not-applicable' };
  }

  let promotionPr = eventPr;
  if (isDevPush) {
    const openPromotions = await github.paginate(github.rest.pulls.list, {
      owner, repo, state: 'open', base: 'main', head: `${owner}:dev`, per_page: 100
    });
    if (openPromotions.length === 0) {
      core.info('[dev-release-table] skipped: no open dev-to-main promotion PR exists yet');
      return { checked: false, reason: 'no-open-promotion' };
    }
    if (openPromotions.length !== 1) {
      throw new Error(`Expected one open dev-to-main promotion PR; found ${openPromotions.length}`);
    }
    promotionPr = openPromotions[0];
  }

  const devHeadSha = isDevPush ? context.sha : promotionPr.head.sha;
  if (!devHeadSha) throw new Error('Cannot resolve the exact dev head for release-table validation');

  const mergedPrs = await github.paginate(github.rest.pulls.list, {
    owner, repo, state: 'closed', base: 'dev', per_page: 100
  });
  const mergedToDev = mergedPrs.filter((pr) => pr.merged_at && pr.merge_commit_sha && pr.base && pr.base.ref === 'dev');
  const reachable = mergedToDev.filter((pr) => isAncestor(pr.merge_commit_sha, devHeadSha));
  const syncs = reachable.filter((pr) => pr.head && pr.head.ref === 'main')
    .sort((left, right) => Date.parse(left.merged_at) - Date.parse(right.merged_at));
  if (syncs.length === 0) {
    throw new Error('No reachable main-to-dev synchronization PR was found; cannot determine the development release window');
  }
  const latestSync = syncs[syncs.length - 1];
  const expected = mergedToDev.filter((pr) => {
    if (!pr.head || pr.head.ref === 'main' || Date.parse(pr.merged_at) <= Date.parse(latestSync.merged_at)) return false;
    if (!isAncestor(pr.merge_commit_sha, devHeadSha)) {
      throw new Error(`Merged PR #${pr.number} is not reachable from the exact dev head; merge history is inconsistent`);
    }
    return true;
  }).sort((left, right) => Date.parse(left.merged_at) - Date.parse(right.merged_at));

  const rows = parseHeaderTable(promotionPr.body, `${owner}/${repo}`);
  const expectedNumbers = expected.map((pr) => pr.number);
  const actualNumbers = rows.map((row) => row.number);
  const duplicates = actualNumbers.filter((number, index) => actualNumbers.indexOf(number) !== index);
  if (duplicates.length) throw new Error(`Development release header table contains duplicate PR numbers: ${[...new Set(duplicates)].map((n) => `#${n}`).join(', ')}`);
  const missing = expectedNumbers.filter((number) => !actualNumbers.includes(number));
  const unexpected = actualNumbers.filter((number) => !expectedNumbers.includes(number));
  if (missing.length || unexpected.length) {
    const parts = [];
    if (missing.length) parts.push(`missing merged dev PRs: ${missing.map((n) => `#${n}`).join(', ')}`);
    if (unexpected.length) parts.push(`not in the current dev release window: ${unexpected.map((n) => `#${n}`).join(', ')}`);
    throw new Error(`Development release header table does not match merged PR history (${parts.join('; ')})`);
  }
  if (rows.length !== expected.length) throw new Error('Development release header table row count does not match the merged PR set');

  const byNumber = new Map(expected.map((pr) => [pr.number, pr]));
  for (const row of rows) validateDescriptionAgainstSource(row, byNumber.get(row.number));
  const ordered = expectedNumbers.every((number, index) => actualNumbers[index] === number);
  if (!ordered) throw new Error(`Development release header table must follow merge order: ${expectedNumbers.map((n) => `#${n}`).join(', ') || '(none)'}`);

  core.info(`[dev-release-table] PASS: promotion PR #${promotionPr.number} lists all ${expected.length} merged PRs since main-to-dev sync #${latestSync.number}`);
  for (const row of rows) core.info(`[dev-release-table] #${row.number}: ${row.description}`);
  return { checked: true, promotionPr: promotionPr.number, syncPr: latestSync.number, mergedPrNumbers: expectedNumbers };
}

module.exports = { checkDevReleaseTable, normalizeSourceTitle, parseHeaderTable, validateDescriptionAgainstSource };
