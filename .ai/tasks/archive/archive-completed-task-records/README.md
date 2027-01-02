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
- [x] User review and merge | PR #219 merged into dev after the required checks passed.

## Pull-request allocation

- [PR #219](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/219) - merged into dev (merge commit 5472e28a34ff0a1b251bbf324ced5ff491b3bb65).
- PR #235 - open draft, targeting `dev`; owns the eight-record archive follow-up.


## Follow-up request - verify open PRs and continue with backlog (2026-12-28)

Original request:

> Verify other opened prs and continue with backlog

### Inventory findings

- Reconciled all 23 active task records on current `dev`, all five open PRs, the complete branch inventory and merged implementation PRs.
- Thirteen task records have all subtasks complete, their implementation outcomes are integrated or their work is documentation-only, and no open PR or unmerged task branch owns remaining work in those records.
- The P1-3 stale-notification state-safety implementation is PR #116. PR #107 is the separate consumer synchronization exemption and remains referenced as related work.
- PR #208 was intentionally closed unmerged after the disposable cleanup sink was verified empty and removed.
- Active task records contain no cross-links to the thirteen candidate folders.
- The remaining active tasks retain their open subtasks, explicit owner actions or open-PR follow-ups.

### Additional archival scope

Archive these completed records, preserving their contents and any supporting files:

- `P0-1-fix-consumer-ci-event-routing` - PRs #160 and #163 merged.
- `P0-3-resolve-ambiguous-commit-task-mapping` - PR #164 merged.
- `P1-0-keep-stale-harness-pr-notifications-nonblocking` - PRs #166 and #192 merged.
- `P1-2-allow-github-actions-snapshot-commits` - PRs #146 and #156 merged.
- `P1-2-no-unsolicited-compatibility` - PR #106 merged.
- `P1-3-stale-pr-notification-state-safety` - PR #116 merged; PR #107 is separate related work.
- `P1-4-validation-evidence-lifecycle` - PR #108 merged.
- `P1-5-dev-only-merge-routing-and-branch-cleanup` - all required cleanup outcomes verified; PR #208 closed after sink removal.
- `P1-8-dev-pr-uniqueness-and-consolidation` - PR #201 merged; PR #202 completed its maintenance refresh.
- `P2-0-task-and-ci-evidence` - its single documentation-only subtask is complete.
- `P2-2-behavior-focused-test-writing-rules` - PR #135 merged.
- `P2-3-reconcile-completed-task-checklists` - PR #213 merged.
- `P3-1-versatile-answer-writing-style` - PR #217 merged.
- `P1-6-separate-local-remote-ci-capability` - PR #225 merged; archive its completed task record and preserve its history.

### Scope and constraints

- Preserve original task titles, requests, priorities, checklist labels, decisions, historical mappings and supporting files.
- Move each complete folder under `.ai/tasks/archive/<task-name>/` without its priority prefix.
- Correct the P1-3 task's implementation allocation to PR #116 and retain PR #107 as separate related work.
- Preserve the original P2-1 and P4-0 archival work already present in this PR.
- Keep tasks with open acceptance items, owner actions or open-PR follow-ups active.
- Keep PR readiness and merge decisions under user control.

### Acceptance criteria

- All fourteen verified completed task folders are archived with every file preserved.
- The P1-3 archived record accurately identifies PR #116 as its implementation.
- No active task record or maintained link points to the moved paths.
- Every archived folder and its files are present at the canonical archive path.
- The completed PR #225 task record is archived with its original request, subtasks and supporting evidence preserved.
- Task ownership, Markdown links, content policies, fast checks and exact-head snapshot validation pass.

### Ordered subtasks

- [x] Reconcile additional completed records | Verify task checklists, merged outcomes, active branches and open PR ownership.
- [x] Archive additional completed records | Move all thirteen verified folders and preserve their files.
- [x] Archive the completed CI capability record | Move the completed PR #225 task record into the canonical archive with its history preserved.
- [x] Correct archived PR allocation | Record PR #116 for state-safety work and PR #107 as separate related work.
- [x] Validate archive and references | Check paths, links, ownership, content policies and fast repository checks.
- [x] Refresh PR handoff | Record current overlap review, exact-head checks and the remaining user action.


### Completion evidence

- Fourteen additional completed task folders are archived; this PR now archives sixteen completed task records in total.
- The P1-3 state-safety record identifies PR #116 as its implementation and keeps PR #107 as separate related work.
- All fourteen archive destinations exist, their former active paths are absent, and the active task-record scan found no links to the moved paths.
- The completed PR #225 task record is archived with its original request, subtasks and history preserved.
- The expanded PR handoff records the current overlap review and user-controlled review/merge state.


## Follow-up request - archive newly completed task records (2027-01-02)

Original request:

> Continue

### Current repository state

- PRs #228 and #216 have merged into dev; their exact-head full validation and post-merge CI/version/release workflows succeeded.
- At follow-up capture, dev had no open PRs and the branch inventory contained only main and dev. The archive follow-up now has its own draft PR.
- The latest development release is 1.23.29-dev.
- The active task inventory contains eight additional records whose Harness-owned work is complete and whose implementation PRs are merged.
- P1-1 task-first traceability remains active because its task record retains a separate consumer PR #41 handoff. That independent repository is outside the current authorization; preserve the task record and leave that follow-up untouched.
- Other active tasks with unchecked implementation work or owner actions remain active.

### Additional archival scope

Archive these eight completed task folders and preserve every file and artefact:

- P1-0-agent-managed-consumer-harness-refresh - PR #222 merged.
- P1-3-paired-consumer-preflight-package-mapping - PR #230 merged.
- P1-9-explicit-cross-repository-authorization - PR #214 merged.
- P1-10-stable-release-consumer-pin-policy - PR #228 merged.
- P2-1-repo-cloning-for-ai-from-ci - PRs #231 and #232 merged.
- P2-5-local-tool-discovery-and-capability-verification - PR #220 merged.
- P3-0-user-facing-readme-rewrite - PR #216 merged.
- P4-3-archive-completed-task-records - PR #219 merged; archive this completed archival task record with its new follow-up.

Archive destinations use the task name without the priority/subpriority prefix:

- .ai/tasks/archive/agent-managed-consumer-harness-refresh/
- .ai/tasks/archive/paired-consumer-preflight-package-mapping/
- .ai/tasks/archive/explicit-cross-repository-authorization/
- .ai/tasks/archive/stable-release-consumer-pin-policy/
- .ai/tasks/archive/repo-cloning-for-ai-from-ci/
- .ai/tasks/archive/local-tool-discovery-and-capability-verification/
- .ai/tasks/archive/user-facing-readme-rewrite/
- .ai/tasks/archive/archive-completed-task-records/

### Scope and constraints

- Preserve original task titles, original requests, severity/priority, historical subtask labels, commit mappings, decisions and supporting artefacts.
- Reconcile stale task status against the exact merged PR evidence before moving folders.
- Keep the P1-1 task-first traceability record active while its separate consumer PR #41 handoff remains outside current authorization.
- Keep every other task with unchecked implementation work, owner actions or open-PR follow-ups active.
- Update maintained links to moved paths in the same PR; preserve historical references and exact commit history.
- Move folders without priority/subpriority prefixes and preserve all files byte-for-byte unless a task-state or maintained-link correction is required.
- Keep the archive PR limited to the eight verified completed task records and this archival task's own closeout.

### Acceptance criteria

- All eight listed task folders are archived at their canonical unprefixed paths.
- P1-3 records PR #230 as merged and marks its final merge subtask complete.
- P1-10 records PR #228 as merged and marks exact-head validation complete.
- P3-0 records PR #216 as merged and marks final validation and handoff complete.
- P4-3 records PR #219 as merged and all previous archival subtasks complete.
- The other four task records accurately record their merged PRs and preserve their existing completed checklists.
- P1-10's review artefact self-reference points to its archive path.
- No active task record, index or maintained entrypoint points to any former task path.
- The archive contains 37 task folders after the eight additions.
- All original files and supporting artefacts are preserved at their archive destinations.
- Task-path/ownership validation, Markdown links, content policy, fast checks and exact-head full CI pass.

### Ordered subtasks

- [x] Capture post-merge archive scope | Record the current no-open-PR state, merged evidence and completed task list.
- [x] Reconcile completed task records | Updated stale merge/validation status and PR allocations for all eight records.
- [x] Archive completed task folders | Moved all eight task folders to unprefixed archive paths, preserving every file.
- [x] Update maintained references | Updated the P1-10 review artefact self-reference and confirmed no active old-path references.
- [ ] Validate archive inventory | Check the 37-folder count, file preservation, links, ownership and exact-head CI.
- [ ] Complete PR handoff | Update overlap review, PR body, readiness and merge evidence.
