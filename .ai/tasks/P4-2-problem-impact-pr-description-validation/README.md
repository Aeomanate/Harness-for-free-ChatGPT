# Require explicit PR problem and impact sections

## Original request

Require every pull request description to explain the problem being solved and the impact of leaving it unsolved, and enforce that structure through the existing PR body format check.

## Severity

Substantial

## Priority

P4 — a process-quality improvement that should land after the active higher-priority Harness CI and integration work; it does not block current delivery.

## Context and constraints

- Extend the existing canonical PR body validator; do not create a parallel validation path.
- Preserve the current Original task, Execution / implementation and Handoff sections.
- Problem must describe an observable defect, limitation, missing capability or unmet requirement.
- Impact must explain the consequence for users, maintainers, reliability, security, correctness or workflow.
- Keep problem and impact distinct from the proposed solution.
- The checker can enforce section presence and non-placeholder content, but semantic accuracy remains a review responsibility.
- Update every currently open PR body in Harness and the active consuming repository set with evidence-backed statements.
- Do not claim unsupported behavior or rewrite the original task scope.

## Acceptance criteria

- PR bodies contain top-level sections in this exact order: Problem, Impact, Original task, Execution / implementation, Handoff.
- Problem and Impact each contain meaningful non-placeholder content; empty and obvious placeholder sections fail.
- Existing severity table, section ordering and HTML list nesting checks remain intact.
- Self-tests cover valid bodies, missing sections, empty sections, placeholder-only content, malformed severity rows and malformed list markup.
- CI invokes the extended existing checker on `ready_for_review` and `edited` events only; initial `opened`, `synchronize` and `reopened` events remain excluded.
- All currently open PRs in the Harness and Resume Builder repositories have evidence-backed Problem and Impact content.
- PR descriptions retain their existing implementation and handoff information.
- Legacy Harness PRs that must be reviewed before the strict validator reaches `dev` may temporarily retain Problem and Impact as subsections under Original task; convert them to top-level sections once the validator is available in their base branch.

## Subtasks

- [x] Define problem and impact contract | Specify distinct evidence-based meanings and exact PR section order.
- [x] Extend PR body checker | Require non-empty non-placeholder Problem and Impact sections.
- [x] Expand checker regression tests | Cover missing, empty and placeholder sections while preserving existing checks.
- [x] Update canonical workflow guidance | Make the problem-impact requirement part of PR preparation and review.
- [x] Update open pull requests | Add evidence-backed Problem and Impact sections without changing original scope.
- [x] Validate current PR descriptions | Check section content, severity rows and compatibility with each PR's current validator.
- [x] Validate hosted Harness CI | Confirm exact-head push CI and PR body gate pass.
- [x] Harden edited-event validation | Skip full checks only for body-only edits; preserve ready-only PR triggers and retain full validation for title/base edits.
- [x] Complete top-level body rollout | PR #55 and the follow-up workflow fixes are merged; the current validator enforces the canonical top-level sections.
- [x] Complete open-PR readiness review | The 2026-12-28 inventory found no open PRs in Harness or ChatGPT-Resume-Builder.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| 5f8275efd8e0555dbe6256b3b14bfb510d91559f | Require explicit PR problem and impact sections | Complete open-PR readiness review | The request and plan were recorded in this commit, but the matching subtask row was omitted from its task tree. Preserve the commit and add this exact-SHA mapping rather than rewriting history. |
| 0402b89f9173b1e5925fafe4b0a1ba0b7ed4676a | Require explicit PR problem and impact sections | Restore PR #56 release tooling after stale merge-tree loss | The assistant-authored commit used a nine-word task label before the eight-word limit was enforced. Exact-SHA mapping preserves its history without rewriting the commit. |
| 5d3d01817de3d68704624723461df49cbc615272 | Require explicit PR problem and impact sections | Restore PR #56 release tooling after stale merge-tree loss | The assistant-authored commit used a nine-word task label before the eight-word limit was enforced. Exact-SHA mapping preserves its history without rewriting the commit. |

## Pull-request allocation

- PR #55 targets current `dev` and reapplies this task on the integration head. PR #53's merge commit is not reachable from current `dev`; its changes were merged into a stale stacked base and are not part of the stable release batch.

## Verification

- Exact-head push CI [run 50853028442](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50853028442) passed both PR format gates, workflow validation, all 12 fast checks, repetition review, patch-applier contract and exact-head snapshot upload. Full checks were skipped because PR #53 was draft at that time.
- PR-description edit CI [run 50853218818](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50853218818) passed the body gate, workflow validation and fast checks.
- Ready-state exact-head full CI [run 50858157777](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50858157777) passed commit validation, PR-body validation, workflow validation, all 12 full checks, repetition review and patch-applier contract.
- Follow-up body-edit CI [run 50858409879](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50858409879) passed commit validation, PR-body validation, workflow validation and fast repetition review; full checks were skipped because the event changed only the PR description.
- All eight open PR descriptions (#45, #47, #49, #51, #52, #53, Resume Builder #33 and #38) have evidence-backed Problem and Impact content and retain their severity rows and implementation/handoff information.
- Harness PRs #45, #47, #49 and #51 are ready in a temporary legacy-compatible format: Problem and Impact are `###` subsections inside `## Original task`, so their existing three-heading checker still accepts them. Their exact-head full checks passed before this body-only migration; PR #47's run [50857529621](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50857529621) passed full repository checks but rejected the earlier five-top-level-heading body. The current bodies have the exact three required H2 headings, all severity rows and both Problem/Impact subsections.
- PR #52 was subsequently merged into `dev` after its commit-history repair. Its final exact-head full CI [run 51124468926](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51124468926) passed commit/body gates, workflow validation, fast and full repository checks, repetition review, patch-applier contract, exact-head snapshot upload and enforcement.
- PR #53 was merged into its stale stacked base, but its merge commit is not reachable from current `dev`. PR #55 reapplies the implementation directly on current `dev`.
- The initial draft event correctly rejected the legacy three-section body after the new validator entered the PR merge ref. Updated PR #55 to the required five-section format. Exact-head fast validation [run 51181294040](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51181294040) passed commit subjects, PR body format, workflow definitions, all 12 fast checks, changed-file repetition review, patch-applier contract and exact-head snapshot upload. The PR was subsequently marked ready; latest exact-head validation is tracked separately.
- No release PR was merged.


## Follow-up request (2026-12-23)

> Continue obvious work until you have no new findings after review passes. Make all requested prs ready.

### Review plan

- [x] Inventory every open PR in Harness and Resume Builder; record its base/head, draft state, dependency chain and exact-head checks.
- [x] Review each PR diff, task ownership, commit subjects, body structure, mergeability, reviews and unresolved review threads.
- [x] Fix evidence-backed omissions in open PR descriptions while preserving compatibility with each PR's current base-branch validator.
- [x] Re-run required checks after every content change; do not mark a PR ready while required checks are pending, blocked or failing.
- [x] Keep release PRs draft when their prerequisites require integration into shared branches; do not merge or rewrite shared history without explicit authorization.
- [x] Record final readiness and any user-action blockers in this task and the affected PR handoffs.


## Follow-up — integrate current development rules

**Original request:** “Make all possible PRs ready. If all reviews pass and there are no new issues, merge to dev and then to main in the appropriate order.”

**Observed integration issue:** PR #55 is based on `85670eea8bdb89288a003b57093fe8d2127a9081`, while `dev` now includes PR #89 and PR #56. Its synthetic merge ref still uses the stale base, so it runs the old commit checker and rejects a task entry added after its associated commit.

### Acceptance criteria

- Record the exact overlapping files and conflict cause before resolving.
- Merge the current `dev` head into this PR branch with a normal two-parent merge commit; preserve all PR #55 commits.
- Retain the Problem/Impact PR-body validator and its edited-event behavior.
- Use the current-base-aware commit checker and append-only late-task repair from `dev`.
- Ensure commits already reachable from current `dev` are excluded from PR #55's authored commit validation.
- Keep the late task entry for commit `5f8275efd8e0555dbe6256b3b14bfb510d91559f`; do not amend that commit.
- Run exact-head commit/body gates, workflow checks, fast/full checks, review and snapshot validation.

### Ordered subtasks

- [x] Record PR #55 integration plan | Capture the stale-base issue and repair sequence.
- [x] Identify overlapping files and exact conflict cause | Compare PR #55 with current `dev` from the merge base.
- [x] Integrate current `dev` into PR #55 | Use a merge commit; do not rewrite history.
- [x] Resolve overlapping workflow and documentation changes | Preserve PR #55 body checks and current dev task rules.
- [x] Validate late task repair and current-base filtering | Confirm the 5f8275 task entry resolves without a SHA rewrite.
- [x] Run exact-head CI and review | Require all gates and snapshot to pass.
- [x] Merge PR #55 into `dev` | PR #55 merged to `dev` after exact-head validation passed.

### Integration overlap inventory

The merge base is `85670eea8bdb89288a003b57093fe8d2127a9081`. Current `dev` is `d770bb1f0755392ba1bd5bb01f0cf47b21f2b3cd`; PR #55 is `2f4df8af81d9d8e50f288c1444f786a98e718d69`.

The overlapping paths are:

- `.ai/workflows/TASKS_AND_COMMITS.md`: PR #55 adds Problem/Impact sections and content requirements. Current `dev` already includes task-first recovery and release-table policy. Merge the new body rules into the current file without dropping either policy.
- `.github/scripts/check-workflows.sh`: current `dev` already includes the edited-event/body-only assertions introduced by PR #55 and integrated through PR #56. Keep the current `dev` version.
- `.github/workflows/ci.yml`: current `dev` already includes the ready/edited triggers and body-only full-check skip behavior. Keep the current `dev` version.
- `.github/scripts/check-pr-body.sh` and the P4-2 task record are PR-only paths and must be carried forward unchanged.

### Integration validation

- Merge commit: `00f01e021fd5f99fccbc7429bbf128b5b507f5ba` (first parent current `dev`, second parent original PR #55 branch).
- Exact validation head: `00f01e021fd5f99fccbc7429bbf128b5b507f5ba`.
- CI run [51382307986](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51382307986) passed commit-message validation, PR-body validation, workflow-definition validation, fast checks, full checks, repetition review, patch-applier contract, report uploads and exact-head snapshot upload.
- The late task entry for commit `5f8275efd8e0555dbe6256b3b14bfb510d91559f` passed without amending or rewriting that commit.
- Snapshot manifest confirms repository `Aeomanate/Harness-for-free-ChatGPT`, branch `task/problem-impact-pr-description-validation-20261222`, and commit `00f01e021fd5f99fccbc7429bbf128b5b507f5ba`.

## Follow-up — restore body-edit validation triggers

**User request:** “After a lot of work, mistakes or stucks, suggest what should change in rules or workflows to complete tasks faster and eliminate mistakes.”

**Observed defect:** PR #55's body-edit trigger changes were not preserved during the integration merge. Current `.github/workflows/ci.yml` still listens to initial/open/synchronize/reopen events instead of `ready_for_review` and `edited`. Updating PR #54's body therefore did not produce a fresh hosted body check; the last check validated an earlier body snapshot.

### Acceptance criteria

- Run PR format checks when a PR becomes ready and when its body/title/base is edited; do not run them on initial PR open or synchronize events.
- Run full repository checks on ready events and non-body-only edits.
- For body-only edits, run PR-body and development-release-table validation while treating the intentionally skipped full-check step as success.
- Keep push-triggered fast checks and exact-head validation intact.
- Add workflow-definition assertions and a regression test for the body-only event path.
- No manual workflow dispatch, no direct writes to `dev`/ `main`, and no history rewriting.

### Ordered subtasks

- [x] Enable body-only PR edit validation | Restore `ready_for_review` and `edited` triggers.
- [x] Run the development release-table checker on body edits | Validate PR #54's release inventory after table changes.
- [x] Skip full repository checks only for body-only edits | Preserve full checks for title/base changes and ready events.
- [x] Strengthen workflow contract tests | Assert the exact trigger and condition behavior.
- [x] Validate PR #54 with the corrected workflow | PR #54's release-table/body gate and exact-head full CI passed before stable promotion.
- [x] Review and merge the workflow fix | PR #90 merged to `dev` after exact-head full CI passed.

## Follow-up — restore PR #56 integration content

**Observed integration mistake:** While resolving PR #55, the merge tree was based on the earlier `da8dc98` tree instead of the actual first-parent `dev` tree `d770bb1`. The resulting merge commit `583f62d` therefore removed PR #56's release checker, version workflow, current-base filtering and related documentation even though PR #56 had already merged. This was an assistant-created merge-tree error; no authored history was rewritten.

### Acceptance criteria

- Restore every PR #56 file and subsequent current-base-filtering change from the verified PR #56 merge head `801347f`.
- Preserve PR #55's body validator and Problem/Impact task rules.
- Restore the body-only PR edit trigger and full-check skip behavior.
- Ensure workflow contract checks assert the release checker, current-base commit filtering, and body-edit validation.
- Add a regression check that preserves target-side paths and contents unless the feature explicitly changes the same paths.
- Validate both internal feature-branch merge commits and GitHub's synthetic PR merge tree against the current target ref.
- Run exact-head CI and verify the snapshot before merging to `dev`.

### Ordered subtasks

- [x] Restore PR #56 release tooling after stale merge-tree loss | Restore the verified PR #56 file set and current-base changes.
- [x] Restore PR #56 integration content | Restore the complete release/version workflow set from the verified merged PR tree.
- [x] Restore PR body edit triggers | Validate body and release-table changes without running full checks for body-only edits.
- [x] Add stale merge-tree protection | Detect unintended deletion of paths from the current base tree.
- [x] Resolve merge parent using current base ref | Detect the target-side parent regardless of merge-parent order.
- [x] Detect stale target-side file overwrites | Reject merge trees that discard unmodified base-side content.
- [x] Validate GitHub's synthetic PR merge tree | Check the proposed merge result rather than only the feature head.
- [x] Skip unrelated internal merges on dev promotion | Validate the synthetic main merge without treating dev merges as main merges.
- [x] Add workflow-improvement retrospective rule | Suggest automation and policy changes after repeated work, mistakes or blockers.
- [x] Accept late task rows for subjectless commits | Infer ownership only when one exact task item was appended after the commit.
- [x] Align agent and review guidance with late repair | Remove conflicting per-SHA-only wording.
- [x] Allow exact-SHA mappings for legacy long task labels | Preserve existing overlength labels without rewriting their commits.
- [x] Validate restored release/version workflows | Run the release-table and version lifecycle tests.
- [x] Run exact-head CI and review | Require all checks and the snapshot to pass.
- [x] Merge the restoration PR to `dev` | PR #91 merged to `dev` after exact-head full CI passed.

### Separate workflow improvement backlog

- [ ] Add a safe PR-branch integration helper that fetches the current target ref, performs a normal no-ff merge, resolves conflicts in a working tree, and verifies the resulting tree still contains the current base tree. It must reject a stale base tree instead of allowing an API-created merge commit to silently drop unrelated files.

### Restoration implementation evidence

- Restored `.github/workflows/ci.yml` and `.github/scripts/check-workflows.sh` from verified PR #56 head `801347f87d93856b4cabb1be944d81d037448771`, retaining PR #55's Problem/Impact validator and task record.
- Re-enabled `ready_for_review` and `edited` PR triggers, body-only full-check skipping, current-base commit filtering and development release-table validation on promotion-body edits.
- Added `check_merge_tree_preserves_base.sh`: it identifies the target-side parent by ancestry against the current base ref, then rejects target-side path or content changes unless the feature side explicitly changed those paths. Its four self-test scenarios cover feature-first and base-first parent order, stale deletion/overwrite, intentional feature deletion, and non-merge commits.
- CI validates both merge commits already present in the feature branch and GitHub's synthetic `refs/pull/<number>/merge` tree. It fetches the current target branch and proposed merge ref together, then checks the proposed integration tree before readiness.
- The task checker accepts one uniquely appended task/subtask pair for a subjectless commit with a warning; exact-SHA mapping is required only when ownership is ambiguous. Regression tests cover unique late repair, ambiguous repair, wrong SHA, duplicate mappings, and legacy long labels.
- Aligned `AGENTS.md` and `.ai/workflows/PR_REVIEW.md` with the append-only repair rule. The existing `record_task_mapping.sh` remains the explicit fallback; no parallel mapping script was needed.

- Used `record_task_mapping.sh` to append exact-SHA mappings for commits `0402b89f9173b1e5925fafe4b0a1ba0b7ed4676a` and `5d3d01817de3d68704624723461df49cbc615272`. The checker now permits their legacy nine-word label only when exactly one matching mapping exists.
- Added commit-checker self-tests for a mapped overlength legacy label and rejection of the same label without its exact SHA mapping.

### Fast validation evidence

- Exact validated head: `44c7ef20b3e3fe829bf8e7319d22da366d2830b5`.
- CI run [51387727959](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51387727959) passed commit-message validation, PR-body validation, workflow-definition checks, fast repository checks, repetition review, patch-applier contract and exact-head snapshot upload. Full checks were correctly skipped while the PR was draft.
- Version validation run [51387727973](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51387727973) passed.
- Snapshot manifest confirms repository `Aeomanate/Harness-for-free-ChatGPT`, branch `task/pr-body-edit-trigger-repair-20261223`, and the exact head above.

### Final exact-head validation

- Exact validated head: `5f5609bc2cc84b75deb408f5ad045f7a957498e3`.
- CI run [51394754990](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51394754990) passed commit-message validation for 49 authored commits, PR-body validation, workflow-definition validation, fast repository checks, repetition review, full repository checks, patch-applier contract and exact-head snapshot publication.
- The proposed GitHub merge ref was checked against the current `dev` target; no target-side paths or contents were dropped or overwritten.
- Version validation run [51394755021](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51394755021) passed.
- Snapshot artifact: `repo-snapshot-5f5609bc2cc84b75deb408f5ad045f7a957498e3` (workflow artifact ID `17689380781`).

### Promotion-specific merge validation

- PR #91 exposes the associated PR head ref to CI. The internal branch-head merge scan is skipped only for head `dev` / base `main`; the synthetic GitHub PR merge ref remains mandatory and is checked against the current main target.
- The workflow contract now asserts both the PR head-ref input and the promotion-only skip condition. Ordinary feature PRs continue checking internal branch merges and the proposed synthetic merge.
- PR #91 fast checks passed in [run 51396297366](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51396297366). Exact-head full repository checks and patch-applier contract passed in [run 51396459074](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51396459074); the PR body was corrected and its body-only check passed in [run 51396731214](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51396731214).


## Readiness review closure (2026-12-28)

- The current Harness open-PR inventory is empty; the current ChatGPT-Resume-Builder open-PR inventory is also empty.
- PR #55 merged the body validator to `dev`; PR #90 restored the CI triggers and merge-tree guard; PR #91 fixed the promotion-specific merge-tree validation. Their exact-head full CI runs #51382307986, #51395136311 and #51396980487 passed.
- PR #54's corrected release-table/body validation and exact-head full CI passed in run #51397286838 before the owner-approved stable promotion.
- This closes the PR-readiness review only. The separate safe PR-branch integration helper remains an explicit uncompleted workflow-improvement backlog item.
