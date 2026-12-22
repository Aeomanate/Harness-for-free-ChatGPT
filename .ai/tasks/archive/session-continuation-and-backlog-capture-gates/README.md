# Session continuation and backlog capture gates

## Original request

The user requires the complete Harness rules and workflows to be reread at the start of every session and whenever work continues after a session interruption or context-summary handoff. A prior-session summary must not replace the repository's mandatory reading set. Backlog-only requests must be recorded as task folders in the owning repository's canonical task list, not turned into standalone pull requests.

## Severity

Substantial

## Context and constraints

- The root Harness INDEX.md owns the mandatory reading order.
- Every file listed by the Harness standards and workflow indexes is mandatory before responding or taking repository action.
- Consumer repositories add their own mandatory reading set; the Harness integration guide defines how the two sets compose.
- Session summaries are navigation aids only. They may omit constraints and never establish current repository state or waive mandatory reads.
- Task capture follows [WORKFLOW.md task-management section](../../../workflows/TASKS_AND_COMMITS.md) and the consumer repository's task template and numbering.
- A backlog record is not implementation. Do not create a standalone PR solely to add or update a task record.
- Keep task records in the owning repository. Do not copy consumer task records into the Harness repository or vice versa.

## Acceptance criteria

- Every fresh session and every continuation after context compaction, summary handoff or interruption explicitly reloads the complete mandatory Harness reading set before any response or repository action.
- In a consumer repository, the target INDEX.md, complete Harness mandatory set, integration guide, target standards/workflows and active task are reread in the target's prescribed order.
- Previous summaries may identify likely files or tasks but cannot replace source reads or current-state verification.
- Out-of-scope work is checked against active and archived task owners before a new task is created.
- Backlog-only work updates the best existing task or creates the normal task folder in the owning repository's task list.
- A task-record-only change is never split into a standalone pull request. It stays with the current working branch/owning change, without creating a PR solely for backlog capture.
- Actual implementation remains separately scoped and receives a focused PR when it is taken up.
- Validation and handoff report the exact files reread, task owner, branch/head and any remaining unmerged backlog record.

## Subtasks

- [x] Enforce continuation reading | Require full mandatory reread after every interruption or summary handoff.
- [x] Clarify backlog capture | Prohibit standalone PRs for task-record-only changes.
- [x] Validate target composition | Ensure consumer and Harness reading sets are both reloaded.
- [x] Check session handoff | Verify summaries cannot replace repository rules or state.

- [x] Normalize task records | Archive completed records and assign unique active prefixes.

## Pull-request allocation

- PR #14 introduced the continuation gate and backlog-capture policy; PR #15 carries those changes into the consolidated workflow PR.
- PR #49 completes task-record normalization and the explicit backlog-only no-PR rule.
