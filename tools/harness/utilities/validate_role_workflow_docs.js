#!/usr/bin/env node
'use strict';

const fs = require('node:fs');
const path = require('node:path');

const DEFAULT_ROOT = path.resolve(__dirname, '../../..');
const ROLE_SECTIONS = ['Purpose', 'Inputs', 'Required work', 'Output', 'Boundaries'];

function markdownFiles(directory) {
  if (!fs.existsSync(directory)) return [];
  return fs.readdirSync(directory, { withFileTypes: true })
    .filter(entry => entry.isFile() && /\.md$/i.test(entry.name))
    .map(entry => entry.name)
    .filter(name => name.toLowerCase() !== 'readme.md')
    .sort();
}

function localMarkdownLinks(content) {
  const links = [];
  const expression = /\[[^\]]+\]\(([^)#]+\.md)(?:#[^)]*)?\)/g;
  for (const match of content.matchAll(expression)) {
    if (/^(?:https?:)?\/\//i.test(match[1])) continue;
    links.push(match[1]);
  }
  return links;
}

function checkIndex(root, indexPath, expectedFiles, label) {
  const findings = [];
  const absoluteIndex = path.join(root, indexPath);
  if (!fs.existsSync(absoluteIndex)) {
    return [{ location: indexPath, reason: 'required index is missing' }];
  }
  const content = fs.readFileSync(absoluteIndex, 'utf8');
  const links = localMarkdownLinks(content);
  const linked = new Set();

  for (const link of links) {
    const target = path.resolve(path.dirname(absoluteIndex), link);
    const relativeTarget = path.relative(root, target).split(path.sep).join('/');
    if (!fs.existsSync(target)) {
      findings.push({ location: indexPath, reason: 'broken local link to ' + link });
      continue;
    }
    linked.add(relativeTarget);
  }

  for (const expected of expectedFiles) {
    if (!linked.has(expected)) {
      findings.push({ location: indexPath, reason: label + ' file is missing from the index: ' + expected });
    }
  }
  return findings;
}

function checkRoleDocument(root, relativePath) {
  const content = fs.readFileSync(path.join(root, relativePath), 'utf8');
  const headings = new Set([...content.matchAll(/^## (.+?)\s*$/gm)].map(match => match[1]));
  const missing = ROLE_SECTIONS.filter(section => !headings.has(section));
  return missing.length
    ? [{ location: relativePath, reason: 'missing required role section(s): ' + missing.join(', ') }]
    : [];
}

function checkWorkflowDocument(root, relativePath) {
  const content = fs.readFileSync(path.join(root, relativePath), 'utf8');
  const headings = content.split(/\r?\n/).filter(line => /^#{1,6}\s+/.test(line));
  const findings = [];
  if (!headings.length || !headings[0].startsWith('# ')) {
    findings.push({ location: relativePath, reason: 'workflow document must begin with one level-one title' });
  }
  if (content.trim().split(/\r?\n/).slice(1).join('\n').trim().length === 0) {
    findings.push({ location: relativePath, reason: 'workflow document must contain procedure or explanatory content after its title' });
  }
  return findings;
}

function walkMarkdown(directory, relativeRoot, result = []) {
  if (!fs.existsSync(directory)) return result;
  for (const entry of fs.readdirSync(directory, { withFileTypes: true })) {
    const absolute = path.join(directory, entry.name);
    if (entry.isDirectory()) walkMarkdown(absolute, relativeRoot, result);
    else if (entry.isFile() && /\.md$/i.test(entry.name)) {
      result.push(path.relative(relativeRoot, absolute).split(path.sep).join('/'));
    }
  }
  return result.sort();
}

function validate(root) {
  const findings = [];
  const rolesDirectory = path.join(root, '.ai', 'roles');
  const workflowsDirectory = path.join(root, '.ai', 'workflows');
  const roleFiles = markdownFiles(rolesDirectory).map(name => '.ai/roles/' + name);
  const workflowFiles = markdownFiles(workflowsDirectory).map(name => '.ai/workflows/' + name);

  findings.push(...checkIndex(root, '.ai/roles/README.md', roleFiles, 'role definition'));
  findings.push(...checkIndex(root, '.ai/workflows/README.md', workflowFiles, 'workflow'));

  for (const roleFile of roleFiles) findings.push(...checkRoleDocument(root, roleFile));
  for (const workflowFile of workflowFiles) findings.push(...checkWorkflowDocument(root, workflowFile));

  const nestedRoleWorkflows = walkMarkdown(rolesDirectory, root)
    .filter(file => file.split('/').includes('workflows'));
  for (const workflowFile of nestedRoleWorkflows) {
    findings.push(...checkWorkflowDocument(root, workflowFile));
  }
  return findings;
}

function selfTest() {
  const assert = require('node:assert/strict');
  const os = require('node:os');
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'harness-role-workflows-'));
  const write = (relativePath, content) => {
    const target = path.join(root, relativePath);
    fs.mkdirSync(path.dirname(target), { recursive: true });
    fs.writeFileSync(target, content, 'utf8');
  };
  try {
    write('.ai/roles/README.md', '# Roles\n\n- [REVIEWER.md](REVIEWER.md)\n');
    write('.ai/roles/REVIEWER.md', [
      '# Reviewer',
      '## Purpose',
      '## Inputs',
      '## Required work',
      '## Output',
      '## Boundaries',
    ].join('\n'));
    write('.ai/workflows/README.md', '# Workflows\n\n- [REVIEW.md](REVIEW.md)\n');
    write('.ai/workflows/REVIEW.md', '# Review workflow\n\n## Procedure\n\n1. Review.\n');
    assert.deepEqual(validate(root), []);

    write('.ai/roles/ANALYST.md', '# Analyst\n\n## Purpose\n## Inputs\n## Required work\n## Boundaries\n');
    assert.ok(validate(root).some(item => item.reason.includes('ANALYST.md')));
    write('.ai/roles/README.md', '# Roles\n\n- [REVIEWER.md](REVIEWER.md)\n- [ANALYST.md](ANALYST.md)\n');
    assert.ok(validate(root).some(item => item.reason.includes('Output')));

    write('.ai/roles/ANALYST.md', '# Analyst\n\n## Purpose\n## Inputs\n## Required work\n## Output\n## Boundaries\n');
    write('.ai/roles/README.md', '# Roles\n\n- [REVIEWER.md](REVIEWER.md)\n- [ANALYST.md](ANALYST.md)\n- [MISSING.md](MISSING.md)\n');
    assert.ok(validate(root).some(item => item.reason.includes('broken local link')));

    write('.ai/roles/README.md', '# Roles\n\n- [REVIEWER.md](REVIEWER.md)\n- [ANALYST.md](ANALYST.md)\n');
    write('.ai/roles/ANALYST/workflows/RESEARCH.md', '# Research\n\n## Procedure\n');
    assert.deepEqual(validate(root), []);
  } finally {
    fs.rmSync(root, { recursive: true, force: true });
  }
}

function main(argv) {
  const options = { root: DEFAULT_ROOT, selfTest: false };
  for (let index = 0; index < argv.length; index += 1) {
    if (argv[index] === '--root') options.root = path.resolve(argv[++index]);
    else if (argv[index] === '--self-test') options.selfTest = true;
    else throw new Error('Unknown argument: ' + argv[index]);
  }
  if (options.selfTest) {
    selfTest();
    console.log('[role-workflow-validation] self-test passed');
    return 0;
  }
  const findings = validate(options.root);
  if (findings.length) {
    for (const finding of findings) {
      console.error('[role-workflow-validation] ' + finding.location + ': ' + finding.reason);
    }
    console.error('[role-workflow-validation] failed with ' + findings.length + ' finding(s)');
    return 1;
  }
  console.log('[role-workflow-validation] role definitions and workflow indexes passed');
  return 0;
}

if (require.main === module) {
  try { process.exitCode = main(process.argv.slice(2)); }
  catch (error) {
    console.error('[role-workflow-validation] ERROR: ' + error.message);
    process.exitCode = 2;
  }
}

module.exports = { validate, checkRoleDocument, checkWorkflowDocument, checkIndex };
