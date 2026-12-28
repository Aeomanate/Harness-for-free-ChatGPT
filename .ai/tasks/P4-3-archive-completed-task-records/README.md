# Archive completed task records

## Original request

"Continue"

## Follow-up context

The current backlog review found two task records whose implementation PRs are already merged while their records still show pending review/merge:

- P2-1 — Merge redundant branches through disposable cleanup PRs; implementation PR #111 merged into `dev`.
- P4-0 — Granular task priorities and folder migration; implementation PR #52 merged into `dev`.

Reconcile their final state, preserve their supporting artefacts and move both records to the canonical archive.

## Severity

Fixes

## Priority

P4 — housekeeping that corrects completed task state and keeps the active backlog accurate.

## Scope and constraints

- Preserve each original task title, request, checklist labels, decisions and supporting artefacts.
- Use the merged PR records as evidence for completion; preserve the existing user-controlled merge history.
- Keep archival paths unprefixed under `.ai/tasks/archive/<task-name>/`.
- Update any affected maintained links in the same change.
- Keep validation run details in workflow/PR evidence; task records retain durable PR links and task state.
- Keep this PR limited to the two verified completed records and their archival.

## Acceptance criteria

- P2-1 records PR #111 as merged and all its subtasks as complete.
- P4-0 records PR #52 as merged and all its subtasks as complete.
- Both task folders are archived without priority/subpriority prefixes.
- All supporting artefacts are preserved at their corresponding archive paths.
- No active task entry or maintained link points to the former paths.
- Task-path, Markdown-link, commit-ownership and repository validation pass.

## Subtasks

- [x] Capture follow-up and plan | Record the request, evidence and ordered archival scope.
- [ ] Reconcile P2-1 completion | Record merged PR #111 and complete its final review/merge state.
- [ ] Reconcile P4-0 completion | Record merged PR #52 and complete its final review/merge state.
- [ ] Archive P2-1 task record | Move its README and verification artefact to the unprefixed archive path.
- [ ] Archive P4-0 task record | Move its README and repetition-review artefact to the unprefixed archive path.
- [ ] Validate archived task inventory | Check paths, links, task ownership and repository checks.
- [ ] Complete PR handoff | Record exact-head validation and remaining owner action.

## Pull-request allocation

- Dedicated Harness PR targeting `dev`; no implementation or release behavior changes.
