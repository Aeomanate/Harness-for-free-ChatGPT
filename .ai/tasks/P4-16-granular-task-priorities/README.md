# Granular task priorities and folder migration

## Original request

“More granular priorities. Like, `P<0-4>-<N>-<task-name>/`. Manually redefine priorities, and make this the latest task so it does not interfere with merges already in progress.”

## Severity

Substantial

## Priority

P4 — this is repository housekeeping and should remain behind active implementation and integration work.

## Context and constraints

- `P0` is highest priority; `P4` is lowest. Intermediate levels remain available.
- `N` is a globally unique, monotonically allocated task number. It does not encode priority and never changes when a task is reprioritized.
- Priority is separate from task severity, which continues to describe the kind of change.
- Existing active work keeps its original task number. Completed work moves to the archive without a priority prefix.
- The new migration task uses `N=16`, the latest allocated task number, to avoid inserting it ahead of existing work.
- Task folders and links must migrate atomically; no compatibility aliases or duplicate task records.

## Acceptance criteria

- Active task folders use `P<0-4>-<N>-<task-name>`.
- Priority order is deterministic: `P0` through `P4`, then ascending task number.
- Task numbers are unique, monotonic and stable across priority changes.
- Every active task has an explicit priority rationale in its README.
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

- The migration is intentionally the latest task (`N=16`) and is assigned `P4`.
- No existing PR branch, readiness state or merge order is changed by this task.