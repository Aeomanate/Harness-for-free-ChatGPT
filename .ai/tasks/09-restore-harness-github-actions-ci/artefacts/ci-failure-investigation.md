# CI restoration evidence and verification boundary

## Initial failure

- Main SHA at investigation: `a6b17eb9a8f6b75b52fc8b24a1faf7b8ccfbcf3a`.
- Workflow: `.github/workflows/ci.yml`, workflow ID `446878357`, state `active`.
- Main branch protection was disabled; no required status checks were configured.
- Representative push runs on main, PR #7, PR #8 and PR #9 branches were recorded with zero jobs and zero artifacts before the workflow correction.
- User-provided GitHub Actions UI diagnostic: **Invalid workflow file**, YAML syntax error at line 71.
- The line-71 step name `Fast gate 1: PR commit-message validation` contained an unquoted colon followed by a space. The following step name `Fast gate 2: PR body format validation` had the same defect.
- GitHub rejected the workflow while parsing YAML, before creating the `validate` job. Neither PR-format gate had started; this was not a commit-message checker failure.

## Correction

- Quote both complete Fast gate step-name values in `.github/workflows/ci.yml`.
- Preserve all gate conditions, commands, permissions and artifact behavior.
- The workflow-definition checker runs actionlint over every Harness and target workflow. Existing contract assertions also check mandatory PR-format gates and expected push/PR trigger routing.

## Hosted verification

| Run | Head | Result | Evidence |
|---|---|---|---|
| [#49044990373](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49044990373) | `26d792b40d020c4b151bdc05b006513f748a12b3` | Success | One `validate` job; format gates, workflow validation, fast adapter, repetition review and exact-head snapshot passed. Full checks skipped because PR #9 was draft. |
| [#49045687699](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49045687699) | `acd444c1d751cdc4389def66d5e6f5a89cc468e3` | Success | One `validate` job; 11 fast checks executed, 0 skipped, 0 failed; workflow validation, format gates, repetition review and exact-head snapshot passed. Full checks skipped because PR #9 was draft. |
| [#49095679382](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49095679382) | `42b58b9385243706ee5043c6920503097759ebaf` | Success | Non-draft PR event; full adapter 11 executed, 0 skipped, 0 failed; workflow validation, PR format gates, repetition review, enforcement and full report upload passed. |
| [#49096589811](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49096589811) | `f4ecd4d66e94b211cefa971a7b660dc176ea23ee` | Success | Non-draft PR run; full adapter 11 executed, 0 skipped, 0 failed; six commit-range scenarios including task-label history passed; workflow validation, PR gates, repetition review, patch-applier contract and full report upload passed. |
| [#49096717369](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49096717369) | `47be4b6aa3c21994ec53f3261bc0054b40381ff7` | Success | Final non-draft PR run; full adapter 11 executed, 0 skipped, 0 failed; commit-history gate, workflow validation, PR format, repetition, patch-applier contract and report upload passed. |

Artifacts for run #49045687699:
- `fast-ci-report-acd444c1d751cdc4389def66d5e6f5a89cc468e3`
- `pr-format-report-acd444c1d751cdc4389def66d5e6f5a89cc468e3`
- `fast-repetition-report-acd444c1d751cdc4389def66d5e6f5a89cc468e3`
- `repo-snapshot-acd444c1d751cdc4389def66d5e6f5a89cc468e3`
- `full-ci-report-8aace7dfe3f0bee31ea71a7f7df7cdecefa8aeec` (run #49095679382)
- `pr-format-report-f4ecd4d66e94b211cefa971a7b660dc176ea23ee` (run #49096589811)
- `fast-repetition-report-f4ecd4d66e94b211cefa971a7b660dc176ea23ee` (run #49096589811)
- `full-ci-report-17d1df59904dbaf083d297c682a2dfe977ff1d25` (run #49096589811)
- `full-ci-report-cd65d79290517d4951d1d8caf8f7127b54fe4a69` (run #49096717369)

## Local pre-push verification

- Exact-head source snapshot manifest matched `acd444c1d751cdc4389def66d5e6f5a89cc468e3`.
- Fast adapter: 11 executed, 0 skipped, 0 failed.
- `check_pr_commits.sh --self-test`: passed six range scenarios, including task-label history.
- `check_pr_body.sh --self-test`: passed.
- `pre-push-check.sh`: passed in a synthetic Git worktree with two outgoing task-linked commits across a task-label rename, using the exact command intended for normal pushes.
- Local actionlint installation was attempted by `check-workflows.sh` but could not reach `proxy.golang.org` due DNS/network timeout. This is not reported as a local pass; hosted workflow validation passed on the listed runs.

## Remaining unknowns and required evidence

- PR #7 and PR #10 still require hosted exact-head revalidation on a base that contains the repaired workflow. PR #8 was closed as superseded; PR #10 uses the intended `-v2` branch with the same tree.
- Main remains unprotected. Required-check configuration needs repository administration permission and must follow stable hosted validation.

A zero-job workflow run is never accepted as validation. Static YAML validation is not a substitute for hosted event/job execution.


## Failed validation-path observation

- Run #49096225145 exposed a commit-history validation defect: an earlier valid commit was checked against a later task-label rename. The checker now extracts `.ai/tasks` from each commit's own tree; the six-scenario self-test and final hosted run pass.
- The same failed run reached `Restore draft after failed validation`, but GitHub rejected the `convertPullRequestToDraft` GraphQL mutation with `Resource not accessible by integration`, despite the workflow token having `pull-requests:write`.
- PR #9 was manually converted to draft through the GitHub Connector while the commit gate was repaired. Automatic draft restoration is not verified and remains pending an owner-approved credential or manual fallback.


## Event-driven CI routing correction

- User clarified that CI acceptance must be initiated by workflow configuration and ordinary repository events, not manual workflow dispatch.
- Removed `workflow_dispatch` and its mode input. Push events now run the fast adapter and build/upload an exact-head source snapshot on the same hosted runner; draft PR events retain fast checks and snapshot generation; non-draft PR events retain full validation.
- Extended `.github/scripts/check-workflows.sh` to reject reintroduction of manual dispatch and require push-triggered exact-head snapshot creation.
- Hosted push-run evidence for the resulting head is required before this task item can be marked complete. The associated push event on PR #9 should exercise fast, full and snapshot paths in one real runner.


## Hosted push-run verification of event-driven routing

- Exact head: `fd6016fc4f4a32e0f364e6e3f8ec08d187479a0a`.
- Push run: [#49097865121](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49097865121), one GitHub-hosted `validate` job.
- Workflow-definition validation passed after updating the contract assertions to require push-triggered snapshot generation and reject `workflow_dispatch`.
- Fast adapter: 11 executed, 0 skipped, 0 failed. Full adapter: 11 executed, 0 skipped, 0 failed. Patch-applier contract, repetition review and all report uploads passed.
- Exact-head snapshot artifact `repo-snapshot-fd6016fc4f4a32e0f364e6e3f8ec08d187479a0a` uploaded; its manifest commit matches the triggering head.
- The run remains failed overall because the PR commit-history gate rejects two task-documentation commits whose subjects do not map to checklist labels in their own commit trees. Draft restoration also failed with the previously recorded GitHub token permission limitation. Neither failure invalidates the successful fast/full adapters or snapshot build, but both prevent PR acceptance.


## Final hosted verification after history normalization

- Exact PR head: `fc582e6ed993b8df281c7578d497fe792834dd43`; the 19-commit PR history was retained. The two invalid subjects were corrected to exact task checklist labels, and their descendants were replayed without changing any commit tree.
- Push workflow run [#49114037848](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49114037848) resolved PR #9 context and completed one GitHub-hosted `validate` job successfully.
- PR commit-message gate passed all 19 authored commits; PR body format gate passed.
- Hosted workflow-definition validation passed. Fast adapter: 11 executed, 0 skipped, 0 failed. Full adapter: 11 executed, 0 skipped, 0 failed.
- Changed-file repetition review, patch-applier contract, fast/full/PR-format report uploads, exact-head snapshot build and snapshot upload all passed.
- Snapshot artifact `repo-snapshot-fc582e6ed993b8df281c7578d497fe792834dd43` contains manifest commit `fc582e6ed993b8df281c7578d497fe792834dd43` and tree `0f050b1dcaf1809bf6a44302cb90c51086ac2b7f`.
- Local `bash .github/scripts/pre-push-check.sh` passed commit-message validation for the five rewritten outgoing commits, then stopped because the local environment could not resolve `proxy.golang.org` while installing actionlint. This is not reported as a local workflow-validation pass; the hosted validator passed. The local fast adapter independently passed 11/11.
- Draft restoration was skipped on this successful run. Its earlier GitHub token permission failure remains unresolved and is not represented as verified.


## Duplicate same-repository event execution found in review pass 4

- The final-history head `fc582e6ed993b8df281c7578d497fe792834dd43` triggered both push run [#49114037848](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49114037848) and pull-request synchronize run [#49114042651](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49114042651).
- Both runs allocated a GitHub-hosted `validate` job and completed the full adapter successfully. The push run also built/uploaded the exact-head snapshot. This duplicated validation for one same-repository branch update.
- The workflow now skips the `pull_request/synchronize` job only when the PR head repository equals the base repository. The push event resolves the associated PR and runs the commit/body gates and full validation. Fork PR synchronize events remain enabled because their source pushes do not trigger this repository's push workflow.
- `.github/scripts/check-workflows.sh` now asserts this routing guard. The updated hosted run must show one executing push job and a skipped same-repository synchronize job, with fork synchronization still accepted by the condition.


## Final hosted verification after duplicate-run suppression

- Exact PR head: `6a77eeee4f5147c9d2aeed8c33483884853041cc`.
- Push run [#49114583562](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49114583562) completed one GitHub-hosted `validate` job successfully. It resolved PR #9 context and passed the PR commit-message gate for all 22 authored commits and the PR body format gate.
- Hosted workflow-definition validation passed, including the new assertion for same-repository PR synchronize suppression. Fast adapter: 11 executed, 0 skipped, 0 failed. Full adapter: 11 executed, 0 skipped, 0 failed. Repetition review and patch-applier contract passed.
- Fast, PR-format, repetition and full reports uploaded. Exact-head snapshot artifact `repo-snapshot-6a77eeee4f5147c9d2aeed8c33483884853041cc` uploaded; its manifest commit is `6a77eeee4f5147c9d2aeed8c33483884853041cc` and tree is `1de0f4bf7ab8fc1abedda984c3684fe655b563fa`.
- Matching pull-request synchronize run [#49114588336](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49114588336) contained a skipped `validate` job and allocated no runner. The push run was the only executing runner for this same-repository update.
- Fork PR synchronize events remain enabled by the job condition when `head.repo.full_name != github.repository`; this path is preserved by static workflow validation but was not runtime-tested against a fork PR in this pass.
- The automatic draft-restoration mutation remains unverified because of the previously recorded GitHub token permission limitation. It was skipped on this successful run.
