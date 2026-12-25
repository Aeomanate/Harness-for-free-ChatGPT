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

- [x] Capture user request | Record the request, scope and ordered implementation plan.
- [x] Define safe cleanup gate | Distinguish redundant branches from inactive or valuable work.
- [x] Document merge-based cleanup | Use disposable sink PRs and GitHub auto-delete.
- [x] Preserve sink cleanup boundary | Keep cleanup out of main/dev and reuse close-event cleanup.
- [x] Validate and review | Check links, repetition, workflow contracts and the complete diff.
- [x] Record PR allocation | Add PR #111 and record current validation evidence.
- [x] Retire superseded PR branch | Merge the confirmed redundant PR #109 head into a disposable sink.
- [x] Remove cleanup sink | Close the sink PR unmerged and verify its automatic removal.
- [x] Retire redundant consumer branch | Merge the fully integrated Vacancy Progress branch into a disposable sink.
- [x] Remove consumer cleanup sink | Close the sink PR unmerged and verify target merge-deleter.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
| c5d9f1b5f5f7926a4e020507d4c6158164cfc67c | Merge redundant branches through disposable cleanup PRs | Validate and review | The commit subject used a shortened task title; preserve exact ownership without rewriting the commit. |
| 41f6da6490fe6fb0c056b2f1781903e0338320ad | Merge redundant branches through disposable cleanup PRs | Validate and review | The verification-evidence cleanup commit used the shortened task title; retain exact ownership without rewriting history. |
|---|---|---|---|

## Pull-request allocation

- [PR #111](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/111) — open, ready for review, targeting `dev`.


## Verification summary

- The cleanup procedure and all previously executed source/sink retirements have historical evidence in [the verification report](artefacts/verification.md).
- Earlier exact-head full CI passed 13 checks with 0 skipped and 0 failed; Harness version validation passed.
- The branch was synchronized with current `dev` after PR #108 merged. A fresh exact-head full CI and version validation are required before this PR is merged.
