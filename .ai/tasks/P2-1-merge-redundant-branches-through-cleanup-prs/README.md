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
|---|---|---|---|

## Pull-request allocation

- [PR #111](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/111) — open, ready for review, targeting `dev`.


## Verification

- Consumer cleanup candidate: `Aeomanate/Vacancy-Progress` branch `docs/project-charter-and-learning-path` pointed to `22fc3d49b3416a8e3d3229fc3310f6c9c9cd91b9`, was 57 commits behind and 0 ahead of `dev`, had no open PR reference and was not protected. Repository delete-after-merge was enabled; PR #1 was closed.
- [Vacancy Progress PR #9](https://github.com/Aeomanate/Vacancy-Progress/pull/9) merged into the disposable sink. GitHub automatically removed `docs/project-charter-and-learning-path`; the branch lookup returned 404.
- [Vacancy Progress PR #10](https://github.com/Aeomanate/Vacancy-Progress/pull/10) was closed unmerged. Pinned Harness merge-deleter [run 51648544984](https://github.com/Aeomanate/Vacancy-Progress/actions/runs/51648544984) passed and removed `cleanup/sink-docs-project-charter-20261224`; the branch lookup returned 404.
- Vacancy Progress `main` remained `617393f3a7bb71884e4d97a933cc430b251a6a30`; `dev` remained `3691c2191005e1670443037d5dfe03269740d347`. The existing PR #8 was untouched.

- Cleanup candidate: PR #109 was explicitly closed as superseded by PR #110. Its source branch pointed to the exact closed-PR head and had no open PR; the owner comment confirms its implementation is preserved by PR #110.
- [PR #112](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/112) merged into the disposable sink (merge commit `0d844027bda9d911dfcc7801821812f969b38743`). GitHub automatically removed `feature/release-driven-consumer-pin-refresh`; the branch lookup returned 404.
- [PR #113](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/113) was closed unmerged. Merge-deleter [run 51646351936](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51646351936) passed and deleted `cleanup/sink-pr109-20261224`; the branch lookup returned 404.
- Retained refs are unchanged: `main` remains `435edc8a064b09ab10b68047cf271f98327246ee`; `dev` remains `4fad9aac404075244d9921008cb947cee1f8f886`.

- Latest exact-head push CI [run 51645228467](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51645228467) passed PR commit/body gates, workflow-definition validation, fast repository checks, changed-file repetition review, patch-applier contract and exact-head snapshot upload.
- Harness version validation [run 51644907206](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51644907206) passed.
- Local Markdown link validation passed: 63 Markdown files, 109 local targets, 0 missing and 0 undefined references. English-script, PR-body, commit-subject and relevant self-tests passed.
- Full repetition inventory completed; the new cleanup section introduced no repeated phrase cluster. The local workflow-validator attempt could not install actionlint because DNS resolution was unavailable; hosted workflow-definition validation passed.
- Latest ready-event full CI [run 51646970610](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51646970610) passed the full standard adapter: 13 executed, 0 skipped, 0 failed. It scanned 64 Markdown files and 109 local targets with 0 missing and 0 undefined references; workflow definitions, PR commit/body gates, changed-file repetition review and patch-applier contract passed.
- Cleanup PR full CI [run 51646085852](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51646085852) passed the same 13 checks with 0 skipped and 0 failed; Harness version validation [run 51646085992](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51646085992) passed.
- Latest PR #111 push CI [run 51646563207](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51646563207) passed after the append-only task mapping repair. The late task entry was accepted; no commit history was rewritten.
- An earlier push check caught a missing task item for commit `700b6620d26c`; the exact subtask was appended in a later commit, and the checker accepted the repair without rewriting history.
- Vacancy Progress PR #9 full CI [run 51648280947](https://github.com/Aeomanate/Vacancy-Progress/actions/runs/51648280947) passed. Commit validation accepted the one authored task-record commit; workflow definitions, Harness baseline checks, repetition inventory and isolated target checks passed. Optional build artifacts were skipped because no application build is configured.
- All source and sink branches are confirmed absent; neither repository's `main` or `dev` changed.
- Harness version validation [run 51646970566](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51646970566) passed.
- The local workflow-validator attempt could not install actionlint because DNS resolution was unavailable; hosted workflow-definition validation passed on the exact PR head.
