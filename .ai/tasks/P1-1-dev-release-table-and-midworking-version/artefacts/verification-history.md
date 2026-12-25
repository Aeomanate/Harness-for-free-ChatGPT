# Dev release table and mid-working version

## Original request

Require every PR merged directly into Harness `dev` since the latest `main` → `dev` synchronization to appear in the development promotion PR's header table, with its exact PR number and a short description. Validate that table against merged PR metadata and source PR bodies. Run the relevant checks on branch pushes and when a PR becomes ready for review, not on initial PR opening. Ensure each merge to `dev` publishes a new mid-working version.

## Severity

Substantial

## Priority

P1 — Release completeness and traceability are required before a development batch can be promoted to stable.

## Context and constraints

- Harness uses `main <- dev <- feature/*` with merge commits on both long-lived branches.
- The latest release-window boundary is the most recent reachable PR merged from `main` into `dev`.
- Only PRs whose base is `dev` count as direct development integrations. A PR merged into a stacked feature branch is represented by the final PR that merges that branch into `dev`.
- Preserve the existing merge-derived version model: every counted feature merge into `dev` produces `1.M.D-dev`; main-to-dev synchronization resets `D` without creating a version; direct commits do not advance `D`.
- Do not add a second version publisher or move stable publication away from the existing main-only release boundary.
- Initial PR opening is intentionally not a validation trigger. Branch pushes and `ready_for_review` are the validation events.
- Keep the implementation in Harness; do not impose this release-table policy on consuming repositories.

## Acceptance criteria

- A `dev` → `main` promotion PR places a `### Changes included in this development release` table at the start of `## Original task`, before the severity table, using exact `PR` and `Change` columns.
- The table parser accepts both the current legacy three-section body and the canonical five-section body (`Problem`, `Impact`, `Original task`, `Execution / implementation`, `Handoff`) while keeping the release table first within `Original task`.
- The table contains every PR merged directly into `dev` after the latest reachable main-to-dev synchronization, in merge order.
- Each row links the exact PR number and provides a short description traceable to the source PR title and `Original task` body.
- The `Change` cell must exactly equal the source PR title after removing only a recognized leading priority marker (`P<0-4> - ` or the historical `[0-4] ` form) and normalizing whitespace. No fuzzy token threshold or paraphrased substitute is accepted; the dev promotion body is the authoritative inventory.
- Missing, extra, duplicate, malformed, stale, untraceable or unreachable PR rows fail validation.
- The promotion body contains exactly one release-table heading and one contiguous PR inventory; additional PR-link rows elsewhere in the body are rejected. Each source `Original task` section contains exactly one severity-table header and exactly one row for each severity.
- While a promotion PR is open, update its inventory immediately before merging the next feature PR into `dev`; the resulting `dev` push validates the prepared table. Do not allow another `dev` push between that body update and its matching feature merge.
- A push to `dev` validates the open promotion PR when one exists; a body edit and `ready_for_review` event validate the promotion PR again. Title-only edits do not rerun the release inventory check.
- Initial PR-open events do not trigger the main CI or version-check workflows; branch pushes and ready events do.
- Main CI also validates PR-body edits without restoring initial `opened`, `synchronize` or `reopened` checks: body-only edits run format gates and skip full repository checks, while title/base edits retain full validation. The version-check workflow remains ready-event-only.
- The version publisher remains triggered by pushes to `dev` and creates a new `1.M.D-dev` tag and GitHub pre-release for each counted feature merge.
- The version lifecycle test and workflow-contract checks cover the triggers and table validation.
- Agentic workflow documentation defines the release-table rule and update procedure.

## Subtasks
- [x] Implement dev release contract | Add the merged-PR table checker, push/ready gates, workflow rules and immediate dev pre-releases.

- [x] Add dev release-table validation | Compare the promotion table with merged PRs, source bodies and dev ancestry.
- [x] Restrict validation events | Run CI and version checks on pushes and ready-for-review only.
- [x] Publish every dev pre-release immediately | Create the `1.M.D-dev` GitHub Release on the same dev push as its immutable tag.
- [x] Document the agentic release contract | Define table ownership, merge window and mid-working version behavior.
- [x] Validate hosted workflow behavior | Confirm push-to-dev and ready-event gates on real runner events.
- [x] Skip internal merge scan for main-to-dev sync | Keep synthetic merge-tree validation while avoiding ambiguous parents in the promoted main merge commit.
- [x] Record hosted push evidence | Record the successful fast CI and version lifecycle run results.
- [x] Update the current development promotion PR | Add the complete header table to the open `dev` → `main` PR.
- [x] Review branch cleanup | Remove only inactive branches through the existing close-event merge-deleter workflow.
- [x] Support five-section promotion body parsing | Keep release-table validation compatible with the Problem/Impact PR-body contract.
- [x] Integrate body-edit validation events | Preserve ready-only review triggers while validating PR body edits cheaply.
- [x] Enforce exact merged-feature descriptions | Require every dev promotion row to match its source PR title exactly.
- [x] Reject hidden or malformed inventory tables | Reject duplicate release-table headings, extra PR-link rows and malformed source severity-table headers.
- [x] Document promotion table merge sequencing | Explain pre-merge table preparation, dev-push enforcement and first-release bootstrap.
- [x] Preserve current promotion-body validator compatibility | Keep the first release PR in the active legacy format until the canonical body validator reaches `dev`.

## Pull-request allocation

- One focused Harness PR targeting `dev` for the release-table checker, CI trigger changes, workflow guidance and regression tests.
- Operational cleanup of stale branches is separate from the implementation PR and does not merge into `main` or `dev`.

## Hosted validation

- Push CI run [51185622794](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51185622794) passed workflow-definition checks, fast repository checks, repetition review, patch-applier contract and exact-head snapshot upload. PR-specific commit/body gates were skipped because the branch push completed before PR #56 was created.
- Version-check run [51185622764](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51185622764) passed the release lifecycle test. The baseline VERSION comparison was skipped because no associated PR existed at that event time.
- The first push event completed after the branch had advanced beyond its event SHA; its PR-specific gates were skipped. The subsequent ready-for-review event validated the current PR head: version workflow [51186102213](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51186102213) and CI [51186102548](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51186102548) both passed.
- The CI job passed the complete Harness adapter (12 executed, 0 skipped, 0 failed), release lifecycle tests, workflow-definition checks, repetition review and patch-applier contract.
- Follow-up push run [51190978098](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51190978098) passed on head `e51f5cdc569774b772ef0f318e250e3bc96b6abf`; version run [51190978118](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51190978118) passed. The stricter description-traceability regression test is included.
- Mock cleanup PRs were merged only into disposable branch `cleanup/sink-20261223`. Merge-deleter run [51187958836](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51187958836) succeeded and deleted its source branch. Final Harness branch inventory contains only `main`, `dev` and the two active task branches for PRs #55 and #56.

## Handoff

- No release PR is merged by this task.
- PR #56 is ready for review. Its ready-event gates passed on the earlier head, and the stricter traceability implementation plus regression test passed the follow-up push gates.


## Follow-up review result (2026-12-23)

- PR #55 introduced the canonical five-section PR body contract. The release-table parser now accepts both the legacy three-section form and the canonical `Problem` / `Impact` / `Original task` form, and source-task extraction is covered for the canonical form.
- Main CI triggers on `ready_for_review` and `edited` only. Body-only edits run commit/body format gates and the promotion-table check where applicable, while skipping full repository checks; title/base edits retain full validation. The version-check workflow remains ready-event-only.
- Exact-head CI [run 51335146995](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51335146995) passed: commit and PR-body gates, workflow definitions, 14 release-table tests, 10 merge-deleter tests, all 12 fast checks, all 12 full checks, repetition review, patch-applier contract, and source snapshot upload.
- Exact-head release lifecycle validation [run 51335147006](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51335147006) passed.
- The remaining integration step is to merge PR #56 before or alongside PR #55; both now carry the same ready/edited event contract and body-only full-check behavior. PR #55 itself remains blocked by the current dev commit checker until PR #89 is integrated.


## Follow-up request (2026-12-23)

**Original request:** Ensure the `dev` branch has a proper check for merged features and that the merged-feature inventory is strictly checked in the `dev` promotion PR body.

**Scope:** Strengthen the existing development release-table checker; do not add a parallel checker or change version publication. Compare the complete direct-merge PR set, exact PR links, merge order and each `Change` cell against the corresponding source PR title. Permit only removal of the current `P<0-4> - ` prefix or historical `[0-4] ` marker and whitespace normalization. Keep source `Original task` validation as an independent completeness gate.

**Acceptance:** A title mismatch, paraphrase, omitted/extra/duplicate PR, wrong link, wrong order, malformed source task record or source merge unreachable from the exact `dev` head fails the check. Run the check on every `dev` push when the promotion PR exists and whenever the promotion PR body is edited or becomes ready for review.


## Strict promotion inventory review (2026-12-23)

- The latest reachable synchronization is PR #42, merged 2026-12-20.
- GitHub's merged-PR list for base `dev` after #42 contains exactly #51, #45, #47, #49 and #52, in that merge order. No other merged direct-to-`dev` PR is present in the release window.
- PR #54's release table was updated to exact normalized source titles: `Protect consumer CI from target-controlled runner access`; `Document standalone patch-applier distribution`; `Add portable PR reviewer role and review workflow`; `Normalize completed task records and active numbering`; `Granular task priorities and folder migration`.
- Each source PR has one row for each of Substantial, Additive and Fixes, and at least one substantive original task. The checker now rejects missing/duplicate severity rows and empty/placeholder task content.
- The exact-title contract strips only current `P<0-4> - ` or historical `[0-4] ` prefixes, then normalizes whitespace. All other title text must match exactly.


## Final strict-inventory validation (2026-12-23)

- Live GitHub history after synchronization PR #42 contains exactly five direct merges to `dev`, in order: #51, #45, #47, #49 and #52. PR #54's body now lists each exact normalized source title in that order.
- The final implementation head `6315bcb1ac3129507111d87f09e258d9ccdc8e0a` passed CI [run 51344428632](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51344428632) and version validation [run 51344428595](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51344428595). CI passed commit/body gates, workflow definitions, all 19 release-table tests, all 10 merge-deleter tests, 12 fast and 12 full adapter checks, repetition review, patch-applier contract and exact-head snapshot upload. The subsequent PR-body-only edit also passed [run 51344643473](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51344643473).
- Commit metadata repair: the assistant-authored commits that used a prohibited placeholder term in their subjects were rebuilt with corrected subjects. Four replacement commits preserve the exact original tree sequence: `c0ba0af34eecb4447dc37adbfc4fe0ad0e28099e`, `42c5bc24a83ce4bf4e84f18e250fcc82766ac1b3`, `44b942aee1f735c5e3bef928401821ce4c3af604` and `36c9ac134474e2b7671970fd07c90674b1d0b295`. No user-authored commit or file content was rewritten.
- Promotion-table operations are documented: prepare the exact row immediately before its matching feature merge to `dev`; do not allow another `dev` push between the body update and that merge. The first activation is the `dev` push after the checker PR lands because the initial promotion PR is based on pre-checker `main`; subsequent promotion PRs also validate body edits and ready events.

## External enforcement configuration

- The existing `MainProtect` ruleset covers the default branch and `dev`, and requires PR merges while prohibiting deletion and non-fast-forward updates. It does not contain a `required_status_checks` rule.
- The CI job reports a failed release-table check when the body is wrong, but the current ruleset does not make that check merge-blocking. The GitHub connection can read rulesets but cannot update them; direct branch-protection reads return 403. No ruleset setting was changed.
- If merge-blocking enforcement is required, a repository administrator must add a dedicated required status context for the development release-table gate to the appropriate protection ruleset. Keep this separate from the checker implementation PR.


## Cross-validator compatibility finding (2026-12-23)

- PR #56's `dev`-base CI uses the currently active three-section PR-body validator. On the first `dev` push after #56 merges, that validator also reads the open promotion PR #54 body. Therefore PR #54 must remain in the active legacy three-section format for this first release; the release-table parser accepts that format and still strictly checks its inventory.
- Do not change PR #56's shared PR-body validator, which is owned by PR #55. Once PR #55's canonical five-section validator reaches `dev`, later promotion PRs must use the canonical format.


- PR #54's body was restored to the active legacy three-section shape (`Original task`, `Execution / implementation`, `Handoff`) so the first `dev` push after PR #56 lands passes the currently deployed body checker. The release-table parser independently enforces the exact merged-feature inventory inside that legacy body.

- Final task/compatibility head `653a585e1865158080499e541bfaeed87a705ccc` passed full CI [run 51345537680](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51345537680) and version validation [run 51345537740](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51345537740). The final PR-body edit passed [run 51345817283](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51345817283). The promotion PR #54 legacy headings and severity rows were checked against the active body validator, and all five release rows were compared to live source PR titles.

## Follow-up — integrate with the updated development branch

**Original request:** “If all review are pass and there are no new issues, then merge to dev and after to main in appropriate order.”

**Observed integration issue:** Harness PR #89 was merged into `dev` first. PR #56 now has a merge conflict against the updated `dev` head. Preserve both PRs' work and keep all existing commits unchanged.

### Acceptance criteria

- Record the exact overlapping files and conflict cause before resolving.
- Preserve the task-first append-only repair policy from the updated `dev` branch and all PR #56 release-table/version changes.
- Integrate the current `dev` head into this PR branch using a normal merge commit; do not rewrite PR #56's authored history.
- Keep the release-table parser, promotion-table contract, workflow triggers and version lifecycle behavior intact.
- Run exact-head commit/body gates, workflow validation, fast/full repository checks, release lifecycle validation and snapshot upload after integration.
- Re-review the complete merged diff and merge PR #56 only if it is clean and all checks pass.

### Ordered subtasks

- [x] Identify overlapping files and exact conflict cause | Compare PR #56 and updated `dev` from their merge base.
- [x] Record a task-first integration plan | Preserve both feature sets and avoid rewriting history.
- [x] Integrate updated `dev` into the PR branch | Use a merge commit with both parent histories.
- [x] Resolve only genuine content conflicts | Retain the task-first rules and PR #56 release behavior.
- [x] Validate exact integration head | Run all required CI and release lifecycle checks.
- [ ] Review and merge PR #56 | Confirm no regressions and merge to `dev`.

### Integration overlap inventory

The merge base is `85670eea8bdb89288a003b57093fe8d2127a9081`. Updated `dev` is `da8dc98f9064676be5b24079e23b3b536547b094`; PR #56 is `1061ed82dda963b41916c317e3addae39477c361`.

The three overlapping paths are:

- `.ai/workflows/TASKS_AND_COMMITS.md`: PR #56 adds the development-promotion inventory contract; updated `dev` adds append-only task reconciliation rules. Both sections must survive.
- `.ai/workflows/WORKFLOW.md`: PR #56 adds development release lifecycle guidance; updated `dev` adds task-first recovery and retrospective guidance. Both sections must survive.
- `.github/scripts/check-workflows.sh`: both branches add independent workflow contract checks. Combine the release-table/version checks with task-first/reconciliation checks; do not take either branch's file wholesale.

All other PR #56 changed files are non-overlapping with the updated `dev` tree and can be carried into the merge tree unchanged.

- [x] Exclude base-reachable commits from PR validation | Resolve the current base ref and validate only commits unique to the feature branch.

Additional acceptance: When the base branch advances and is merged into a feature branch, commits already reachable from the current base must not be revalidated as authored commits in that feature PR. Keep feature-only commits fully validated; do not rewrite either branch's history.

- [x] Pass current base ref in reusable consumer CI | Keep consumer PR validation consistent with Harness PR validation.

- [x] Integrate updated development branch | Merge current dev as the first parent and preserve the PR branch as second parent.

### Integration validation

- Merge commit: `8be01ba722abae7af945510d044f5449cc209ac4` (first parent updated `dev`, second parent original PR branch).
- Exact validation head: `293bcac55b0b0d07aa644ffe767571cfecc50424`.
- CI run [51380502135](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51380502135) passed commit-message validation, PR-body validation, workflow-definition validation, fast checks, full checks, repetition review, patch-applier contract, report uploads and exact-head snapshot upload.
- Snapshot manifest confirms repository `Aeomanate/Harness-for-free-ChatGPT`, branch `task/dev-release-table-and-midworking-version-20261223`, and commit `293bcac55b0b0d07aa644ffe767571cfecc50424`.

### Main-to-dev sync validation

- PR #94 skips the internal branch-head merge scan only for the two cross-branch release operations: dev-to-main promotion and main-to-dev synchronization. The synthetic GitHub proposed-merge tree check remains mandatory.
- Workflow contract assertions cover both directions; ordinary feature PRs retain the internal merge check.
- Exact-head full CI and patch-applier contract passed in [run 51399573046](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51399573046). The release lifecycle and immutable VERSION check passed in [run 51399573327](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51399573327).


## Follow-up — block development merges until stable synchronization

**Original request:** After a stable dev-to-main promotion, prevent additional feature PRs from merging into dev until the corresponding main-to-dev synchronization has completed. This avoids publishing a transient development version from the prior release window.

**Acceptance criteria:**
- A skipped synchronization gate is neutral for non-dev PRs and push events; only feature PRs targeting `dev` require a successful gate.
- When stable promotion advances `main`, already-ready feature PRs targeting `dev` are automatically returned to draft until main-to-dev synchronization completes; the exact current-main synchronization PR remains ready.
- The main-to-dev exemption is granted only when the PR head SHA equals the freshly fetched current `main` head; a fork or stale branch merely named `main` is not exempt.
- Feature PRs targeting `dev` fail a dedicated CI gate while the current `main` head is not an ancestor of the current `dev` head.
- The gate explicitly exempts the main-to-dev synchronization PR (`head=main`, `base=dev`) and dev-to-main promotion PRs.
- The check uses the current remote branch refs, not stale PR base metadata, and fails closed when refs cannot be resolved.
- GitHub's synthetic proposed merge-tree validation remains enabled; this gate does not replace it.
- Add a reusable shell checker with self-tests for synchronized, unsynchronized, sync-PR-exempt and promotion-PR-exempt cases.
- Run the gate in CI for PRs targeting dev, report it in the final validation result, and cover its wiring in workflow contract checks.
- Document the operational rule and recovery sequence: merge main-to-dev sync first, then allow feature merges.
- Do not change version numbering/publication behavior or consumer repository policy.

**Ordered subtasks:**
- [x] Treat non-dev sync gate skips as success | Do not fail promotion PR validation when the feature-only gate is correctly skipped.
- [x] Block feature merges until main-to-dev sync | Prevent feature PR merges during the stable-promotion synchronization window.
- [x] Verify synchronization PR identity | Exempt only the exact current main head, not a fork or stale branch merely named main.
- [x] Pause ready feature PRs on stable promotion | Return existing dev-targeted feature PRs to draft until main-to-dev sync.
- [x] Record and validate the release-window synchronization invariant | Add shell checker and deterministic self-tests.
- [x] Wire the gate into Harness PR CI | Run for feature PRs targeting dev and preserve cross-branch exceptions.
- [x] Add workflow contract coverage | Assert the gate and exceptions are wired in the CI entrypoint.
- [x] Document the release-window merge order | Require synchronization before the next dev feature merge.
- [x] Run fast/full CI and version lifecycle checks | Validate the exact PR head and inspect snapshot/report.
- [ ] Review and merge to dev | Merge only after all checks and review pass.

**Failure prevention:** A stable promotion advances main before the corresponding synchronization PR is merged. Feature PRs must be held during this interval; the synchronization PR itself must remain mergeable so it can restore the invariant.


### Implementation review — synchronization gate

- Promotion validation exposed that a correctly skipped dev-only gate was treated as a failure on a dev-to-main PR. Scoped the final outcome to associated PRs whose base is `dev`; non-dev PRs and pushes now treat the skipped gate as neutral.
- Added a workflow contract assertion for the scoped outcome. Exact-head full CI [51406898931](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51406898931) and version lifecycle validation [51406898900](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51406898900) passed.

- Added `check_dev_sync_complete.sh`: feature PRs targeting `dev` require the current `main` head to be reachable from current `dev`; unresolved refs fail closed.
- Explicitly exempted `main` → `dev` synchronization and `dev` → `main` promotion PRs.
- Wired the gate into the existing PR CI entrypoint and included its outcome in the final validation result.
- Added deterministic self-tests for synchronized, unsynchronized, exempt synchronization/promotion, and post-sync states.
- Added workflow-contract assertions and documented the merge-order invariant.
- Added `pause-dev-feature-prs.js` to the stable publisher: main pushes compare current main/dev ancestry and return all ready feature PRs targeting dev to draft, while preserving only the exact current-main sync PR. The stable promotion publisher runs this even if release publication fails.
- Added helper tests for synchronized, behind, diverged, exact-sync exemption, fork/stale main-named PR, existing draft and unknown comparison status.
- Exact-head CI [51405271798](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51405271798) and version lifecycle validation [51405271752](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51405271752) passed after adding the stable-promotion auto-draft safeguard.
- Exact-head push CI [51403826570](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51403826570) passed fast checks, synchronization gate, workflow contract/self-tests, patch-applier contract, repetition review and source snapshot upload.
- Exact-head ready-for-review CI [51404121301](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51404121301) passed commit/body gates, workflow definitions, full adapter checks, patch-applier contract and final validation aggregation. Version lifecycle validation [51404121316](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51404121316) passed.


## Follow-up request — allow editorial release summaries (2026-12-25)

**Original request:**

> Consumer release-table checker - must be only pr # check that was merged. Description might be a pr summary.

### Scope and constraints

- Apply this to the development-promotion release table as well as the consumer release table: a row's PR number/link and membership in the exact merged release window are the validation contract.
- A `Change` cell may be a concise editorial summary of the source PR; it must not be forced to equal the source PR title.
- Do not inspect source PR bodies or their Original task severity tables as a condition for accepting the release-table row. Task/commit validation remains owned by its own PR checks.
- Preserve exact release-window membership, merge order, direct-to-dev base, ancestry, duplicate detection and exact repository PR links.
- Keep the description non-empty and bounded so the table remains readable; reject obvious placeholders, but do not infer correctness from title matching.

### Acceptance criteria

- The development release-table checker accepts a non-placeholder summary that differs from the source PR title.
- It still rejects missing, extra, duplicate, malformed, unreachable or non-merged PR rows and wrong repository links.
- It does not require the source PR body to contain a particular task heading or severity table.
- Regression tests cover arbitrary concise summaries and preserve all merged-set/ancestry checks.
- Workflow triggers and version publication behavior remain unchanged.

### Ordered subtasks

- [ ] Record editorial-summary follow-up | Capture the exact request and updated validation boundary.
- [ ] Remove source-title equality enforcement | Accept a concise editorial summary in each valid merged-PR row.
- [ ] Remove duplicate source-body validation | Keep task/commit checks independent from release-table membership.
- [ ] Add focused regression tests | Verify summary freedom and retained merged-set safeguards.
- [ ] Validate Harness workflows and CI | Run fast/full checks and version lifecycle validation on the exact PR head.


### Clarification — description validation boundary

The description column is editorial, not a second PR identity check. The checker may require a syntactically present, non-empty cell within the table's display-length limit, but it must not reject a row based on wording, word count, placeholder vocabulary, title similarity, source PR body structure or source task-table contents. The only semantic validation is whether the linked PR number belongs to the exact merged release window and appears once in merge order.
