# Markdown architecture and content audit

Scope: 33 maintained Markdown files in the PR #4 branch tree at the start of Task 07. This is a live audit record; historical task artefacts are evaluated as historical evidence, not current status sources.

## Ownership and placement findings

| File or group | Intended owner / role | Finding | Disposition |
|---|---|---|---|
| `.ai/rules/REPOSITORY_INVARIANT.md` | Cross-task invariants | The seven-step Change discipline sequence is a procedure, not an invariant. | Moved the sequence to `.ai/workflows/DOCUMENTATION_MAINTENANCE.md`; retained genuine documentation-quality invariants. |
| `.ai/workflows/DOCUMENTATION_MAINTENANCE.md` | Documentation maintenance procedure | Correct owner for owner-first edits, dependent updates, deduplication and validation sequence. | Now owns Change discipline; workflow index already links to this file. |
| `.ai/rules/README.md` | Rule navigation | Previously described Change discipline as part of REPOSITORY_INVARIANT. | Updated after owner move. |
| `.ai/rules/CONTENT_OWNERSHIP.md` | Canonical information ownership | Owns the general rule that each durable fact/decision has one owner and dependents link rather than paraphrase. | Keep distinct from the maintenance sequence. |
| `.ai/workflows/WORKFLOW.md` | Session lifecycle and PR review | Contains both session-level procedures and the detailed patch-bundle contract also documented in the session tool README. | Potential over-duplication; compare exact operational detail before deciding what should remain here. |
| `.ai/workflows/TASKS_AND_COMMITS.md` | Task decomposition, task records, commit and PR description procedures | Correct owner for task structure and task/commit/PR allocation. | Retain; check active task records for duplicated acceptance items and stale status. |
| `.ai/workflows/RESEARCH.md` | Research procedure | Correctly delegates evidence classes and source-confidence policy to EVIDENCE_AND_RESEARCH. | Retain. |
| `.ai/templates/TASK.md`, `.ai/templates/RESEARCH.md` | Blank reusable record structures | Correctly contain placeholders and direct storage location; not policy owners. | Retain. |
| `.ai/tasks/01-* ` and `.ai/tasks/04-* ` | Separate task records | Both track consumer lifecycle runtime acceptance; Task 01's ready-transfer repetition audit overlaps Task 04's non-draft consumer lifecycle acceptance. | Resolve ownership and replace duplicate tracking with a link, preserving distinct test dimensions. |
| `.ai/tasks/05-* ` | Follow-up PR review workflow task | Execution order says after PR fixes but does not explicitly name Task 04 acceptance as its gate. A reference to a ClaudeTooling repository lacks a URL/identifier. | Clarify dependency; preserve reference as unresolved rather than inventing its identity. |
| `.ai/tasks/06-* ` | Portable session patch-applier distribution task | Correctly records distribution as a follow-on after PR #1/#2, not as an implementation in those PRs. | Retain. |
| `.ai/tasks/07-* ` | Current audit progress | Correct owner for this task's scope, progress and findings. | Keep this report as supporting audit evidence. |
| `.ai/tasks/archive/* ` | Historical completed-task evidence | Contains old revisions and CI results, not current status. | Preserve historical evidence; do not rewrite it as if it were current. |
| `README.md`, `INDEX.md` | Public overview vs repository navigation | Distinct roles; both summarize session tooling at different levels. | Retain, but check detailed facts against the session README owner. |
| `.ai/README.md`, `.ai/rules/README.md`, `.ai/workflows/README.md` | Navigation indexes | Distinct directory-level navigation. | Retain; update only when owners move. |
| `tools/harness/ARCHITECTURE.md` | Component boundaries and dependency direction | Includes detailed consumer-CI behavior also described in integration docs and workflow YAML. | Potential excessive implementation detail; audit exact overlap before trimming. |
| `tools/harness/core/README.md` | Core tool contract and invocation | Correctly owns portable-core command requirements and adapter contract. | Retain; review overlap with integration guide and architecture map. |
| `tools/harness/core/WORK_CONTEXT.md` | Work-context package format | Correct canonical owner for package entries and revision semantics. | Integration guide currently repeats the four-entry format; replace duplicate detail with a link if no consumer-specific distinction is needed. |
| `tools/harness/integration/README.md` | Consumer setup and integration procedure | Correct owner for submodule, overlay and reusable-CI setup; repeats work-context package format details. | Reduce repeated package-format explanation and link to WORK_CONTEXT. |
| `tools/harness/session/README.md` | Session patch-delivery tool contract | Canonical owner for bundle format, runner contract and regression fixture. | Compare and remove repeated contract details from session workflow while retaining agent/session procedure. |
| `tools/harness/utilities/README.md` | Optional utility inventory | Correctly lists utility purpose and delegates detailed repetition procedure to documentation workflow. | Retain. |
| `tools/harness/adapters/standard/README.md` | Standard adapter location and ownership | Correctly short; detailed schema belongs to core README. | Retain. |
| `tools/harness/AGENTS.md`, `.ai/AGENTS.md`, root `AGENTS.md` | Folder-specific operating boundaries | Responsibilities are separated by repository root, assistant operations and tooling. | Retain; verify instructions do not conflict. |

## Validation and unresolved checks

- Inventory source: recursive Git tree at the exact PR #4 branch commit before the audit edits; 33 Markdown files.
- PR state source: GitHub PR metadata refreshed during this audit. PR #1 and #2 are open, non-draft and mergeable; PR #4 is open and draft.
- No exact-head source snapshot artifact was present in the latest PR #2 CI run. The Markdown link checker and full repetition profiler have not yet been run against the post-edit tree.
- The task named a ClaudeTooling reference repository but the task record contains no URL or stable repository identifier. Resolve from original request/context before implementation of Task 05; do not guess.
