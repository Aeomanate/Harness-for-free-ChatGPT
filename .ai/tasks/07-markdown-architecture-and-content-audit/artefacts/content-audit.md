# Markdown architecture and content audit

Scope: every maintained Markdown file in the PR #4 branch tree. The initial inventory contained 33 files; this task added its own audit artefact, bringing the current inventory to 34.

## File-by-file ownership map

| Markdown file | Expected role and canonical ownership | Audit result / disposition |
|---|---|---|
| `.ai/AGENTS.md` | Folder-specific instructions for assistant operating rules, workflows, templates and task records. | Correct scope; retains folder boundaries and single-owner requirement. |
| `.ai/README.md` | Entry point for assistant operating practices and navigation to rule/workflow/template owners. | Correct scope; clarified task records include active and archived records; links now target canonical owners. |
| `.ai/rules/CONTENT_OWNERSHIP.md` | Policy assigning one canonical owner to facts, decisions, evidence, progress and reusable rules/procedures. | Correct policy owner; kept separate from the step-by-step change procedure. |
| `.ai/rules/EVIDENCE_AND_RESEARCH.md` | Evidence classes, confidence handling and research scope boundary. | Removed duplicated research steps; the file now owns evidence policy and links to the research workflow. |
| `.ai/rules/EXECUTION_POLICY.md` | Shell-first operations, CI resource budget and observable execution requirements. | Removed task-list capture procedure; it now lives in the task workflow. |
| `.ai/rules/README.md` | Navigation index for rule owners. | Correct index; updated invariant description and linked each rule file. |
| `.ai/rules/REPOSITORY_INVARIANT.md` | Cross-task repository invariants: language, documentation quality, product maturity, reports and blocker handling. | Removed Change discipline; that seven-step sequence is procedural and now belongs to Documentation Maintenance. |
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
| `.ai/workflows/RESEARCH.md` | Step-by-step research procedure. | Correct procedure owner; evidence classes and handling policy are delegated to EVIDENCE_AND_RESEARCH. |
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
| Change discipline sequence | `.ai/workflows/DOCUMENTATION_MAINTENANCE.md` | Removed from REPOSITORY_INVARIANT; refreshed rules index. |
| Out-of-scope task capture | `.ai/workflows/TASKS_AND_COMMITS.md` | Removed from EXECUTION_POLICY; refreshed workflow index. |
| Research steps | `.ai/workflows/RESEARCH.md` | Removed duplicated procedure from EVIDENCE_AND_RESEARCH; rule now links to workflow. |
| Work-context package format | `tools/harness/core/WORK_CONTEXT.md` | Integration guide now links to the format owner. |
| Patch-bundle and runner contract | `tools/harness/session/README.md` | Session workflow now describes when/how to use the tool and links to its contract. |
| Real-consumer lifecycle acceptance | Task 04 | Task 01 now references Task 04 instead of duplicating the acceptance checklist. |

## Link and reference validation

- The link checker source confirms it checks local inline/reference links, images, file targets, heading fragments and explicit HTML IDs/names. It skips external URLs; it does not verify remote URL availability.
- A connector-based path/fragment pass across the 34-file inventory at head `0b67245013c6f56eb3bde830f6849b09d4074edf` found 56 local targets, 2 heading fragments and 0 missing targets/fragments. The only later link changes were external ClaudeTooling references; the changed Task 05/Task 07 files were rechecked at head `5fce3bd8460a8e81fb662fd03f29e60cc6c37424` with no broken local targets.
- Seven external GitHub links in the changed task/audit files were checked against the public `Aeomanate/ClaudeTooling` repository tree. All five referenced source documents exist; the repository's local-link checker itself skips external URLs.
- The link checker's full repository scan is in the standard adapter's full group. The draft fast group runs its self-test, not the full repository scan.
- The latest PR #2 run did not contain a source snapshot artifact, so the repository's own full link-check command has not run against this exact head. Post-edit full validation remains pending.
- Repetition-profiler CI configuration was inspected: changed-file repetition runs on PR commits; full repository repetition inventory belongs to full validation. The existing documentation workflow remains the CLI procedure owner.

## Task and status reconciliation

- PR #1 and PR #2 were refreshed through GitHub during this audit: both remain open, non-draft and mergeable. PR #2 is based on PR #1.
- PR #4 remains open and draft, with `mergeable=true` at head `5fce3bd8460a8e81fb662fd03f29e60cc6c37424`; no merge or ready transition was performed.
- Task 04 owns the single real-consumer acceptance run. Task 01 references it. Task 05 depends on Task 04 acceptance. Task 06 depends on PR #1 and PR #2 being merged.
- The ClaudeTooling reference is identified as [Aeomanate/ClaudeTooling](https://github.com/Aeomanate/ClaudeTooling); Task 05 names the relevant source documents.
- Archived task records remain historical evidence and are not used as current status sources.

## Remaining validation

- Run the draft fast CI after the final documentation edits and inspect the exact-head report.
- Run the full Markdown link scan and full repetition inventory against the exact current tree when the repository's full validation path is available. Do not mark either as passed based only on the checker self-test or a prior commit's run.
- Recheck PR #4 mergeability and the final changed-file list after the last documentation commit.
