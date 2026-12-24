# Merge redundant branches through disposable cleanup PRs

## Original request

"Continue obvious work. Add PR to the harness about redundant branches removal: you just make the merge and the branch auto-removes."


## Severity

Additive

## Priority

P2 — Adds a reusable cleanup procedure without blocking current release or feature work.

## Context and constraints

- Harness development uses `main <- dev <- feature/*`; cleanup must not add unrelated content to either long-lived branch.
- The Harness repository has `delete_branch_on_merge=true`, so GitHub removes a same-repository PR head after merge.
- The existing merge-deleter workflow removes eligible PR head branches when PRs close. This task documents a merge-based path for explicitly redundant branches; it does not replace or rewrite that workflow.
- A branch is redundant only when its work is already integrated or explicitly abandoned. Age, inactivity or a closed PR alone is not proof.
- Preserve branches with active PRs, unreviewed/needed commits, fork ownership, protected names, another open PR using the head, or a head that advanced after review.
- Never merge a cleanup sink into `main` or `dev`; cleanup merges are disposable and must not alter long-lived branch trees or release history.
- Do not directly delete refs. Use PR merges so GitHub's configured delete-after-merge behavior removes source branches.

## Acceptance criteria

- The canonical session workflow describes how to identify a truly redundant branch and preserve active or valuable work.
- The procedure merges each approved redundant source branch into a disposable cleanup sink through a PR; GitHub auto-removes the source branch after merge.
- Cleanup sink handling is explicit and does not merge its contents into `main` or `dev`; its own removal uses the existing close-event cleanup workflow.
- The procedure verifies auto-delete configuration and stops when the expected automatic cleanup cannot be guaranteed.
- The workflow documents evidence checks and skip conditions; it does not prescribe direct branch deletion or blind bulk merges.
- Markdown links, repetition review and relevant Harness checks pass.

## Subtasks

- [ ] Capture user request | Record the request, scope and ordered implementation plan.
- [ ] Define safe cleanup gate | Distinguish redundant branches from inactive or valuable work.
- [ ] Document merge-based cleanup | Use disposable sink PRs and GitHub auto-delete.
- [ ] Preserve sink cleanup boundary | Keep cleanup out of main/dev and reuse close-event cleanup.
- [ ] Validate and review | Check links, repetition, workflow contracts and the complete diff.
- [ ] Record PR allocation | Add the PR number and final verification evidence.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|

## Pull-request allocation

- Unassigned
