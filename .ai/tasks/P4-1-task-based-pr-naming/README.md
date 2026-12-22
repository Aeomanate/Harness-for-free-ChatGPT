# Task-based pull-request naming without priority labels

## Original request

“If commits consist of subtasks, then the pr itself should be named as the task. During the work, we could touch related project sides, so the heading table still relevant. I want any pr named as the task. Additionally, we could tag them with custom pr tags with priorities. Propose more understandable naming and tegging rules - and suggest these requirements for consumers when they don't have any pr policies.”

## Severity

Substantial

## Priority

P4 — workflow discoverability and repository housekeeping; schedule after the granular task-priority migration.

## Context and constraints

- The canonical task title is the identity of the PR. Commits remain implementation units under that task and must not rename the PR around an individual commit.
- Use `P<0-4> - <Canonical task title>` for a task-sized PR.
- When a task is too large for one independently reviewable PR, append ` - #N - <Subtask name>`; `#N` is the subtask number, not the GitHub PR number or the task folder's priority-local subpriority.
- The task-folder subpriority orders tasks within a priority; the optional PR suffix numbers subtasks within one task. These numbers have different meanings.
- Do not assign priority labels. The `P<0-4>` title prefix communicates priority; remove existing priority labels when migrating open PRs.
- Keep the affected-area heading/table in the PR description. A single task may touch related project sides; the table describes those impacts without turning them into multiple PR identities.
- Consumer guidance is conditional: recommend this baseline only when a consumer has no established PR naming or labeling policy. Do not override or duplicate an existing consumer policy.
- Keep the PR policy in the Harness workflow owner; consumer-specific adoption decisions remain in each consumer repository.

## Acceptance criteria

- Every PR title identifies its canonical task, not an individual commit or subtask.
- Task-sized PRs use `P<0-4> - <Canonical task title>`.
- A split task uses `P<0-4> - <Canonical task title> - #N - <Subtask name>`, with N identifying the subtask.
- No priority labels are assigned; existing priority labels are removed as PR metadata is migrated.
- The PR description retains an affected-area table for related repository/project areas touched by the task.
- Commit subjects continue to use the canonical task title and exact subtask label.
- The workflow explains how to handle a task requiring multiple independently reviewable PRs without treating commits as separate tasks.
- Consumer guidance recommends this baseline only for repositories without an existing PR policy and preserves established consumer conventions.
- Existing PRs are migrated deliberately without changing implementation scope or merge readiness.

## Subtasks

- [ ] Define canonical PR title | Use the priority prefix and optional numbered-subtask suffix; #N means subtask number.
- [ ] Remove priority-label taxonomy | Do not assign priority labels; remove existing priority labels from open PRs.
- [ ] Preserve affected-area summary | Keep a concise PR-body table for related project sides.
- [ ] Align commit and PR identity | Ensure commits remain subtasks of the PR's canonical task.
- [ ] Define multi-PR task handling | Avoid ambiguous titles when a task needs independent PRs.
- [ ] Add conditional consumer guidance | Recommend defaults only where consumers lack an existing PR policy.
- [ ] Migrate existing PR metadata | Apply titles and remove priority labels without altering implementation scope.
- [ ] Validate policy and examples | Check title, subtask numbering, task priority and consumer-policy consistency.

## Pull-request allocation

- Unassigned; create a focused Harness PR after P4-0 is complete.
