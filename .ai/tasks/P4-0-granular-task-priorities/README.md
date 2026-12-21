# Granular task priorities and folder migration

## Original request

“More granular priorities. Like, `P<0-4>-<N>-<task-name>/`. Manually redefine priorities, and make this the latest task so it does not interfere with merges already in progress.”

## Severity

Substantial

## Priority

P4 — repository housekeeping; schedule after higher-priority implementation and integration work.

## Context and constraints

- Canonical folder naming, priority semantics and ordering are owned by [TASKS_AND_COMMITS.md](../../workflows/TASKS_AND_COMMITS.md#task-records).
- `N` is a subpriority within its selected `P`, not a task number or stable identifier. It may repeat under another priority and may be reassigned when a task moves or its order changes.
- Active priorities are assigned manually: P0 — consumer CI security and reliability; P1 — portable PR review workflow, then portable session patch-applier distribution; P2 — Harness CI restoration, then session continuation and backlog capture; P3 — unused; P4 — this migration.
- The migration remains the latest active task by placing it in the lowest-priority group, P4. It does not change existing PR branches, readiness states or merge order.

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
- [x] Update canonical task and commit rules | Define priority-local ordering, reprioritization and archival.
- [x] Validate task links and repository checks | Exact-head fast CI passed; Markdown links report 0 missing and 0 undefined targets.
- [x] Review final migration | Confirm priority-local ordering, absent task-number fields and clean archive.
- [ ] User review and merge | Keep the PR draft until the user explicitly authorizes readiness and merge.

## Review evidence

- The first-pass review of repeated-phrase clusters is recorded in [repetition-review.md](artefacts/repetition-review.md).

## Pull-request allocation

- Dedicated Harness PR targeting `dev`; independent of the open consumer and Harness implementation PRs.

## Handoff

- The migration is placed at `P4-0`, after all higher-priority groups.
- Exact-head fast CI run [#50783236684](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50783236684) passed commit-message and PR-body gates, workflow validation, all 12 fast checks, repetition review, patch-applier contract and snapshot upload.
- Snapshot manifest matches commit `61433863075d5a156c953a71cbdf5969686f118d`.
- Independent Markdown link validation scanned 52 files and 97 local targets: 0 missing and 0 undefined references. The obsolete path/task-number scan is clean.
- Full validation remains skipped because the PR is draft; user review and authorization are still required.
- No existing PR branch, readiness state or merge order is changed by this task.
