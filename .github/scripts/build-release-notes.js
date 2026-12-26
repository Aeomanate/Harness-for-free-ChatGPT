'use strict';
const fs = require('node:fs');

function cleanLinkText(value) {
  return String(value || '').replace(/[\[\]\r\n]/g, ' ').replace(/\s+/g, ' ').trim();
}
function sectionSummary(body, heading) {
  const lines = String(body || '').replace(/\r/g, '').split('\n');
  const start = lines.findIndex((line) => new RegExp('^##\\s+' + heading + '\\s*$', 'i').test(line.trim()));
  if (start < 0) return '';
  const content = [];
  for (let i = start + 1; i < lines.length; i += 1) {
    if (/^#{1,2}\s+/.test(lines[i].trim())) break;
    content.push(lines[i]);
  }
  const paragraphs = content.join('\n').split(/\n\s*\n/).map((value) => value.replace(/\s+/g, ' ').trim()).filter(Boolean);
  return (paragraphs[0] || '').slice(0, 500);
}
function escapeMarkdownText(value) {
  return String(value || '')
    .replace(/\\/g, '\\\\')
    .replace(/([\x60*_{}\[\]()#+!|>])/g, '\\$1')
    .replace(/^([+-])\s/, '\\$1 ')
    .replace(/^(\d+)\./, '$1\\.')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}
function summarizePr(pr) {
  const problem = sectionSummary(pr.body, 'Problem');
  const impact = sectionSummary(pr.body, 'Impact');
  if (!problem || !impact) throw new Error('Merged PR #' + pr.number + ' requires non-empty Problem and Impact sections');
  return [problem, impact].map(escapeMarkdownText).join(' ');
}
function buildReleaseNotes({ mode, mergeShas, prs }) {
  if (!['dev', 'stable'].includes(mode)) throw new Error('Unsupported release-note mode: ' + mode);
  if (!Array.isArray(mergeShas) || mergeShas.length === 0) throw new Error('Cannot publish ' + mode + ' release notes without merged development PRs');
  const index = new Map();
  for (const pr of prs) {
    const sha = pr.mergeCommit && pr.mergeCommit.oid;
    if (!sha || pr.baseRefName !== 'dev' || !pr.mergedAt) continue;
    if (!index.has(sha)) index.set(sha, []);
    index.get(sha).push(pr);
  }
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
    return { number, title, url, summary: summarizePr(pr) };
  });
  const heading = mode === 'dev' ? '## Development change' : '## Changes included in this stable release';
  return [heading, '', ...entries.flatMap((entry) => [
    '### [#' + entry.number + ' — ' + entry.title + '](' + entry.url + ')', '', entry.summary, ''
  ])].join('\n').trim() + '\n';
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
    const prs = JSON.parse(fs.readFileSync(options['prs-file'], 'utf8'));
    const shas = options.mode === 'dev' ? [options['merge-sha']] :
      fs.readFileSync(options['merge-shas-file'], 'utf8').split(/\r?\n/).map((v) => v.trim()).filter(Boolean);
    process.stdout.write(buildReleaseNotes({ mode: options.mode, mergeShas: shas, prs }));
  } catch (error) {
    process.stderr.write('[release-notes] ERROR: ' + error.message + '\n');
    process.exitCode = 2;
  }
}
module.exports = { buildReleaseNotes, sectionSummary, summarizePr };
