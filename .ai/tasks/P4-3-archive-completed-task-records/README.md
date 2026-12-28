# Archive completed task records

## Original request

"Continue"

## Follow-up context

The current backlog review found two task records whose implementation PRs are already merged while their records still show pending review/merge:

- P2-1 - Merge redundant branches through disposable cleanup PRs; implementation PR #111 merged into `dev`.
- P4-0 - Granular task priorities and folder migration; implementation PR #52 merged into `dev`.

Reconcile their final state, preserve their supporting artefacts and move both records to the canonical archive.

## Severity

Fixes

## Priority

P4 - housekeeping that corrects completed task state and keeps the active backlog accurate.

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
- [x] Reconcile and archive completed records | Record merged PRs #111/#52 and move both task folders with their artefacts.
- [x] Validate archived task inventory | Confirm both archive paths, artefacts, local links, task ownership and fast repository checks.
- [x] Complete PR handoff | Link PR #219, record validation scope and preserve the draft review gate.
- [ ] User review and merge | Await the user's review and explicit merge decision.

## Pull-request allocation

- [PR #219](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/219) - draft, targeting `dev`; the user controls readiness and merge.
