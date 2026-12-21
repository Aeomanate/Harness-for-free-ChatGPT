# Task-based pull-request naming and priority labels

## Original request

“If commits consist of subtasks, then the pr itself should be named as the task. During the work, we could touch related project sides, so the heading table still relevant. I want any pr named as the task. Additionally, we could tag them with custom pr tags with priorities. Propose more understandable naming and tegging rules - and suggest these requirements for consumers when they don't have any pr policies.”

## Severity

Substantial

## Priority

P4 — workflow discoverability and repository housekeeping; schedule immediately after the granular task-priority migration is complete.

## Context and constraints

- This task follows [Granular task priorities and folder migration](../P4-0-granular-task-priorities/README.md); do not implement it as part of that migration.
- The canonical task title is the identity of the PR. Commits remain subtasks/implementation units under that task and must not rename the PR around an individual commit.
- The PR title should expose the priority-local ordering token as well as the canonical task title, so a merge candidate is recognizable without opening the PR: `P<priority>-<N> — <Canonical task title>`.
- Use one custom priority label from `priority:P0` through `priority:P4`; labels support filtering while the title exposes the ordering number.
- Keep the affected-area heading/table in the PR description. A single task may touch related project sides; the table describes those impacts without turning them into multiple PR identities.
- Consumer guidance is conditional: recommend the baseline only when a consumer has no established PR naming/priority policy. Do not override or duplicate an existing consumer policy.
- Keep the PR policy in the Harness workflow owner; consumer-specific adoption decisions remain in each consumer repository.

## Acceptance criteria

- Every PR title identifies its canonical task, not an individual commit or subtask.
- The title includes the task's current priority and local subpriority in the form `P<priority>-<N> — <Canonical task title>`.
- Exactly one `priority:P0`–`priority:P4` label is assigned to each open PR; its value matches the task folder priority.
- The PR description retains an affected-area table for related repository/project areas touched by the task.
- Commit subjects continue to use the canonical task title and exact subtask label.
- The workflow explains how to handle a task requiring multiple independently reviewable PRs without treating commits as separate tasks.
- Consumer guidance recommends this baseline only for repositories without an existing PR policy and preserves established consumer conventions.
- Existing PRs are migrated deliberately with title/label checks and no change to implementation scope or merge readiness.

## Subtasks

- [ ] Define canonical PR title | Align task folder identity, title prefix and task title.
- [ ] Define priority label taxonomy | Specify exactly one matching priority label per open PR.
- [ ] Preserve affected-area summary | Keep a concise PR-body table for related project sides.
- [ ] Align commit and PR identity | Ensure commits remain subtasks of the PR's canonical task.
- [ ] Define multi-PR task handling | Avoid ambiguous titles when a task needs independent PRs.
- [ ] Add conditional consumer guidance | Recommend defaults only where consumers lack an existing PR policy.
- [ ] Migrate existing PR metadata | Apply titles and labels without altering implementation scope.
- [ ] Validate policy and examples | Check title, label, task-priority and consumer-policy consistency.

## Pull-request allocation

- Unassigned; create a focused Harness PR after P4-0 is complete.
