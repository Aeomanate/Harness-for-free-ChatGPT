#!/usr/bin/env node
'use strict';

const fs = require('node:fs');
const path = require('node:path');
const { execFileSync } = require('node:child_process');
const { TextDecoder } = require('node:util');

const DEFAULT_ROOT = path.resolve(__dirname, '../../..');
const MARKDOWN_EXTENSIONS = new Set(['.md', '.mdx']);
const COMMENT_MARKERS = new Map([
  ['.py', '#'], ['.sh', '#'], ['.bash', '#'],
  ['.js', '//'], ['.mjs', '//'], ['.cjs', '//'], ['.ts', '//'],
  ['.tsx', '//'], ['.jsx', '//'], ['.c', '//'], ['.cc', '//'],
  ['.cpp', '//'], ['.cxx', '//'], ['.h', '//'], ['.hh', '//'],
  ['.hpp', '//'], ['.hxx', '//'], ['.go', '//'], ['.rs', '//'],
  ['.java', '//'], ['.cs', '//'], ['.swift', '//'], ['.kt', '//'],
  ['.kts', '//'], ['.php', '//'], ['.rb', '#'], ['.ps1', '#'],
]);
const COMMENT_RULES = [
  [/\bwe\b/i, 'first-person plural "we"'],
  [/\blet's\b/i, 'first-person plural "let\'s"'],
  [/\bour\b/i, 'first-person plural "our"'],
  [/^\s*note that\b/i, 'filler opener "Note that"'],
  [/^\s*basically\b/i, 'filler opener "Basically"'],
  [/^\s*in other words\b/i, 'filler opener "In other words"'],
  [/^\s*here we\b/i, 'filler opener "Here we"'],
  [/^\s*this means that\b/i, 'filler opener "This means that"'],
];
const CITATION_RE = /\b[A-Za-z0-9_][A-Za-z0-9_./\\-]*\.[A-Za-z0-9]{1,5}:\d+(?:[-,]\d+)*\b/g;
const EM_DASH = '\u2014';

function git(root, args, options = {}) {
  return execFileSync('git', args, {
    cwd: root,
    encoding: 'utf8',
    maxBuffer: 32 * 1024 * 1024,
    ...options,
  });
}

function trackedFiles(root) {
  return git(root, ['ls-files', '-z']).split('\0').filter(Boolean);
}

function openRegularFile(root, relativePath, flags) {
  const absolutePath = path.join(root, relativePath);
  let before;
  try { before = fs.lstatSync(absolutePath); } catch { return null; }
  if (!before.isFile()) return null;

  let fd;
  try {
    fd = fs.openSync(absolutePath, flags | (fs.constants.O_NOFOLLOW || 0));
    const opened = fs.fstatSync(fd);
    const current = fs.lstatSync(absolutePath);
    if (!opened.isFile() || !current.isFile() ||
        opened.dev !== before.dev || opened.ino !== before.ino ||
        current.dev !== opened.dev || current.ino !== opened.ino) {
      fs.closeSync(fd);
      return null;
    }
    return fd;
  } catch (error) {
    if (fd !== undefined) fs.closeSync(fd);
    if (error.code === 'ELOOP' || error.code === 'ENOENT') return null;
    throw error;
  }
}

function readText(root, relativePath) {
  let fd = null;
  try {
    fd = openRegularFile(root, relativePath, fs.constants.O_RDONLY);
    if (fd === null) return null;
    const bytes = fs.readFileSync(fd);
    if (bytes.includes(0)) return null;
    return new TextDecoder('utf-8', { fatal: true }).decode(bytes);
  } catch { return null; }
  finally { if (fd !== null) fs.closeSync(fd); }
}

function scanAscii(root, files = trackedFiles(root)) {
  const findings = [];
  for (const relativePath of files) {
    if (MARKDOWN_EXTENSIONS.has(path.extname(relativePath).toLowerCase())) continue;
    let text;
    try { text = readText(root, relativePath); } catch { continue; }
    if (text === null) continue;
    const lines = text.split(/\r?\n/);
    for (let index = 0; index < lines.length; index += 1) {
      for (const match of lines[index].matchAll(/[^\x00-\x7F]/g)) {
        const character = match[0];
        findings.push({
          location: relativePath + ':' + (index + 1),
          codePoint: 'U+' + character.codePointAt(0).toString(16).toUpperCase().padStart(4, '0'),
        });
      }
    }
  }
  return findings;
}

function scanLineCitationsInText(text, location) {
  const findings = [];
  const lines = text.split(/\r?\n/);
  for (let index = 0; index < lines.length; index += 1) {
    CITATION_RE.lastIndex = 0;
    const matches = [...lines[index].matchAll(CITATION_RE)];
    for (const match of matches) {
      findings.push({ location: location + ':' + (index + 1), citation: match[0] });
    }
  }
  return findings;
}

function scanLineCitations(root, files = trackedFiles(root), options = {}) {
  const findings = [];
  for (const relativePath of files) {
    let text;
    try { text = readText(root, relativePath); } catch { continue; }
    if (text === null) continue;
    findings.push(...scanLineCitationsInText(text, relativePath));
  }

  if (options.prBodyFile) {
    const body = fs.readFileSync(options.prBodyFile, 'utf8');
    findings.push(...scanLineCitationsInText(body, 'pull request body'));
  }

  if (options.commitRange) {
    const commits = git(root, ['log', '--format=%H', options.commitRange])
      .split(/\r?\n/).filter(Boolean);
    for (const sha of commits) {
      const message = git(root, ['show', '-s', '--format=%B', sha]);
      findings.push(...scanLineCitationsInText(message, 'commit ' + sha.slice(0, 12)));
    }
  }
  return findings;
}

function parseAddedCommentLines(diffText) {
  const result = [];
  let file = null;
  let lineNumber = null;
  for (const raw of diffText.split(/\r?\n/)) {
    if (raw.startsWith('+++ b/')) {
      file = raw.slice(6);
      lineNumber = null;
      continue;
    }
    if (raw.startsWith('+++ ') || raw.startsWith('--- ')) continue;
    if (raw.startsWith('@@')) {
      const match = raw.match(/^\@\@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? \@\@/);
      lineNumber = match ? Number(match[1]) : null;
      continue;
    }
    if (file === null || lineNumber === null || raw.startsWith('\\')) continue;
    if (raw.startsWith('+')) {
      result.push({ file, lineNumber, content: raw.slice(1) });
      lineNumber += 1;
    } else if (raw.startsWith('-')) {
      continue;
    } else {
      lineNumber += 1;
    }
  }
  return result;
}

function scanCommentStyle(diffText) {
  const findings = [];
  const added = parseAddedCommentLines(diffText);
  let block = null;

  function closeBlock() {
    if (block && block.length > 4) {
      findings.push({
        location: block[0].file + ':' + block[0].lineNumber + '-' + block[block.length - 1].lineNumber,
        reason: 'added comment block exceeds the four-line limit',
      });
    }
    block = null;
  }

  for (const item of added) {
    const extension = path.extname(item.file).toLowerCase();
    const marker = COMMENT_MARKERS.get(extension);
    const stripped = item.content.trimStart();
    const comment = marker && stripped.startsWith(marker)
      ? stripped.slice(marker.length).trim()
      : null;

    if (comment === null) {
      closeBlock();
      continue;
    }

    if (block && block[0].file === item.file &&
        item.lineNumber === block[block.length - 1].lineNumber + 1) {
      block.push(item);
    } else {
      closeBlock();
      block = [item];
    }

    for (const [pattern, reason] of COMMENT_RULES) {
      if (pattern.test(comment)) {
        findings.push({ location: item.file + ':' + item.lineNumber, reason });
        break;
      }
    }
  }
  closeBlock();
  return findings;
}

function changedTextFiles(root, range) {
  if (!range) throw new Error('--diff-range is required for em-dash checks');
  return git(root, ['diff', '--name-only', '-z', range, '--'])
    .split('\0')
    .filter(Boolean)
    .filter(file => fs.existsSync(path.join(root, file)))
    .filter(file => { try { return readText(root, file) !== null; } catch { return false; } });
}

function findEmDashes(text) {
  const findings = [];
  const lines = text.split(/\r?\n/);
  for (let index = 0; index < lines.length; index += 1) {
    const count = [...lines[index]].filter(character => character === EM_DASH).length;
    if (count) findings.push({ line: index + 1, count });
  }
  return findings;
}

function fixChangedTextEmDashes(root, range) {
  const changed = [];
  for (const relativePath of changedTextFiles(root, range)) {
    const fd = openRegularFile(root, relativePath, fs.constants.O_RDWR);
    if (fd === null) continue;
    try {
      const bytes = fs.readFileSync(fd);
      if (bytes.includes(0)) continue;
      let original;
      try { original = new TextDecoder('utf-8', { fatal: true }).decode(bytes); }
      catch { continue; }
      const findings = findEmDashes(original);
      if (!findings.length) continue;
      const updated = original.replaceAll(EM_DASH, '-');
      fs.writeSync(fd, updated, 0, 'utf8');
      fs.ftruncateSync(fd, Buffer.byteLength(updated, 'utf8'));
      changed.push({ file: relativePath, lines: findings });
    } finally {
      fs.closeSync(fd);
    }
  }
  return changed;
}

function checkChangedTextEmDashes(root, range) {
  const findings = [];
  for (const relativePath of changedTextFiles(root, range)) {
    const text = readText(root, relativePath);
    if (text === null) continue;
    for (const hit of findEmDashes(text)) {
      findings.push({ location: relativePath + ':' + hit.line, count: hit.count });
    }
  }
  return findings;
}

function selfTest() {
  const assert = require('node:assert/strict');
  const sampleCitation = ['service.cpp', ':', '42-44'].join('');
  assert.deepEqual(scanLineCitationsInText('See ' + sampleCitation + '.', 'fixture'), [
    { location: 'fixture:1', citation: sampleCitation },
  ]);
  assert.deepEqual(scanLineCitationsInText('See service.cpp without a line.', 'fixture'), []);
  const citationRoot = fs.mkdtempSync(path.join(require('node:os').tmpdir(), 'harness-citations-'));
  try {
    fs.mkdirSync(path.join(citationRoot, 'docs'));
    fs.mkdirSync(path.join(citationRoot, 'src'));
    fs.writeFileSync(path.join(citationRoot, 'docs', 'guide.md'), 'See ' + sampleCitation + '.\\n');
    fs.writeFileSync(path.join(citationRoot, 'src', 'source.cpp'), 'See ' + sampleCitation + '.\\n');
    execFileSync('git', ['init', '-q'], { cwd: citationRoot });
    execFileSync('git', ['-c', 'user.name=Test', '-c', 'user.email=test@example.invalid', 'add', 'docs/guide.md', 'src/source.cpp'], { cwd: citationRoot });
    execFileSync('git', ['-c', 'user.name=Test', '-c', 'user.email=test@example.invalid', 'commit', '-qm', 'base'], { cwd: citationRoot });
    const citationBase = git(citationRoot, ['rev-parse', 'HEAD']).trim();
    execFileSync('git', ['-c', 'user.name=Test', '-c', 'user.email=test@example.invalid', 'commit', '--allow-empty', '-qm', 'Reference ' + sampleCitation], { cwd: citationRoot });
    const bodyFile = path.join(citationRoot, 'pull-request-body.md');
    fs.writeFileSync(bodyFile, 'PR reference ' + sampleCitation + '.\\n');
    const contexts = scanLineCitations(citationRoot, ['docs/guide.md', 'src/source.cpp'], {
      prBodyFile: bodyFile,
      commitRange: citationBase + '..HEAD',
    });
    assert.ok(contexts.some(item => item.location === 'docs/guide.md' + ':1'));
    assert.ok(contexts.some(item => item.location === 'src/source.cpp' + ':1'));
    assert.ok(contexts.some(item => item.location === 'pull request body:1'));
    assert.ok(contexts.some(item => item.location.startsWith('commit ')));
  } finally {
    fs.rmSync(citationRoot, { recursive: true, force: true });
  }
  const diff = [
    'diff --git a/src/example.cpp b/src/example.cpp',
    '--- a/src/example.cpp',
    '+++ b/src/example.cpp',
    '@@ -1,0 +1,3 @@',
    '+// We should avoid this wording.',
    '+// Second comment line.',
    '+int value = 1;',
  ].join('\n');
  assert.deepEqual(scanCommentStyle(diff), [
    { location: 'src/example.cpp' + ':1', reason: 'first-person plural "we"' },
  ]);
  const longBlock = [
    '+++ b/src/example.cpp',
    '@@ -0,0 +1,5 @@',
    '+// one',
    '+// two',
    '+// three',
    '+// four',
    '+// five',
  ].join('\n');
  assert.equal(scanCommentStyle(longBlock).length, 1);
  const asciiRoot = fs.mkdtempSync(path.join(require('node:os').tmpdir(), 'harness-ascii-'));
  try {
    fs.mkdirSync(path.join(asciiRoot, 'docs'));
    fs.writeFileSync(path.join(asciiRoot, 'code.js'), 'const mark = "' + String.fromCodePoint(0xE9) + '";\n');
    fs.writeFileSync(path.join(asciiRoot, 'docs', 'guide.md'), 'A typographic mark ' + EM_DASH + ' is permitted here.\n');
    fs.writeFileSync(path.join(asciiRoot, 'binary.bin'), Buffer.from([0xFF, 0xFE]));
    assert.deepEqual(scanAscii(asciiRoot, ['code.js', 'docs/guide.md', 'binary.bin']), [
      { location: 'code.js' + ':1', codePoint: 'U+00E9' },
    ]);
  } finally {
    fs.rmSync(asciiRoot, { recursive: true, force: true });
  }
  const fixRoot = fs.mkdtempSync(path.join(require('node:os').tmpdir(), 'harness-dash-'));
  try {
    execFileSync('git', ['init', '-q'], { cwd: fixRoot });
    fs.writeFileSync(path.join(fixRoot, 'guide.md'), 'One ' + EM_DASH + ' two ' + String.fromCodePoint(0xB7) + '.\n');
    fs.writeFileSync(path.join(fixRoot, 'source.cpp'), 'const value = "' + EM_DASH + '";\n');
    execFileSync('git', ['add', 'guide.md', 'source.cpp'], { cwd: fixRoot });
    execFileSync('git', ['-c', 'user.name=Test', '-c', 'user.email=test@example.invalid', 'commit', '-qm', 'base'], { cwd: fixRoot });
    fs.writeFileSync(path.join(fixRoot, 'guide.md'), 'One ' + EM_DASH + ' two updated ' + String.fromCodePoint(0xB7) + '.\n');
    fs.writeFileSync(path.join(fixRoot, 'source.cpp'), 'const value = "' + EM_DASH + ' updated";\n');
    execFileSync('git', ['add', 'guide.md', 'source.cpp'], { cwd: fixRoot });
    execFileSync('git', ['-c', 'user.name=Test', '-c', 'user.email=test@example.invalid', 'commit', '-qm', 'head'], { cwd: fixRoot });
    const range = git(fixRoot, ['rev-parse', 'HEAD^']).trim() + '..HEAD';
    assert.equal(checkChangedTextEmDashes(fixRoot, range).length, 2);
    assert.equal(fixChangedTextEmDashes(fixRoot, range).length, 2);
    assert.equal(checkChangedTextEmDashes(fixRoot, range).length, 0);
    assert.deepEqual(scanAscii(fixRoot, ['source.cpp']), []);
    assert.equal(fs.readFileSync(path.join(fixRoot, 'guide.md'), 'utf8').includes(String.fromCodePoint(0xB7)), true);
  } finally {
    fs.rmSync(fixRoot, { recursive: true, force: true });
  }

  const symlinkRoot = fs.mkdtempSync(path.join(require('node:os').tmpdir(), 'harness-symlink-'));
  try {
    const repository = path.join(symlinkRoot, 'repo');
    const outsideFile = path.join(symlinkRoot, 'outside.md');
    fs.mkdirSync(repository);
    fs.writeFileSync(outsideFile, 'Outside content ' + EM_DASH + ' must remain unchanged.\n');
    execFileSync('git', ['init', '-q'], { cwd: repository });
    execFileSync('git', ['-c', 'user.name=Test', '-c', 'user.email=test@example.invalid',
      'commit', '--allow-empty', '-qm', 'base'], { cwd: repository });
    const base = git(repository, ['rev-parse', 'HEAD']).trim();
    fs.symlinkSync(outsideFile, path.join(repository, 'linked.md'));
    execFileSync('git', ['add', 'linked.md'], { cwd: repository });
    execFileSync('git', ['-c', 'user.name=Test', '-c', 'user.email=test@example.invalid',
      'commit', '-qm', 'add symlink'], { cwd: repository });
    const range = base + '..HEAD';
    assert.deepEqual(fixChangedTextEmDashes(repository, range), []);
    assert.deepEqual(checkChangedTextEmDashes(repository, range), []);
    assert.ok(fs.readFileSync(outsideFile, 'utf8').includes(EM_DASH));
  } finally {
    fs.rmSync(symlinkRoot, { recursive: true, force: true });
  }
}

function parseArgs(argv) {
  const options = { root: DEFAULT_ROOT, ascii: false, citations: false, commentStyle: false };
  for (let index = 0; index < argv.length; index += 1) {
    const arg = argv[index];
    if (arg === '--root') options.root = path.resolve(argv[++index]);
    else if (arg === '--diff-range') options.diffRange = argv[++index];
    else if (arg === '--commit-range') options.commitRange = argv[++index];
    else if (arg === '--pr-body-file') options.prBodyFile = argv[++index];
    else if (arg === '--ascii') options.ascii = true;
    else if (arg === '--citations') options.citations = true;
    else if (arg === '--comment-style') options.commentStyle = true;
    else if (arg === '--check-em-dashes') options.checkEmDashes = true;
    else if (arg === '--fix-em-dashes') options.fixEmDashes = true;
    else if (arg === '--self-test') options.selfTest = true;
    else throw new Error('Unknown argument: ' + arg);
  }
  if (options.checkEmDashes && options.fixEmDashes) throw new Error('Choose either --check-em-dashes or --fix-em-dashes');
  return options;
}

function main() {
  const options = parseArgs(process.argv.slice(2));
  if (options.selfTest) {
    selfTest();
    console.log('[content-policy] self-test passed');
    return 0;
  }

  const findings = [];
  if (options.ascii) {
    for (const hit of scanAscii(options.root)) findings.push({ category: 'ASCII policy', ...hit });
  }
  if (options.citations) {
    for (const hit of scanLineCitations(options.root, trackedFiles(options.root), options)) {
      findings.push({ category: 'line citation', ...hit });
    }
  }
  if (options.commentStyle) {
    if (!options.diffRange) throw new Error('--diff-range is required for --comment-style');
    const diff = git(options.root, ['diff', '--unified=0', '--no-ext-diff', options.diffRange, '--']);
    for (const hit of scanCommentStyle(diff)) findings.push({ category: 'comment style', ...hit });
  }
  if (options.checkEmDashes) {
    if (!options.diffRange) throw new Error('--diff-range is required for --check-em-dashes');
    for (const hit of checkChangedTextEmDashes(options.root, options.diffRange)) {
      findings.push({ category: 'em dash', ...hit, instruction: 'Run --fix-em-dashes, commit the correction and re-run CI.' });
    }
  }
  if (options.fixEmDashes) {
    if (!options.diffRange) throw new Error('--diff-range is required for --fix-em-dashes');
    const fixed = fixChangedTextEmDashes(options.root, options.diffRange);
    if (!fixed.length) {
      console.log('[content-policy] no em dashes found in changed text files');
      return 0;
    }
    for (const file of fixed) {
      const lines = file.lines.map(item => item.line + ' (' + item.count + ')').join(', ');
      console.log('[content-policy] fixed ' + file.file + ': line(s) ' + lines);
    }
    console.log('[content-policy] review the diff, commit the fix and re-run validation');
    return 0;
  }

  if (findings.length) {
    for (const finding of findings) {
      const category = finding.category;
      const details = { ...finding };
      delete details.category;
      console.error('[content-policy] ' + category + ': ' + JSON.stringify(details));
    }
    console.error('[content-policy] failed with ' + findings.length + ' finding(s)');
    return 1;
  }
  console.log('[content-policy] all selected checks passed');
  return 0;
}

if (require.main === module) {
  try { process.exitCode = main(); }
  catch (error) {
    console.error('[content-policy] ERROR: ' + error.message);
    process.exitCode = 2;
  }
}

module.exports = {
  scanAscii,
  scanLineCitations,
  scanLineCitationsInText,
  scanCommentStyle,
  checkChangedTextEmDashes,
  fixChangedTextEmDashes,
  parseAddedCommentLines,
};
