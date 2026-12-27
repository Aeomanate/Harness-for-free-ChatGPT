'use strict';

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
  const headerIndexes = lines.map((line, index) => line.trim() === '| PR | Problem | Change |' ? index : -1).filter((index) => index >= 0);
  if (headerIndexes.length !== 1 || headerIndexes[0] !== tableIndex ||
      !/^\|\s*:?-{3,}:?\s*\|\s*:?-{3,}:?\s*\|\s*:?-{3,}:?\s*\|$/.test(lines[tableIndex + 1] || '')) {
    throw new Error('Development release header table must use exactly the columns: PR, Problem, Change');
  }
  const rows = [];
  let index = tableIndex + 2;
  while (index < lines.length && lines[index].trim().startsWith('|')) {
    const line = lines[index].trim();
    const match = line.match(/^\|\s*\[#(\d+)\]\((https:\/\/github\.com\/[^/]+\/[^/]+\/pull\/(\d+))\)\s*\|\s*([^|]*?)\s*\|\s*([^|]*?)\s*\|$/);
    if (!match) throw new Error('Malformed development release header row ' + (index + 1) + ': ' + line);
    const number = Number(match[1]);
    if (Number(match[3]) !== number || !match[2].startsWith('https://github.com/' + repository + '/pull/')) {
      throw new Error('Header row for PR #' + number + ' must link to its exact ' + repository + ' pull request');
    }
    const problem = match[4].trim();
    const description = match[5].trim();
    if (!problem) throw new Error('PR #' + number + ' Problem must be non-empty');
    if (!description) throw new Error('PR #' + number + ' Change must be non-empty');
    if (problem.length > 120) throw new Error('PR #' + number + ' Problem must be at most 120 characters');
    if (description.length > 120) throw new Error('PR #' + number + ' Change must be at most 120 characters');
    rows.push({ number, problem, description });
    index += 1;
  }
  if (rows.length === 0) throw new Error('Development release header table must contain at least one PR row');
  const allPrLinkRows = lines.filter((line) => /^\|\s*\[#\d+\]/.test(line));
  if (allPrLinkRows.length !== rows.length) {
    throw new Error('Development promotion body contains PR-link rows outside its single release inventory table');
  }
  if (severityIndexes[0] <= index) throw new Error('Development release header table must precede the severity table');
  return rows;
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

function secondParentByGit(mergeSha) {
  const { execFileSync } = require('node:child_process');
  try {
    return execFileSync('git', ['rev-parse', mergeSha + '^2'], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim();
  } catch {
    throw new Error('Cannot resolve main parent of synchronization merge ' + mergeSha);
  }
}

async function checkDevReleaseTable({ github, context, core, isAncestor = isAncestorByGit, getSecondParent = secondParentByGit }) {
  const { owner, repo } = context.repo;
  const isDevPush = context.eventName === 'push' && context.ref === 'refs/heads/dev';
  const eventPr = context.payload.pull_request;
  const isPromotionBodyEdit = context.eventName === 'pull_request' && context.payload.action === 'edited' &&
    Object.prototype.hasOwnProperty.call(context.payload.changes || {}, 'body');
  const isReadyPromotion = context.eventName === 'pull_request' &&
    (context.payload.action === 'ready_for_review' || isPromotionBodyEdit) &&
    eventPr && eventPr.base.ref === 'main' && eventPr.head.ref === 'dev';

  if (!isDevPush && !isReadyPromotion) {
    core.info('[dev-release-table] skipped: event is not a dev push or a ready/body-edited dev-to-main promotion');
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

  const mergedPrs = (await github.paginate(github.rest.pulls.list, {
    owner, repo, state: 'closed', base: 'dev', per_page: 100
  })).map((pr) => ({
    number: pr.number,
    merged_at: pr.merged_at,
    merge_commit_sha: pr.merge_commit_sha,
    base: { ref: pr.base && pr.base.ref },
    head: { ref: pr.head && pr.head.ref }
  }));
  const mergedToDev = mergedPrs.filter((pr) => pr.merged_at && pr.merge_commit_sha && pr.base.ref === 'dev')
    .sort((left, right) => Date.parse(left.merged_at) - Date.parse(right.merged_at));
  const expected = [];
  let latestSync = null;
  for (const pr of mergedToDev) {
    if (pr.head && pr.head.ref === 'main') {
      if (!isAncestor(pr.merge_commit_sha, devHeadSha)) continue;
      latestSync = pr;
      const mainParent = getSecondParent(pr.merge_commit_sha);
      if (!mainParent) throw new Error(`Cannot resolve main parent for synchronization PR #${pr.number}`);
      const before = expected.length;
      const retained = expected.filter((candidate) => !isAncestor(candidate.merge_commit_sha, mainParent));
      expected.splice(0, expected.length, ...retained);
      core.info(`[dev-release-table] sync #${pr.number} removed ${before - retained.length} already-promoted dev PR(s); retained ${retained.length}`);
      continue;
    }
    expected.push(pr);
  }
  if (!latestSync) {
    throw new Error('No reachable main-to-dev synchronization PR was found; cannot determine the development release window');
  }
  const unreachable = expected.filter((pr) => !isAncestor(pr.merge_commit_sha, devHeadSha));
  if (unreachable.length) {
    throw new Error(`Merged PRs still outstanding outside the exact dev head: ${unreachable.map((pr) => `#${pr.number}`).join(', ')}`);
  }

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

  const ordered = expectedNumbers.every((number, index) => actualNumbers[index] === number);
  if (!ordered) throw new Error(`Development release header table must follow merge order: ${expectedNumbers.map((n) => `#${n}`).join(', ') || '(none)'}`);

  core.info(`[dev-release-table] PASS: promotion PR #${promotionPr.number} lists all ${expected.length} outstanding dev PRs after sync filtering (latest sync #${latestSync.number})`);
  for (const row of rows) core.info(`[dev-release-table] #${row.number}: problem=${row.problem}; change=${row.description}`);
  return { checked: true, promotionPr: promotionPr.number, syncPr: latestSync.number, mergedPrNumbers: expectedNumbers };
}

module.exports = { checkDevReleaseTable, parseHeaderTable };
