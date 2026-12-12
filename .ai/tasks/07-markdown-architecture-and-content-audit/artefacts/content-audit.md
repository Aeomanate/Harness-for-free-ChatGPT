# Markdown architecture and content audit

Scope: every maintained Markdown file in the PR #4 branch tree. The initial inventory contained 33 files; this task added its own audit artefact, bringing the current inventory to 34.

## File-by-file ownership map

| Markdown file | Expected role and canonical ownership | Audit result / disposition |
|---|---|---|
| `.ai/AGENTS.md` | Folder-specific instructions for assistant operating standards, workflows, templates and task records. | Correct scope; retains folder boundaries and single-owner requirement. |
| `.ai/README.md` | Entry point for assistant operating practices and navigation to standard/workflow/template owners. | Correct scope; clarified task records include active and archived records; links now target canonical owners. |
| `.ai/standards/content-ownership-standards.md` | Policy assigning one canonical owner to facts, decisions, evidence, progress and reusable standards/procedures. | Correct policy owner; kept separate from the step-by-step change procedure. |
| `.ai/standards/evidence-standards.md` | Evidence classes, confidence handling and research scope boundary. | Removed duplicated research steps; the file now owns evidence standards and links to the research workflow. |
| `.ai/standards/execution-standards.md` | Shell-first operations, CI resource budget and observable execution requirements. | Removed task-list capture procedure; it now lives in the task workflow. |
| `.ai/standards/README.md` | Navigation index for standard owners. | Correct index; lists every shared standard and links to each owner. |
| `.ai/standards/repository-standards.md` | Cross-task repository invariants: language, documentation quality, product maturity, reports and blocker handling. | Removed Change discipline; that seven-step sequence is procedural and now belongs to Documentation Maintenance. |
| `.ai/tasks/01-consumer-ci-lifecycle/README.md` | Original consumer-CI lifecycle task, implementation checklist and task-specific context. | Removed an unsupported domain-module packaging constraint. Ready-transfer runtime acceptance now points to Task 04 rather than maintaining a duplicate checklist. |
| `.ai/tasks/04-consumer-ci-security-and-reliability/README.md` | Consumer-CI hardening implementation and real-consumer runtime acceptance. | Canonical owner for the real-consumer run, credential/evidence isolation, revision integrity and ready-transfer repetition handoff. |
| `.ai/tasks/05-portable-pr-review-workflow/README.md` | Planned portable PR-review workflow task and its dependency order. | Explicitly gates work on PR1/PR2 merge and Task 04 acceptance; identifies the ClaudeTooling source repository and relevant source documents. |
| `.ai/tasks/06-portable-session-patch-applier-distribution/README.md` | Follow-up task for distribution of the session patch applier as a portable agent-workflow tool. | Correctly separate from PR1/PR2 implementation; starts after both merge and has acceptance criteria. |
| `.ai/tasks/07-markdown-architecture-and-content-audit/README.md` | Scope, acceptance criteria and progress for this audit. | Correct active task owner; progress is maintained here. |
| `.ai/tasks/07-markdown-architecture-and-content-audit/artefacts/content-audit.md` | Supporting evidence and file-by-file findings for Task 07. | Correct task artefact; it records the audit without becoming a second policy owner. |
| `.ai/tasks/archive/portability-and-snapshot-integrity/README.md` | Completed portability/snapshot task record and historical verification evidence. | Correct historical task record; revision-specific evidence is not presented as current status. |
| `.ai/tasks/archive/pr1-pr2-content-audit/README.md` | Completed PR1/PR2 content and automation audit record. | Correct historical task record; current follow-up acceptance remains in Task 04. |
| `.ai/tasks/archive/pr1-pr2-content-audit/artefacts/content-audit.md` | Detailed evidence table for the completed PR1/PR2 audit. | Correct supporting artefact; historical run IDs and commit IDs remain explicitly tied to the reviewed revisions. |
| `.ai/templates/RESEARCH.md` | Blank reusable research record structure. | Correct template; contains placeholders, not policy or completed findings. |
| `.ai/templates/TASK.md` | Blank reusable task record structure. | Added explicit severity and acceptance-criteria fields so new records reflect the task workflow contract. |
| `.ai/workflows/DOCUMENTATION_MAINTENANCE.md` | Procedure for content ownership changes, repetition review, link validation and documentation density. | Now owns Change discipline; no longer duplicates invariant text. |
| `.ai/workflows/README.md` | Navigation index for reusable workflows. | Correct index; summaries now reflect the owners' actual responsibilities and link to each workflow. |
| `.ai/workflows/RESEARCH.md` | Step-by-step research procedure. | Correct procedure owner; evidence classes and handling policy are delegated to evidence standards. |
| `.ai/workflows/TASKS_AND_COMMITS.md` | Task decomposition, ownership, severity, records, commit conventions and PR descriptions. | Added out-of-scope task capture here; it is a task-management procedure, not a general execution policy. |
| `.ai/workflows/WORKFLOW.md` | Session lifecycle, repository synchronization, PR review stages, work blocks, implementation and handoff. | Correct procedure owner; detailed patch-bundle contract now links to the session tool README rather than duplicating it. |
| `AGENTS.md` | Root-level repository instructions and default working boundaries. | Correct scope; concise and consistent with the session workflow. |
| `INDEX.md` | Static repository navigation map and reading order. | Correct scope; primary start-here entries are now clickable. Ownership map remains a concise responsibility summary. |
| `README.md` | Public-facing repository overview, entry point and consumer orientation. | Correct scope; navigation links now open the index and canonical guides; detailed contracts remain in component docs. |
| `tools/harness/AGENTS.md` | Tooling-folder boundaries and rules for core, utilities, adapters and session tools. | Correct scope; responsibilities match the architecture map. |
| `tools/harness/ARCHITECTURE.md` | Component boundaries, dependency direction and high-level architecture. | Trimmed detailed consumer lifecycle claims; the integration guide and workflow implementation own those details. |
| `tools/harness/adapters/standard/README.md` | Ownership and location of the Harness-owned standard adapter. | Correct scope; configuration path is linked; schema remains in the core README. |
| `tools/harness/core/README.md` | Portable core tool inventory, adapter contract, invocation and runtime dependencies. | Correct scope; tool entry points are linked; core implementation contracts remain here. |
| `tools/harness/core/WORK_CONTEXT.md` | Canonical work-context package format, ownership roots, revisions and integrity rules. | Correct format owner; integration guide now links here instead of repeating the package entry list. |
| `tools/harness/integration/README.md` | Consumer submodule setup, target overlay, reusable CI usage and work-context invocation. | Correct consumer procedure owner; repeated package-format details reduced to a link to WORK_CONTEXT. |
| `tools/harness/session/README.md` | Session patch-bundle format, runner contract, safety guarantees and regression fixture. | Canonical patch-applier contract; workflow guide now links here. Runner and fixture paths are clickable. |
| `tools/harness/utilities/README.md` | Optional maintenance-tool inventory and concise invocation/dependency notes. | Correct index; tool files and the canonical repetition workflow are linked. |

## Cross-file ownership corrections

| Concern | Canonical owner | Dependent changes |
|---|---|---|
| Change discipline sequence | `.ai/workflows/DOCUMENTATION_MAINTENANCE.md` | Removed from repository standards; refreshed standards index. |
| Out-of-scope task capture | `.ai/workflows/TASKS_AND_COMMITS.md` | Removed from execution standards; refreshed workflow index. |
| Research steps | `.ai/workflows/RESEARCH.md` | Removed duplicated procedure from evidence standards; standard now links to workflow. |
| Work-context package format | `tools/harness/core/WORK_CONTEXT.md` | Integration guide now links to the format owner. |
| Patch-bundle and runner contract | `tools/harness/session/README.md` | Session workflow now describes when/how to use the tool and links to its contract. |
| Real-consumer lifecycle acceptance | Task 04 | Task 01 now references Task 04 instead of duplicating the acceptance checklist. |

## Link and reference validation

- The canonical checker behavior is documented in the [core README](../../../../tools/harness/core/README.md); the checker skips external URLs, so external availability is validated separately.
- The repository's actual link checker ran on the installed CI snapshot at head `42aa297a730a8e89610efb0a4ec0153e63c5cf24`: 34 Markdown files, 72 local targets, 7 external URLs skipped, 0 missing targets and 0 undefined references.
- The seven external GitHub links in the changed task/audit files were checked against the public `Aeomanate/ClaudeTooling` repository tree. All five referenced source documents exist.
- The full standard adapter ran locally on the installed exact-head snapshot `42aa297a730a8e89610efb0a4ec0153e63c5cf24`: 10 checks executed, 0 skipped and 0 failed. This includes shell syntax, work-context packaging, snapshot installer, adapter runner, Markdown links, English-script policy, commit/PR checker self-tests and the full repetition inventory.
- The exact-head draft CI run #48847929679 passed workflow validation, fast repository checks, changed-file repetition review, patch-applier contract and source-snapshot upload. Hosted full checks were skipped because PR #4 remained draft; the full adapter was executed locally instead.
- The repetition profiler ran against the exact 55-file source manifest (34 Markdown files, 850 paragraphs/table cells). It found no identical file contents and no repeated sentences. Remaining phrase clusters were reviewed: the seven-step Change discipline text is intentionally preserved verbatim in the Task 07 original request and its canonical workflow; archive records retain historical evidence; task acceptance criteria and subtask checklists serve different purposes; repeated PR dependencies belong to separate task records; similar validator-root instructions apply to different tools. Active duplicate technical explanations were replaced with links to canonical owners. The profiler used the manifest's tracked path list in a local Git index to avoid counting the installer's extra manifest file.

## Task and status reconciliation

- PR #1 and PR #2 were refreshed through GitHub during this audit: both remain open, non-draft and mergeable. PR #2 is based on PR #1.
- PR #4 remained open and draft, with `mergeable=true` at head `42aa297a730a8e89610efb0a4ec0153e63c5cf24`; no merge or ready transition was performed.
- Task 04 owns the single real-consumer acceptance run. Task 01 references it. Task 05 depends on Task 04 acceptance. Task 06 depends on PR #1 and PR #2 being merged.
- The ClaudeTooling reference is identified as [Aeomanate/ClaudeTooling](https://github.com/Aeomanate/ClaudeTooling); Task 05 names the relevant source documents.
- Archived task records remain historical evidence and are not used as current status sources.

## Validation boundary

- PR #4 remains draft, so hosted full validation and PR-body enforcement are intentionally skipped. The exact-head local full adapter passed all 10 checks with 0 skipped and 0 failed.
- The exact-head link checker and full repetition inventory were run from the installed CI snapshot; the report records their outputs and the profiler's manifest-based tracked-file enumeration.


## Final standards reorganization validation

- Validated exact PR head: `41efbe8a523eb5cc07ac1d33c2681ae2402b0b46`. The exact-head CI snapshot at `3afc470b8ed4f3760ac39b023dc341c84fd6baff` was overlaid with the 12 files changed since that snapshot; each overlaid file's Git blob hash matched the GitHub tree for the final head, and the manifest was updated to the final commit/tree.
- Full standard adapter: 10 checks executed, 0 skipped, 0 failed. This includes shell syntax, work-context packaging, snapshot installation, adapter-runner contract, Markdown links, English-script policy, commit/PR checker self-tests and repetition inventory.
- Markdown link checker: 34 Markdown files, 81 local targets, 0 missing targets, 0 undefined references. Seven external targets were skipped by the checker.
- Repetition inventory: 56 filesystem files (55 source files plus the installed snapshot manifest), 34 Markdown files and 888 paragraphs/table cells. No identical file contents or repeated sentences were found. The profiler used its documented filesystem fallback because the installed source snapshot has no Git metadata.
- Remaining phrase clusters are index-local navigation summaries and verbatim preservation of the user's original change-discipline request in Task 07 and its canonical documentation workflow. No active duplicate technical explanation was found.
- External URL availability was not rechecked in this final pass; the earlier external-source check remains recorded above.
