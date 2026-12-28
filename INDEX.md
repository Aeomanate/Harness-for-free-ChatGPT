# Harness repository index

This index defines repository ownership and the mandatory reading order. A generated target work-context package has its own revision-specific `INDEX.md`; read that package index first because it inventories both repositories at exact revisions.

## Mandatory reading before any response or repository action

Load these files in order. Do not answer or take repository action until the complete shared reading set is loaded.

1. [`README.md`](README.md) — repository overview.
2. [`AGENTS.md`](AGENTS.md) — repository instructions.
3. [`.ai/README.md`](.ai/README.md) — assistant operations and ownership map.
4. [`.ai/standards/README.md`](.ai/standards/README.md) — shared standards index.
5. [`.ai/workflows/README.md`](.ai/workflows/README.md) — workflow index.
6. **Every standard** listed in `.ai/standards/README.md`.
7. **Every workflow** listed in `.ai/workflows/README.md`.
8. The active task record and only the task artefacts needed to establish current state.

Before planned implementation, capture the user's request in its owning task record, define dependencies, acceptance criteria and the complete subtask plan, and commit that record first. If an omission is discovered after work has begun, repair it in a new append-only task commit or exact-SHA mapping; do not rewrite existing commits or stop safe progress. Follow `.ai/workflows/TASKS_AND_COMMITS.md` for the exact repair path.

The complete standards and workflow sets are mandatory, not optional or relevance-filtered. Task-specific references and component documentation are additional reads, not substitutes.

## Canonical shared standards

| File | Owns |
|---|---|
| [`.ai/standards/repository-standards.md`](.ai/standards/repository-standards.md) | Language, product maturity, documentation quality, reports and blocker handling |
| [`.ai/standards/communication-standards.md`](.ai/standards/communication-standards.md) | Assistant responses and authored content: clarity, structure, audience fit and factual discipline |
| [`.ai/standards/execution-standards.md`](.ai/standards/execution-standards.md) | Shell-first operations, diagnostics, safe execution and CI resource budgeting |
| [`.ai/standards/content-ownership-standards.md`](.ai/standards/content-ownership-standards.md) | Canonical content owners and standards/workflow boundaries |
| [`.ai/standards/evidence-standards.md`](.ai/standards/evidence-standards.md) | Evidence classes, source quality and confidence boundaries |

## Canonical workflows

| File | Owns |
|---|---|
| [`.ai/workflows/WORKFLOW.md`](.ai/workflows/WORKFLOW.md) | Session lifecycle, repository synchronization, execution and handoff |
| [`.ai/workflows/PR_REVIEW.md`](.ai/workflows/PR_REVIEW.md) | Portable staged PR review procedure, evidence and finding disposition |
| [`.ai/workflows/TASKS_AND_COMMITS.md`](.ai/workflows/TASKS_AND_COMMITS.md) | Task ownership/capture, severity, task records, commits and PR descriptions |
| [`.ai/workflows/DOCUMENTATION_MAINTENANCE.md`](.ai/workflows/DOCUMENTATION_MAINTENANCE.md) | Markdown ownership review, content maintenance, repetition and link validation |
| [`.ai/workflows/RESEARCH.md`](.ai/workflows/RESEARCH.md) | Source inspection, evidence capture and decision support |

## Component ownership

| Path | Ownership | Load when |
|---|---|---|
| `.ai/roles/` | Independently loadable agent-role definitions | A task assigns a specialist role |
| `.ai/templates/` | Reusable task/research templates | Creating those records |
| `.ai/tasks/` | Active and archived work records | Selecting, continuing or closing a task |
| `tools/harness/core/` | Portable shell tools | Running snapshots, checks, adapters or packaging |
| `tools/harness/utilities/` | Optional maintenance tools | Task requires the named validation |
| [`tools/harness/adapters/standard/`](tools/harness/adapters/standard/README.md) | Standard adapter configuration and ownership | Changing or validating Harness CI |
| `tools/harness/integration/` | Canonical consumer setup, AI-instruction ownership/authority, CI caller/overlay and work-context procedure | Every consumer work-context package; adding/updating Harness in a target repository |
| [`tools/harness/session/`](tools/harness/session/README.md) | Session patch tool documentation and ownership | Using or changing the session patch tool |
| `.github/` | CI implementation for this Harness repository and reusable consumer CI | Changing or debugging CI |

## Consumer work-context package

A generated ZIP has two ownership roots: `target/` and `harness/`. Its generated `INDEX.md` and `manifest.json` are mandatory first reads; they are revision-specific and take precedence over this static index for that package. For consumer work, the generated index pairs the target and Harness root instruction entrypoints before either repository's task-specific work begins, then requires both complete mandatory reading sets.
