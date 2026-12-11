# Harness repository index

This index defines repository ownership and the mandatory reading order. A generated target work-context package has its own revision-specific `INDEX.md`; read that package index first because it inventories both repositories at exact revisions.

## Mandatory reading before any response or repository action

Load these files in order. Do not answer a repository-work request or begin repository work until the complete shared reading set is loaded.

1. [`README.md`](README.md) — repository overview.
2. [`AGENTS.md`](AGENTS.md) — repository instructions.
3. [`.ai/README.md`](.ai/README.md) — assistant operations and ownership map.
4. [`.ai/rules/README.md`](.ai/rules/README.md) — shared rules index.
5. [`.ai/workflows/README.md`](.ai/workflows/README.md) — workflow index.
6. **Every rule** listed in `.ai/rules/README.md`.
7. **Every workflow** listed in `.ai/workflows/README.md`.
8. The active task record and only the task artefacts needed to establish current state.

The complete rule and workflow sets are mandatory, not optional or relevance-filtered. Task-specific references and component documentation are additional reads, not substitutes.

## Canonical shared rules

| File | Owns |
|---|---|
| [`.ai/rules/EXECUTION_POLICY.md`](.ai/rules/EXECUTION_POLICY.md) | Shell-first operations, diagnostics, safe execution and CI resource budgeting |
| [`.ai/rules/REPOSITORY_INVARIANT.md`](.ai/rules/REPOSITORY_INVARIANT.md) | Language, product maturity, documentation quality, reports and blocker handling |
| [`.ai/rules/CONTENT_OWNERSHIP.md`](.ai/rules/CONTENT_OWNERSHIP.md) | Canonical content owners and policy/workflow boundaries |
| [`.ai/rules/EVIDENCE_AND_RESEARCH.md`](.ai/rules/EVIDENCE_AND_RESEARCH.md) | Evidence classes, source quality and confidence boundaries |

## Canonical workflows

| File | Owns |
|---|---|
| [`.ai/workflows/WORKFLOW.md`](.ai/workflows/WORKFLOW.md) | Session lifecycle, repository synchronization, staged PR review, execution and handoff |
| [`.ai/workflows/TASKS_AND_COMMITS.md`](.ai/workflows/TASKS_AND_COMMITS.md) | Task ownership/capture, severity, task records, commits and PR descriptions |
| [`.ai/workflows/DOCUMENTATION_MAINTENANCE.md`](.ai/workflows/DOCUMENTATION_MAINTENANCE.md) | Markdown ownership review, content maintenance, repetition and link validation |
| [`.ai/workflows/RESEARCH.md`](.ai/workflows/RESEARCH.md) | Source inspection, evidence capture and decision support |

## Component ownership

| Path | Ownership | Load when |
|---|---|---|
| `.ai/templates/` | Reusable task/research templates | Creating those records |
| `.ai/tasks/` | Active and archived work records | Selecting, continuing or closing a task |
| `tools/harness/core/` | Portable shell tools | Running snapshots, checks, adapters or packaging |
| `tools/harness/utilities/` | Optional maintenance tools | Task requires the named validation |
| [`tools/harness/adapters/standard/`](tools/harness/adapters/standard/README.md) | Standard adapter configuration and ownership | Changing or validating Harness CI |
| `tools/harness/integration/` | Submodule contract, target overlay example, package builder and CI example | Adding/updating Harness in a target repository |
| [`tools/harness/session/`](tools/harness/session/README.md) | Session patch tool documentation and ownership | Using or changing the session patch tool |
| `.github/` | CI implementation for this Harness repository and reusable consumer CI | Changing or debugging CI |

## Consumer work-context package

A generated ZIP has two ownership roots: `target/` and `harness/`. Its generated `INDEX.md` and `manifest.json` are mandatory first reads; they are revision-specific and take precedence over this static index for that package.
