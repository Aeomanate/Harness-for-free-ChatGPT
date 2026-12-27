'use strict';
const fs = require('node:fs');

function cleanLinkText(value) {
  return String(value || '').replace(/[\[\]\r\n]/g, ' ').replace(/\s+/g, ' ').trim();
}
function escapeMarkdownText(value) {
  return String(value || '')
    .replace(/\\/g, '\\\\')
    .replace(/([\x60*_{}\[\]()#+!|])/g, '\\$1')
    .replace(/^([+-])\s/, '\\$1 ')
    .replace(/^(\d+)\./, '$1\\.')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}
function shorten(value, limit = 120) {
  const text = String(value || '').replace(/\s+/g, ' ').trim();
  if (text.length <= limit) return text;
  const sentence = text.match(/^.*?[.!?](?:\s|$)/);
  if (sentence && sentence[0].trim().length <= limit) return sentence[0].trim();
  const prefix = text.slice(0, limit - 1);
  const boundary = prefix.lastIndexOf(' ');
  return (boundary > 70 ? prefix.slice(0, boundary) : prefix).trim().replace(/[.,;:]$/, '') + '…';
}
function sectionText(body, heading) {
  const lines = String(body || '').replace(/\r/g, '').split('\n');
  const start = lines.findIndex((line) => new RegExp('^##\\s+' + heading + '\\s*$', 'i').test(line.trim()));
  if (start < 0) return '';
  const content = [];
  for (let i = start + 1; i < lines.length; i += 1) {
    if (/^#{1,2}\s+/.test(lines[i].trim())) break;
    content.push(lines[i]);
  }
  return content.join('\n').trim();
}
function firstNarrative(body, heading) {
  const content = sectionText(body, heading);
  const paragraph = content.split(/\n\s*\n/).map((v) => v.trim()).find((v) => v && !v.startsWith('|') && !v.startsWith('>') && !v.startsWith('- '));
  return paragraph ? paragraph.replace(/\s+/g, ' ').trim() : '';
}
function firstImplementationChange(body) {
  const content = sectionText(body, 'Execution / implementation');
  const line = content.split('\n').map((v) => v.trim()).find((v) => /^[-*]\s+/.test(v));
  return line ? line.replace(/^[-*]\s+/, '').replace(/\s+/g, ' ').trim() : '';
}
function parsePromotionRows(body) {
  const lines = String(body || '').replace(/\r/g, '').split('\n');
  const heading = '### Changes included in this development release';
  const start = lines.indexOf(heading);
  if (start < 0) return [];
  let index = start + 1;
  while (index < lines.length && !lines[index].trim()) index += 1;
  const header = (lines[index] || '').trim();
  const modern = header === '| PR | Problem | Change |';
  const legacy = header === '| PR | Change |';
  if (!modern && !legacy) throw new Error('Promotion PR has an unsupported development release table schema');
  index += 2;
  const rows = [];
  while (index < lines.length && lines[index].trim().startsWith('|')) {
    const line = lines[index].trim();
    const match = modern
      ? line.match(/^\|\s*\[#(\d+)\]\((https:\/\/github\.com\/[^/]+\/[^/]+\/pull\/(\d+))\)\s*\|\s*([^|]+?)\s*\|\s*([^|]+?)\s*\|$/)
      : line.match(/^\|\s*\[#(\d+)\]\((https:\/\/github\.com\/[^/]+\/[^/]+\/pull\/(\d+))\)\s*\|\s*([^|]+?)\s*\|$/);
    if (!match) throw new Error('Malformed promotion table row: ' + line);
    const number = Number(match[1]);
    if (Number(match[3]) !== number) throw new Error('Promotion table PR link identity mismatch for #' + number);
    const problem = modern ? match[4].trim() : '';
    const change = modern ? match[5].trim() : match[4].trim();
    if (modern && (!problem || !change || problem.length > 120 || change.length > 120)) {
      throw new Error('Promotion table Problem and Change cells must be non-empty and at most 120 characters for PR #' + number);
    }
    rows.push({ number, problem, change });
    index += 1;
  }
  return rows;
}
function promotionRowIndex(promotions) {
  const modernRows = new Map();
  const legacyRows = new Map();
  for (const promotion of promotions || []) {
    if (promotion.baseRefName && promotion.baseRefName !== 'main') continue;
    if (promotion.headRefName && promotion.headRefName !== 'dev') continue;
    for (const row of parsePromotionRows(promotion.body)) {
      const target = row.problem ? modernRows : legacyRows;
      const existing = target.get(row.number);
      if (existing && (existing.problem !== row.problem || existing.change !== row.change)) {
        throw new Error('Conflicting ' + (row.problem ? 'modern' : 'legacy') + ' promotion table rows for PR #' + row.number);
      }
      target.set(row.number, row);
    }
  }
  // A modern Problem/Change row is authoritative. Legacy Change-only rows remain
  // usable only for PRs that have not yet appeared in a modern promotion inventory.
  return new Map([...legacyRows, ...modernRows]);
}
function summarizePr(pr, tableRow, mode, allowLegacy) {
  if (mode === 'stable' && (!tableRow || !tableRow.problem || !tableRow.change) && !allowLegacy) {
    throw new Error('Stable release PR #' + pr.number + ' is missing its authoritative Problem/Change row in the dev promotion table');
  }
  const problem = tableRow && tableRow.problem
    ? tableRow.problem
    : firstNarrative(pr.body, 'Problem') || firstNarrative(pr.body, 'Original task') || pr.title;
  const change = tableRow && tableRow.change
    ? tableRow.change
    : firstImplementationChange(pr.body) || pr.title;
  const author = (pr.author && pr.author.login) || (typeof pr.author === 'string' ? pr.author : '') ||
    (pr.user && pr.user.login) || '';
  if (!author) throw new Error('Merged PR #' + pr.number + ' has no author metadata');
  return {
    problem: shorten(problem),
    change: shorten(change),
    author: cleanLinkText(author),
    source: tableRow && tableRow.problem ? 'table' : (mode === 'dev' ? 'interim' : 'legacy')
  };
}
function buildReleaseNotes({ mode, mergeShas, prs, promotions = [], allowLegacy = false }) {
  if (!['dev', 'stable'].includes(mode)) throw new Error('Unsupported release-note mode: ' + mode);
  if (!Array.isArray(mergeShas) || mergeShas.length === 0) throw new Error('Cannot publish ' + mode + ' release notes without merged development PRs');
  const duplicateShas = mergeShas.filter((sha, index) => mergeShas.indexOf(sha) !== index);
  if (duplicateShas.length) throw new Error('Duplicate development merge in release-note input: ' + duplicateShas[0]);
  const index = new Map();
  for (const pr of prs) {
    const sha = pr.mergeCommit && pr.mergeCommit.oid;
    if (!sha || pr.baseRefName !== 'dev' || !pr.mergedAt) continue;
    if (!index.has(sha)) index.set(sha, []);
    index.get(sha).push(pr);
  }
  const tableRows = promotionRowIndex(promotions);
  const seen = new Set();
  const entries = mergeShas.map((sha) => {
    if (seen.has(sha)) throw new Error('Duplicate development merge in release-note input: ' + sha);
    seen.add(sha);
    const matches = index.get(sha) || [];
    if (matches.length !== 1) throw new Error('Expected exactly one merged-to-dev PR for merge ' + sha + '; found ' + matches.length);
    const pr = matches[0];
    const number = Number(pr.number);
    const title = escapeMarkdownText(cleanLinkText(pr.title));
    const url = String(pr.url || '');
    if (!Number.isInteger(number) || number <= 0 || !title || !pr.title ||
        !/^https:\/\/github\.com\/[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+\/pull\/\d+$/.test(url) ||
        !url.endsWith('/pull/' + number)) {
      throw new Error('Merged PR metadata is incomplete or unsafe for merge ' + sha);
    }
    const summary = summarizePr(pr, tableRows.get(number), mode, allowLegacy);
    return { number, url, problem: escapeMarkdownText(summary.problem), change: escapeMarkdownText(summary.change),
      author: escapeMarkdownText('@' + summary.author), source: summary.source };
  });
  const heading = mode === 'dev' ? '## Development change' : '## Changes included in this stable release';
  const source = entries.some((entry) => entry.source !== 'table')
    ? (mode === 'dev' ? 'interim' : 'legacy') : 'table';
  return [
    '<!-- harness-release-notes:v2;source=' + source + ' -->',
    heading, '',
    '| PR | Problem | Change | Author |',
    '|---|---|---|---|',
    ...entries.map((entry) => '| [#' + entry.number + '](' + entry.url + ') | ' + entry.problem + ' | ' +
      entry.change + ' | ' + entry.author + ' |')
  ].join('\n') + '\n';
}
function parseArgs(argv) {
  const options = {};
  for (let i = 0; i < argv.length; i += 1) {
    const key = argv[i];
    if (!key.startsWith('--') || !argv[i + 1]) throw new Error('Invalid argument: ' + key);
    options[key.slice(2)] = argv[++i];
  }
  return options;
}
if (require.main === module) {
  try {
    const options = parseArgs(process.argv.slice(2));
    const raw = JSON.parse(fs.readFileSync(options['prs-file'], 'utf8'));
    const prs = Array.isArray(raw) ? raw : raw.prs;
    const promotions = options['promotions-file']
      ? JSON.parse(fs.readFileSync(options['promotions-file'], 'utf8')) : (raw.promotions || []);
    const allowLegacy = options['allow-legacy'] === 'true';
    const shas = options.mode === 'dev' ? [options['merge-sha']] :
      fs.readFileSync(options['merge-shas-file'], 'utf8').split(/\r?\n/).map((v) => v.trim()).filter(Boolean);
    process.stdout.write(buildReleaseNotes({ mode: options.mode, mergeShas: shas, prs, promotions, allowLegacy }));
  } catch (error) {
    process.stderr.write('[release-notes] ERROR: ' + error.message + '\n');
    process.exitCode = 2;
  }
}
module.exports = { buildReleaseNotes, parsePromotionRows, promotionRowIndex, summarizePr };
