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
function summarizePr(pr) {
  const summary = [sectionSummary(pr.body, 'Problem'), sectionSummary(pr.body, 'Impact')].filter(Boolean).join(' ');
  if (!summary) throw new Error('Merged PR #' + pr.number + ' has no non-empty Problem or Impact summary');
  return summary;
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
    if (!Number.isInteger(Number(pr.number)) || Number(pr.number) <= 0 || !pr.url || !pr.title) throw new Error('Merged PR metadata is incomplete for merge ' + sha);
    return { number: Number(pr.number), title: cleanLinkText(pr.title), url: pr.url, summary: summarizePr(pr) };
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
