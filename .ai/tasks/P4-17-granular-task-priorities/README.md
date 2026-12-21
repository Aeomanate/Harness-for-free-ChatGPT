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

- `P0` is highest priority; `P4` is lowest. Intermediate levels remain available.
- `N` is a globally unique, monotonically allocated task number across active and archived tasks. It remains stable when priority changes and is retained in archived README files.
- Priority is separate from task severity, which describes the kind of change.
- Existing active work keeps its original task number.
- The two pre-existing archive records had no recorded task number; assign 02 to portable consumer paths/snapshot integrity and 03 to the PR #1–#2 content audit during this migration. These are migration assignments, not recovered historical IDs.
- The historical task folders contained two distinct tasks numbered `11`. Preserve `11` for session continuation and assign `16` to the archived consumer branch-protection task to resolve the collision.
- This migration itself uses `N=17`, the latest allocated number, so it is not inserted ahead of existing implementation work.
- Completed work moves to the archive without a priority prefix; no compatibility aliases or duplicate task records.

## Acceptance criteria

- Active task folders use `P<0-4>-<N>-<task-name>`.
- Priority order is deterministic: `P0` through `P4`, then ascending task number.
- Task numbers are unique, monotonic and stable across priority changes and archival.
- Every task README records its task number; every active task also records its priority rationale.
- Completed and superseded tasks are archived under their unprefixed task names.
- All maintained Markdown links resolve after the migration.
- The task and commit rules define allocation, reprioritization, ordering and archival.

## Subtasks

- [x] Define priority scale and identity numbering | Separate priority from stable task identity and severity.
- [x] Classify active tasks and archive completed tasks | Assign explicit priority and preserve completed history.
- [x] Migrate task paths and internal links | Keep folder moves and dependent references atomic.
- [x] Update canonical task and commit rules | Define creation, reprioritization, ordering and archival.
- [ ] Validate task links and repository checks | Run final link, workflow, fast CI and repetition checks.

## Pull-request allocation

- Dedicated Harness PR targeting `dev`; independent of the open consumer and Harness implementation PRs.

## Handoff

- The migration is intentionally the latest task (`N=17`) and is assigned `P4`.
- No existing PR branch, readiness state or merge order is changed by this task.