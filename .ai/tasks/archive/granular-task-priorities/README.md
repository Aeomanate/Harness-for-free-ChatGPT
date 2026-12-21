# Granular task priorities and folder migration

## Original request

“More granular priorities. Like, `P<0-4>-<N>-<task-name>/`. Manually redefine priorities, and make this the latest task so it does not interfere with merges already in progress.”

## Task number

17

## Severity

Substantial

## Priority

P4 — repository housekeeping; keep it behind active implementation and integration work.

## Context and constraints

- Canonical folder naming, priority semantics, task-number allocation and archival are owned by [TASKS_AND_COMMITS.md](../../../workflows/TASKS_AND_COMMITS.md#task-records).
- Existing active work keeps its assigned task number; the migration only reconciles legacy records without IDs and a historical duplicate.
- The two pre-existing archive records had no recorded task number; assign 02 to portable consumer paths/snapshot integrity and 03 to the PR #1–#2 content audit during this migration. These are migration assignments, not recovered historical IDs.
- The historical task folders contained two distinct tasks numbered `11`. Preserve `11` for session continuation and assign `16` to the archived consumer branch-protection task to resolve the collision.
- This migration itself uses `N=17`, the latest allocated number, so it is not inserted ahead of existing implementation work.

## Acceptance criteria

- Active task folders use `P<0-4>-<N>-<task-name>`.
- Priority order is deterministic: `P0` through `P4`, then ascending task number.
- Task numbers are unique, monotonic and stable across priority changes and archival.
- Every task README records its task number; every active task also records its priority rationale.
- Completed and superseded tasks are archived under their unprefixed task names.
- All maintained Markdown links resolve after the migration.
- The canonical policy file specifies allocation, reprioritization, ordering and archival.

## Subtasks

- [x] Define priority scale and identity numbering | Separate priority from stable task identity and severity.
- [x] Classify active tasks and archive completed tasks | Assign explicit priority and preserve completed history.
- [x] Migrate task paths and internal links | Keep folder moves and dependent references atomic.
- [x] Update canonical task and commit rules | Define creation, reprioritization, ordering and archival.
- [x] Validate task links and repository checks | Run final link, workflow, fast CI and repetition checks.

## Review evidence

- The first-pass review of the top repeated-phrase clusters is recorded in [repetition-review.md](artefacts/repetition-review.md).

## Pull-request allocation

- Dedicated Harness PR targeting `dev`; independent of the open consumer and Harness implementation PRs.

## Handoff

- The migration is intentionally the latest task (`N=17`) and is assigned `P4`.
- Fast CI run [50781246581](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50781246581) passed all 12 fast checks, workflow validation, commit/PR-body gates, patch-applier contract and snapshot upload. The subsequent archive-only commit passed the same fast gates; full validation remained skipped under draft policy.
- The final repetition report found no repeated clusters in the last policy-only change. The first migration report's top clusters were reviewed; historical run and review evidence was preserved, and actionable policy duplication was removed.
- First-pass review found and fixed missing task numbers in legacy archives and one archived record; final re-review found no remaining actionable issues.
- The commit-message preflight was missed before the first two assistant-authored commits; hosted checks accepted both. Subsequent commits received local preflight.
- No existing PR branch, readiness state or merge order is changed by this task.