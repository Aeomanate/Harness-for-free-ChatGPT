# Granular task priorities and folder migration

## Original request

“More granular priorities. Like, `P<0-4>-<N>-<task-name>/`. Manually redefine priorities, and make this the latest task so it does not interfere with merges already in progress.”

## Severity

Substantial

## Priority

P4 — repository housekeeping; schedule after higher-priority implementation and integration work.

## Context and constraints

- Canonical folder naming, priority semantics and ordering are owned by [TASKS_AND_COMMITS.md](../../../workflows/TASKS_AND_COMMITS.md#task-records).
- `N` is a subpriority within its selected `P`, not a task number or stable identifier. It may repeat under another priority and may be reassigned when a task moves or its order changes.
- Active priorities are assigned manually: P0 — consumer CI security and reliability; P1 — portable session patch-applier distribution; P2 — Harness CI restoration; session continuation and backlog capture are completed by PR #49 and excluded from active priorities; P3 — unused; P4 — this migration.
- This migration is `P4-0` and remains intentionally the final PR in the current merge sequence. The next P4 task is `P4-1` — [Task-based pull-request naming and priority labels](../../P4-1-task-based-pr-naming/README.md); it must be implemented separately after this priority migration. It does not alter the other PR branches or their readiness states.

## Acceptance criteria

- Active folders use `P<0-4>-N-<task-name>/`.
- `P0` through `P4` define general priority; numeric `N` defines order only within the selected priority.
- `N` is distinct among active tasks sharing one priority, may repeat across priorities, and is not used as a task identifier.
- Priority changes update the folder name, local subpriority and affected links together.
- Task READMEs contain no task-number field; completed tasks are archived under unprefixed task names.
- All maintained Markdown links resolve after migration.
- The canonical policy and task template describe the same model.

## Subtasks

- [x] Define priority tiers and sub-order | Make N a priority-local ordering value, not task identity.
- [x] Classify active tasks and archives | Assign priorities manually and preserve task names and history.
- [x] Migrate paths and links | Keep folder moves and dependent references consistent.
- [x] Refresh audit path inventory | Update embedded path references after task renames and archive moves.
- [x] Update canonical task and commit rules | Define priority-local ordering, reprioritization and archival.
- [x] Preserve backlog-only task policy | Keep PR49's no-standalone-PR rule with priority ordering.
- [x] Validate task links and repository checks | Exact-head fast CI passed; Markdown links report 0 missing and 0 undefined targets.
- [x] Review final migration | Confirm priority-local ordering, absent task-number fields and clean archive.
- [x] Avoid duplicate continuation task | Exclude the completed record archived by PR #49 from active priorities.
- [x] Verify PR49 archive after merge | Confirm the completed continuation/backlog record remains archived with no active duplicate.
- [x] Verify PR45 patch-applier merge | Confirm the final runner and P1 task record land before this migration, then rerun final checks.
- [x] Fix duplicated archived title | Keep the archived task heading concise and unique.
- [x] Prepare PR for review | Complete final review, validation and the authorized ready transition.
- [x] Record PR naming and priority-label follow-up | Capture task-based `[N] <task>` titles, priority labels and conditional consumer guidance as P4-1, not as part of this migration.
- [x] Align task item with commit mapping | Keep the exact backlog item label available for commit-range validation.
- [x] Reconcile P0 task after PR51 | After PR #51 merges, fold its current Task 04 evidence into P0-0 and remove the duplicate legacy task path before final migration validation.
- [x] User review and merge | Await the user's review and explicit merge decision.

## Review evidence

- The first-pass review of repeated-phrase clusters is recorded in [repetition-review.md](artefacts/repetition-review.md).

## Pull-request allocation

- [PR #52](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/52) — merged into `dev`.

## Handoff

- The migration is placed at `P4-0`, after all higher-priority groups.
- Pre-conflict exact-head push CI [run 50822358534](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50822358534) passed before the current-dev merge.
- Final exact-head push CI [run 51124149801](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51124149801) on head `f07ca6a31209728e361493628baf021a289844e7` passed commit/body gates, workflow validation, all 12 fast checks, full repository checks, repetition review, patch-applier contract, exact-head snapshot and full-validation enforcement.
- Independent Markdown link validation scanned 51 Markdown files and 95 local targets: 0 missing and 0 undefined references. Obsolete task-path, duplicate priority-index and legacy task-number scans are clean.
- PR #52 merged into `dev`; user review and merge are complete.
- The migration is intentionally last in the merge sequence to avoid task-path conflicts with other open PRs; it does not alter their branches or readiness states.


## Historical PR handoff at review time

- GitHub merge conflict is resolved against current `dev`; the branch preserves the clean P4-0 implementation history and incorporates the latest P0/P1/P2 task state.
- The PR description follows the current checker contract: exactly three top-level sections. Problem and Impact stay as `###` subsections under Original task until PR #53 updates the canonical checker and reaches `dev`.
- The P4-1 follow-up uses `P<0-4> - <task name> [- #N - <subtask name>]`; `#N` identifies a subtask, not a GitHub PR number. Priority labels are not used.
