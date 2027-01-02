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

function checkSummaryCarryForwardContract(root) {
  const relativePath = '.ai/workflows/WORKFLOW.md';
  const absolutePath = path.join(root, relativePath);
  if (!fs.existsSync(absolutePath)) return [];

  const content = fs.readFileSync(absolutePath, 'utf8');
  const findings = [];
  const headings = [...content.matchAll(/^##\s+Session[- ]summary carry-forward contract\s*$/gim)];
  if (headings.length !== 1) {
    return [{
      location: relativePath,
      reason: 'workflow must contain exactly one canonical session-summary carry-forward contract',
    }];
  }

  const gateStart = content.search(/^## Session start and continuation gate\s*$/im);
  const summaryStart = headings[0].index;
  const runnerStart = content.search(/^## Mandatory current-turn source preflight\s*$/im);
  if (gateStart < 0 || summaryStart < 0 || runnerStart < 0) {
    findings.push({ location: relativePath, reason: 'current-turn gate, summary contract and runner procedure must all be defined' });
    return findings;
  }

  const gateEndOffset = content.slice(gateStart + 1).search(/^## /m);
  const gateSection = content.slice(gateStart, gateEndOffset < 0 ? content.length : gateStart + 1 + gateEndOffset);
  if (!/every incoming user turn/i.test(gateSection) || !/before any user-facing response or repository action/i.test(gateSection)) {
    findings.push({ location: relativePath, reason: 'session gate must run before a response or action on every incoming user turn' });
  }

  const summaryEndOffset = content.slice(summaryStart + 1).search(/^## /m);
  const summarySection = content.slice(summaryStart, summaryEndOffset < 0 ? content.length : summaryStart + 1 + summaryEndOffset);
  const labels = [...summarySection.matchAll(/^>\s*\*\*MANDATORY EVERY-TURN PREFLIGHT\*\*\s*$/gim)];
  if (labels.length !== 1) {
    findings.push({ location: relativePath, reason: 'canonical summary contract must contain exactly one copyable every-turn preflight block' });
    return findings;
  }

  const blockStart = labels[0].index;
  const blockEndOffset = summarySection.slice(blockStart).search(/\n\s*\n/);
  const block = summarySection.slice(blockStart, blockEndOffset < 0 ? summarySection.length : blockStart + blockEndOffset);
  const required = [
    ['every-turn trigger and no exemptions', /every incoming user turn[\s\S]*no keyword or length exemption/i],
    ['paired consumer reading sets', /consumer work[\s\S]*both target and Harness[\s\S]*both reading sets/i],
    ['generated work-context manifest', /generated work-context[\s\S]*manifest\.json/i],
    ['nested agent and tool instructions', /nested agent\/tool instructions/i],
    ['task-required source verification', /task-required[\s\S]*documented paths/i],
    ['personal-context retrieval and reporting', /retrieve relevant personal context[\s\S]*personal-context retrieval status/i],
    ['actual source and revision reporting', /workflow step[\s\S]*repository and exact revision[\s\S]*sources actually read/i],
    ['summary and receipt navigation-only rule', /prior summaries\/receipts\/reports are navigation only/i],
    ['authorization boundaries', /status\/why do not authorize actions[\s\S]*pending explicit scope/i],
    ['fail-closed source handling', /stop dependent work[\s\S]*never claim preflight passed if required sources are incomplete/i],
  ];
  for (const [label, pattern] of required) {
    if (!pattern.test(block)) findings.push({ location: relativePath, reason: 'summary preflight block is missing ' + label });
  }
  if (!/must begin with the block below[\s\S]*before status, history, links or plans/i.test(summarySection)) {
    findings.push({ location: relativePath, reason: 'summary preflight block must be required at the top of every handoff' });
  }

  const runnerEndOffset = content.slice(runnerStart + 1).search(/^## /m);
  const runnerSection = content.slice(runnerStart, runnerEndOffset < 0 ? content.length : runnerStart + 1 + runnerEndOffset);
  if (!/every incoming user turn/i.test(runnerSection)) {
    findings.push({ location: relativePath, reason: 'preflight runner procedure must apply on every incoming user turn' });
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


const HISTORY_PATTERNS = [
  /\(NEW\)/i,
  /\(this turn\)/i,
  /\(just landed\)/i,
  /\(just added\)/i,
  /\bas of commit [a-f0-9]+\b/i,
  /\bas of Phase [A-Z]\b/i,
  /\bwas added in commit\b/i,
  /\bwas added in Phase\b/i,
  /\btightening from Phase\b/i,
  /\(landed in commit\b/i,
  /\(landed in Phase\b/i,
  /\bpreviously the rule\b/i,
  /\bpreviously this clause\b/i,
  /\bpreviously this rule\b/i,
  /\bprevious version of this rule\b/i,
  /\(Phase [ABCD]\)/i,
  /\bPhase [ABCD] (?:commit|landed|added|tightened|deprecated|finished)\b/i,
  /\brecently added\b/i,
  /\brecently landed\b/i,
  /\brecently tightened\b/i,
  /\bjust added in this\b/i,
  /\bmigrated from .* to\b/i,
];

function checkDescriptiveLinks(root, relativePath) {
  const content = fs.readFileSync(path.join(root, relativePath), 'utf8');
  const findings = [];
  const expression = /\[([^\]]+)\]\(([^)#]+\.md)(?:#[^)]*)?\)/g;
  for (const match of content.matchAll(expression)) {
    if (/^(?:https?:)?\/\//i.test(match[2])) continue;
    const label = match[1].trim().toLowerCase();
    const filename = path.basename(match[2]).toLowerCase();
    const filenameWithoutExtension = filename.replace(/\.md$/i, '');
    if (label === filename || label === filenameWithoutExtension) {
      findings.push({
        location: relativePath,
        reason: 'link label is only a filename: ' + match[1],
      });
    }
  }
  return findings;
}

function checkHistoryNarrative(root, relativePath) {
  const content = fs.readFileSync(path.join(root, relativePath), 'utf8');
  const findings = [];
  const lines = content.split(/\r?\n/);
  for (let index = 0; index < lines.length; index += 1) {
    if (lines[index].includes('<!-- VALIDATED -->')) continue;
    for (const pattern of HISTORY_PATTERNS) {
      if (pattern.test(lines[index])) {
        findings.push({
          location: relativePath + ':' + (index + 1),
          reason: 'history narration in canonical role/workflow content: ' + pattern.source,
        });
        break;
      }
    }
  }
  return findings;
}

function inlineCommandAllowed(root, command) {
  const value = command.trim().replace(/^\$\s*/, '');
  if (!value || value.startsWith('#') || value.includes('VALIDATED')) return true;
  if (/^(?:if\b|then\b|else\b|fi\b|for\b|done\b|do\b|case\b|esac\b|export\b|set\b|[A-Z_][A-Z0-9_]*=|&&|\|\|)/.test(value)) return true;
  if (/^(?:git|gh|glab|jira|curl|echo|printf)\b/.test(value)) return true;
  const script = value.match(/^(?:bash|node|python3?)\s+([^\s]+)/);
  if (script) return fs.existsSync(path.resolve(root, script[1]));
  return false;
}

function checkInlineCommands(root, relativePath) {
  const content = fs.readFileSync(path.join(root, relativePath), 'utf8');
  const findings = [];
  const lines = content.split(/\r?\n/);
  let inBash = false;
  const fence = String.fromCharCode(96).repeat(3);
  for (let index = 0; index < lines.length; index += 1) {
    const current = lines[index].trim();
    if (current.startsWith(fence + 'bash')) {
      inBash = true;
      continue;
    }
    if (current.startsWith(fence)) {
      inBash = false;
      continue;
    }
    if (!inBash) continue;
    if (!inlineCommandAllowed(root, lines[index])) {
      findings.push({
        location: relativePath + ':' + (index + 1),
        reason: 'inline shell command should use a tracked script or approved repository command',
      });
    }
  }
  return findings;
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
  findings.push(...checkSummaryCarryForwardContract(root));

  const canonicalFiles = [
    ...walkMarkdown(rolesDirectory, root),
    ...walkMarkdown(workflowsDirectory, root),
  ];
  for (const relativePath of canonicalFiles) {
    findings.push(...checkDescriptiveLinks(root, relativePath));
    findings.push(...checkHistoryNarrative(root, relativePath).map(item => ({ ...item, severity: 'warning' })));
    findings.push(...checkInlineCommands(root, relativePath).map(item => ({ ...item, severity: 'warning' })));
  }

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
    write('.ai/roles/README.md', '# Roles\n\n- [Reviewer role](REVIEWER.md)\n');
    write('.ai/roles/REVIEWER.md', [
      '# Reviewer',
      '## Purpose',
      '## Inputs',
      '## Required work',
      '## Output',
      '## Boundaries',
    ].join('\n'));
    write('.ai/workflows/README.md', '# Workflows\n\n- [Review workflow](REVIEW.md)\n');
    write('.ai/workflows/REVIEW.md', '# Review workflow\n\n## Procedure\n\n1. Review.\n');
    assert.deepEqual(validate(root), []);

    write('.ai/roles/ANALYST.md', '# Analyst\n\n## Purpose\n## Inputs\n## Required work\n## Boundaries\n');
    assert.ok(validate(root).some(item => item.reason.includes('ANALYST.md')));
    write('.ai/roles/README.md', '# Roles\n\n- [Reviewer role](REVIEWER.md)\n- [Analyst role](ANALYST.md)\n');
    assert.ok(validate(root).some(item => item.reason.includes('Output')));

    write('.ai/roles/ANALYST.md', '# Analyst\n\n## Purpose\n## Inputs\n## Required work\n## Output\n## Boundaries\n');
    write('.ai/roles/README.md', '# Roles\n\n- [Reviewer role](REVIEWER.md)\n- [Analyst role](ANALYST.md)\n- [Missing role](MISSING.md)\n');
    assert.ok(validate(root).some(item => item.reason.includes('broken local link')));

    write('.ai/roles/README.md', '# Roles\n\n- [Reviewer role](REVIEWER.md)\n- [Analyst role](ANALYST.md)\n');
    write('.ai/workflows/REVIEW.md', '# Review workflow\n\nThis was added in Phase A to explain the current compatibility requirement.\n');
    assert.ok(validate(root).some(item => item.severity === 'warning' && item.reason.includes('history narration')));
    assert.equal(validate(root).filter(item => item.severity !== 'warning').length, 0);
    write('.ai/workflows/REVIEW.md', '# Review workflow\n\nSee [README.md](README.md).\n');
    assert.ok(validate(root).some(item => item.reason.includes('link label is only a filename')));
    write('.ai/workflows/REVIEW.md', '# Review workflow\n\nSee [README](README.md).\n');
    assert.ok(validate(root).some(item => item.reason.includes('link label is only a filename')));
    write('.ai/workflows/REVIEW.md', '# Review workflow\n\n```bash\npython -m pip install package\n```\n');
    assert.ok(validate(root).some(item => item.severity === 'warning' && item.reason.includes('inline shell command')));
    assert.equal(validate(root).filter(item => item.severity !== 'warning').length, 0);

    write('.ai/standards/README.md', '# Standards\n');
    write('.ai/workflows/REVIEW.md', '# Review workflow\n\nSee [standards](../standards/README.md).\n\n```bash\nbash scripts/inspect.sh\n```\n');
    write('scripts/inspect.sh', '#!/bin/sh\n');
    write('.ai/roles/ANALYST/workflows/RESEARCH.md', '# Research\n\n## Procedure\n');
    const summaryContract = [
      '# Session workflow',
      '## Session start and continuation gate',
      'Run the full preflight before any user-facing response or repository action on every incoming user turn.',
      '## Session summary carry-forward contract',
      'Every generated summary must begin with the block below, before status, history, links or plans.',
      '> **MANDATORY EVERY-TURN PREFLIGHT**',
      '> 1. Every incoming user turn requires preflight; no keyword or length exemption.',
      '> 2. Read current Harness indexes and every indexed standard and workflow.',
      '> 3. Consumer work: read generated work-context INDEX.md/manifest.json, both target and Harness entrypoints, both reading sets, integration guide and nested agent/tool instructions.',
      '> 4. Read task-required baselines, notes and artefacts from documented paths.',
      '> 5. Read this summary as navigation and retrieve relevant personal context; report workflow step, repository and exact revision, sources actually read and personal-context retrieval status.',
      '> 6. Prior summaries/receipts/reports are navigation only. Status/why do not authorize actions; approvals apply only to the pending explicit scope (+ only confirms the immediately preceding approval).',
      '> 7. Missing sources: stop dependent work; never claim preflight passed if required sources are incomplete.',
      '## Mandatory current-turn source preflight',
      'Run the preflight runner on every incoming user turn after snapshot or package recovery.',
    ].join('\n');
    write('.ai/workflows/WORKFLOW.md', summaryContract);
    write('.ai/workflows/README.md', '# Workflows\n\n- [Review workflow](REVIEW.md)\n- [Session workflow](WORKFLOW.md)\n');
    assert.deepEqual(validate(root), []);

    write('.ai/workflows/WORKFLOW.md', summaryContract.replace(
      '## Session summary carry-forward contract',
      '## Session summary carry-forward contract\n\n## Session-summary carry-forward contract',
    ));
    assert.ok(validate(root).some(item => item.reason.includes('exactly one canonical session-summary carry-forward contract')));

    write('.ai/workflows/WORKFLOW.md', summaryContract.replace(
      'retrieve relevant personal context',
      'retrieve relevant request context',
    ).replace('personal-context retrieval status', 'retrieval status'));
    assert.ok(validate(root).some(item => item.reason.includes('personal-context retrieval and reporting')));

    write('.ai/workflows/WORKFLOW.md', summaryContract.replace(
      'Status/why do not authorize actions',
      'Status questions require preflight',
    ));
    assert.ok(validate(root).some(item => item.reason.includes('authorization boundaries')));

    write('.ai/workflows/WORKFLOW.md', summaryContract);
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
  const errors = findings.filter(finding => finding.severity !== 'warning');
  const warnings = findings.filter(finding => finding.severity === 'warning');
  for (const finding of findings) {
    const prefix = finding.severity === 'warning' ? 'WARNING' : 'ERROR';
    const output = '[' + prefix + '] [role-workflow-validation] ' + finding.location + ': ' + finding.reason;
    if (finding.severity === 'warning') console.warn(output);
    else console.error(output);
  }
  if (errors.length) {
    console.error('[role-workflow-validation] failed with ' + errors.length + ' blocking finding(s)');
    return 1;
  }
  console.log('[role-workflow-validation] role definitions and workflow indexes passed' +
    (warnings.length ? ' with ' + warnings.length + ' advisory warning(s)' : ''));
  return 0;
}

if (require.main === module) {
  try { process.exitCode = main(process.argv.slice(2)); }
  catch (error) {
    console.error('[role-workflow-validation] ERROR: ' + error.message);
    process.exitCode = 2;
  }
}

module.exports = { validate, checkRoleDocument, checkWorkflowDocument, checkSummaryCarryForwardContract, checkIndex, checkDescriptiveLinks, checkHistoryNarrative, checkInlineCommands };
