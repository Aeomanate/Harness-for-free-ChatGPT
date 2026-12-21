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
- [ ] Validate task links and repository checks | Re-run exact-head validation after the corrected migration.
- [ ] Review final migration | Confirm ordering, absent task-number fields and clean archive.

## Review evidence

- The first-pass review of repeated-phrase clusters is recorded in [repetition-review.md](artefacts/repetition-review.md).

## Pull-request allocation

- Dedicated Harness PR targeting `dev`; independent of the open consumer and Harness implementation PRs.

## Handoff

- The migration is placed at `P4-0`, after all higher-priority groups.
- The earlier fast CI run [50781246581](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50781246581) validated the previous, incorrect task-number model on head `20c68bb61753da2fa39979f24fb106be7edf8b2a`.
- The subsequent head `6618004d800f6efdfb2e51f56f09140ace971a6d` had its CI job skipped; neither result validates this corrected model.
- Exact-head fast CI, snapshot upload, link validation and final review remain pending.
- No existing PR branch, readiness state or merge order is changed by this task.
