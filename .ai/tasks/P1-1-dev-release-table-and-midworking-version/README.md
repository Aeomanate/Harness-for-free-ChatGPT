# Dev release table and mid-working version

## Original request

Require every PR merged directly into Harness `dev` since the latest `main` → `dev` synchronization to appear in the development promotion PR's header table, with its exact PR number and a short description. Validate the table against merged PR metadata and source PR bodies. Run checks on branch pushes and when a PR becomes ready for review, not on initial PR opening. Ensure each merge to `dev` publishes a new mid-working version.

## Follow-up request (2026-12-25)

> Consumer release-table checker - must be only pr # check that was merged. Description might be a pr summary.

This clarification supersedes the earlier requirement to match source PR titles or inspect source PR bodies for release-table rows.

## Severity

Substantial

## Priority

P1 — Release completeness and traceability are required before a development batch can be promoted to stable.

## Context and constraints

- Harness uses `main <- dev <- feature/*` with merge commits on both long-lived branches.
- The latest release-window boundary is the most recent reachable PR merged from `main` into `dev`.
- Only PRs whose base is `dev` count as direct development integrations. A PR merged into a stacked feature branch is represented by the final PR that merges that branch into `dev`.
- Preserve the merge-derived version model: each counted feature merge into `dev` produces `1.M.D-dev`; main-to-dev synchronization resets `D` without creating a development release; direct commits do not advance `D`.
- Keep the existing main-only stable publication boundary and current push/ready/body-edit validation events.
- The release-window synchronization gate is owned by the P0 consumer-CI task; do not duplicate that implementation here.

## Acceptance criteria

- A `dev` → `main` promotion PR places a `### Changes included in this development release` table at the start of `## Original task`, before its severity table, using exact `PR` and `Change` columns.
- The table contains exactly every PR merged directly into `dev` after the latest reachable main-to-dev synchronization, in merge order. Each PR number links to the exact Harness repository PR.
- Reject missing, extra, duplicate, malformed, stale, non-merged, wrong-base, wrong-order or unreachable PR rows.
- The `Change` cell is editorial: require only a syntactically present, non-empty value within the display limit of 120 characters. Do not validate wording, word count, placeholder vocabulary, similarity to the source title, source PR body structure, source `Original task` content or source severity tables.
- The development release-table checker must use merged-PR metadata for identity and release-window membership; it must not fetch or inspect source PR titles or bodies.
- The promotion PR's own body structure and its own severity table remain validated independently.
- The consumer release-table checker validates the linked PR number's repository membership and merged status only; its description is editorial. The existing consumer checker and tests already meet this contract, so no consumer-code change is required.
- Keep the current event contract: no validation on initial PR opening; validate on branch pushes, `ready_for_review` and applicable promotion-body edits.
- Keep the existing `1.M.D-dev` publisher and main-only stable release behavior unchanged.

## Subtasks

- [x] Implement dev release contract | Add the merged-PR table checker, push/ready gates, workflow rules and immediate dev pre-releases.
- [x] Add dev release-table validation | Compare the promotion table with merged PR metadata and dev ancestry.
- [x] Restrict validation events | Run CI and version checks on pushes and ready-for-review only.
- [x] Publish every dev pre-release immediately | Create the `1.M.D-dev` GitHub Release on the same dev push as its immutable tag.
- [x] Document the agentic release contract | Define table ownership, merge window and mid-working version behavior.
- [x] Validate hosted workflow behavior | Confirm push-to-dev and ready-event gates on real runner events.
- [x] Skip internal merge scan for main-to-dev sync | Keep synthetic merge-tree validation while avoiding ambiguous parents in the promoted main merge commit.
- [x] Record hosted push evidence | Historical run details are preserved in [verification history](artefacts/verification-history.md).
- [x] Update the current development promotion PR | Add the complete header table to the development promotion PR.
- [x] Review branch cleanup | Remove only inactive branches through the existing close-event merge-deleter workflow.
- [x] Support five-section promotion body parsing | Keep release-table validation compatible with the Problem/Impact PR-body contract.
- [x] Integrate body-edit validation events | Preserve ready-only review triggers while validating promotion PR body edits.
- [x] Enforce exact merged-feature descriptions | Historical behavior; superseded by the 2026-12-25 clarification.
- [x] Reject hidden or malformed inventory tables | Reject duplicate release-table headings, extra PR-link rows and malformed promotion-table structure.
- [x] Document promotion table merge sequencing | Explain pre-merge table preparation, dev-push enforcement and first-release bootstrap.
- [x] Preserve current promotion-body validator compatibility | Keep the first release PR in the active legacy format until the canonical body validator reaches `dev`.
- [x] Identify overlapping files and exact conflict cause | Compare the original release-table branch with the updated `dev` branch.
- [x] Record a task-first integration plan | Preserve both feature sets without rewriting authored history.
- [x] Integrate updated dev into the PR branch | Use a merge commit with both parent histories.
- [x] Resolve only genuine content conflicts | Retain task-first rules and release/version behavior.
- [x] Validate exact integration head | Run commit/body gates, workflow checks, repository checks and version validation.
- [x] Review and merge PR #56 | The original release-table implementation is in `dev`.
- [x] Exclude base-reachable commits from PR validation | Do not revalidate target-owned commits as feature-authored work.
- [x] Pass current base ref in reusable consumer CI | Keep consumer PR validation consistent with Harness validation.
- [x] Integrate updated development branch | Preserve the current development branch as the merge base.
- [x] Treat non-dev sync gate skips as success | Do not fail promotion PRs or pushes when the feature-only gate is correctly skipped.
- [x] Block feature merges until main-to-dev sync | Prevent feature PR merges during the stable-promotion synchronization window.
- [x] Verify synchronization PR identity | Exempt only the exact current main head, not a fork or stale branch merely named main.
- [x] Pause ready feature PRs on stable promotion | Historical implementation; the P0 follow-up owns the replacement check-based behavior.
- [x] Record and validate the release-window synchronization invariant | Add shell checker and deterministic self-tests.
- [x] Wire the gate into Harness PR CI | Run for feature PRs targeting `dev` and preserve cross-branch exceptions.
- [x] Add workflow contract coverage | Assert the gate and exceptions are wired in the CI entrypoint.
- [x] Document the release-window merge order | Require synchronization before the next dev feature merge.
- [x] Run fast/full CI and version lifecycle checks | Validate the exact PR head and inspect snapshot/report.
- [x] Review and merge to dev | The synchronization-gate follow-up is in `dev`.
- [x] Confirm consumer release tables use PR membership only | The consumer checker validates merged PR identity and its tests accept editorial summaries.
- [x] Record editorial-summary follow-up | Preserve the exact user clarification and revised validation boundary.
- [x] Clarify summary validation boundary | Keep descriptions editorial and validate only merged PR identity.
- [x] Remove source-title equality enforcement | Accept concise editorial summaries that differ from source PR titles.
- [x] Remove duplicate source-body validation | Keep task/commit validation independent from release-table membership.
- [x] Allow arbitrary bounded summaries | Remove word-count and placeholder-vocabulary restrictions; keep only non-empty and 120-character limits.
- [x] Add focused regression tests | Verify editorial summaries and retain exact merged-set safeguards.
- [x] Validate Harness workflows and CI | Run fast/full checks and version lifecycle validation on the exact PR head.
- [x] Capture repetition review finding | Record that the verification artefact duplicated the task README.
- [x] Replace duplicated verification content | Keep only PR/run references, exact results and the local full-adapter review evidence.
- [x] Recheck the top repetition clusters | Confirm the task README and verification artefact no longer duplicate their checklist content.

## Pull-request allocation

- Original implementation: PR #56.
- Release-window synchronization follow-up: PR #94.
- Editorial-summary follow-up: PR #115, merged to `dev`.
- Exact consumer synchronization exemption: PR #107, merged to `dev`.
- The existing consumer checker already conforms; this follow-up changes the Harness development-promotion checker only.

## Verification summary

- PRs #56, #94, #115 and #107 are merged into `dev`; hosted-run results and the exact development snapshot review are in [verification history](artefacts/verification-history.md).
- The consumer and Harness development release-table checkers validate merged PR identity and release-window membership only; descriptions are editorial and source PR titles/bodies are not inspected.
- Exact-head push CI and Harness version validation passed for PRs #115 and #107. The full standard adapter passed 16/16 checks on exact dev snapshot `12d912a81142f87829ac80e905ec7b3c046a5dc7`.
- The latest dev merge passed CI, Harness release publication and version validation.
- Full-repository repetition review on the exact follow-up snapshot scanned 120 files and 66 Markdown files; no identical file contents were found. The former duplicated task checklist no longer appears in the top clusters; remaining clusters are historical evidence or repeated policy safeguards in distinct contexts.

## Follow-up request — remove duplicated verification content (2026-12-25)

The full-repository repetition review found that `artefacts/verification-history.md` is a copy of this task README. It duplicates the complete task scope and subtask checklist instead of preserving hosted-run evidence. Keep this README as the sole owner of scope/progress and make the artefact evidence-only.


## Original request

Require every PR merged directly into Harness `dev` since the latest `main` → `dev` synchronization to appear in the development promotion PR's header table, with its exact PR number and a short description. Validate the table against merged PR metadata and source PR bodies. Run checks on branch pushes and when a PR becomes ready for review, not on initial PR opening. Ensure each merge to `dev` publishes a new mid-working version.

## Follow-up request (2026-12-25)

> Consumer release-table checker - must be only pr # check that was merged. Description might be a pr summary.

This clarification supersedes the earlier requirement to match source PR titles or inspect source PR bodies for release-table rows.

## Severity

Substantial

## Priority

P1 — Release completeness and traceability are required before a development batch can be promoted to stable.

## Context and constraints

- Harness uses `main <- dev <- feature/*` with merge commits on both long-lived branches.
- The latest release-window boundary is the most recent reachable PR merged from `main` into `dev`.
- Only PRs whose base is `dev` count as direct development integrations. A PR merged into a stacked feature branch is represented by the final PR that merges that branch into `dev`.
- Preserve the merge-derived version model: each counted feature merge into `dev` produces `1.M.D-dev`; main-to-dev synchronization resets `D` without creating a development release; direct commits do not advance `D`.
- Keep the existing main-only stable publication boundary and current push/ready/body-edit validation events.
- The release-window synchronization gate is owned by the P0 consumer-CI task; do not duplicate that implementation here.

## Acceptance criteria

- A `dev` → `main` promotion PR places a `### Changes included in this development release` table at the start of `## Original task`, before its severity table, using exact `PR` and `Change` columns.
- The table contains exactly every PR merged directly into `dev` after the latest reachable main-to-dev synchronization, in merge order. Each PR number links to the exact Harness repository PR.
- Reject missing, extra, duplicate, malformed, stale, non-merged, wrong-base, wrong-order or unreachable PR rows.
- The `Change` cell is editorial: require only a syntactically present, non-empty value within the display limit of 120 characters. Do not validate wording, word count, placeholder vocabulary, similarity to the source title, source PR body structure, source `Original task` content or source severity tables.
- The development release-table checker must use merged-PR metadata for identity and release-window membership; it must not fetch or inspect source PR titles or bodies.
- The promotion PR's own body structure and its own severity table remain validated independently.
- The consumer release-table checker validates the linked PR number's repository membership and merged status only; its description is editorial. The existing consumer checker and tests already meet this contract, so no consumer-code change is required.
- Keep the current event contract: no validation on initial PR opening; validate on branch pushes, `ready_for_review` and applicable promotion-body edits.
- Keep the existing `1.M.D-dev` publisher and main-only stable release behavior unchanged.

## Subtasks

- [x] Implement dev release contract | Add the merged-PR table checker, push/ready gates, workflow rules and immediate dev pre-releases.
- [x] Add dev release-table validation | Compare the promotion table with merged PR metadata and dev ancestry.
- [x] Restrict validation events | Run CI and version checks on pushes and ready-for-review only.
- [x] Publish every dev pre-release immediately | Create the `1.M.D-dev` GitHub Release on the same dev push as its immutable tag.
- [x] Document the agentic release contract | Define table ownership, merge window and mid-working version behavior.
- [x] Validate hosted workflow behavior | Confirm push-to-dev and ready-event gates on real runner events.
- [x] Skip internal merge scan for main-to-dev sync | Keep synthetic merge-tree validation while avoiding ambiguous parents in the promoted main merge commit.
- [x] Record hosted push evidence | Historical run details are preserved in [verification history](artefacts/verification-history.md).
- [x] Update the current development promotion PR | Add the complete header table to the development promotion PR.
- [x] Review branch cleanup | Remove only inactive branches through the existing close-event merge-deleter workflow.
- [x] Support five-section promotion body parsing | Keep release-table validation compatible with the Problem/Impact PR-body contract.
- [x] Integrate body-edit validation events | Preserve ready-only review triggers while validating promotion PR body edits.
- [x] Enforce exact merged-feature descriptions | Historical behavior; superseded by the 2026-12-25 clarification.
- [x] Reject hidden or malformed inventory tables | Reject duplicate release-table headings, extra PR-link rows and malformed promotion-table structure.
- [x] Document promotion table merge sequencing | Explain pre-merge table preparation, dev-push enforcement and first-release bootstrap.
- [x] Preserve current promotion-body validator compatibility | Keep the first release PR in the active legacy format until the canonical body validator reaches `dev`.
- [x] Identify overlapping files and exact conflict cause | Compare the original release-table branch with the updated `dev` branch.
- [x] Record a task-first integration plan | Preserve both feature sets without rewriting authored history.
- [x] Integrate updated dev into the PR branch | Use a merge commit with both parent histories.
- [x] Resolve only genuine content conflicts | Retain task-first rules and release/version behavior.
- [x] Validate exact integration head | Run commit/body gates, workflow checks, repository checks and version validation.
- [x] Review and merge PR #56 | The original release-table implementation is in `dev`.
- [x] Exclude base-reachable commits from PR validation | Do not revalidate target-owned commits as feature-authored work.
- [x] Pass current base ref in reusable consumer CI | Keep consumer PR validation consistent with Harness validation.
- [x] Integrate updated development branch | Preserve the current development branch as the merge base.
- [x] Treat non-dev sync gate skips as success | Do not fail promotion PRs or pushes when the feature-only gate is correctly skipped.
- [x] Block feature merges until main-to-dev sync | Prevent feature PR merges during the stable-promotion synchronization window.
- [x] Verify synchronization PR identity | Exempt only the exact current main head, not a fork or stale branch merely named main.
- [x] Pause ready feature PRs on stable promotion | Historical implementation; the P0 follow-up owns the replacement check-based behavior.
- [x] Record and validate the release-window synchronization invariant | Add shell checker and deterministic self-tests.
- [x] Wire the gate into Harness PR CI | Run for feature PRs targeting `dev` and preserve cross-branch exceptions.
- [x] Add workflow contract coverage | Assert the gate and exceptions are wired in the CI entrypoint.
- [x] Document the release-window merge order | Require synchronization before the next dev feature merge.
- [x] Run fast/full CI and version lifecycle checks | Validate the exact PR head and inspect snapshot/report.
- [x] Review and merge to dev | The synchronization-gate follow-up is in `dev`.
- [x] Confirm consumer release tables use PR membership only | The consumer checker validates merged PR identity and its tests accept editorial summaries.
- [x] Record editorial-summary follow-up | Preserve the exact user clarification and revised validation boundary.
- [x] Clarify summary validation boundary | Keep descriptions editorial and validate only merged PR identity.
- [x] Remove source-title equality enforcement | Accept concise editorial summaries that differ from source PR titles.
- [x] Remove duplicate source-body validation | Keep task/commit validation independent from release-table membership.
- [x] Allow arbitrary bounded summaries | Remove word-count and placeholder-vocabulary restrictions; keep only non-empty and 120-character limits.
- [x] Add focused regression tests | Verify editorial summaries and retain exact merged-set safeguards.
- [x] Validate Harness workflows and CI | Run fast/full checks and version lifecycle validation on the exact PR head.
- [x] Capture repetition review finding | Record that the verification artefact duplicated the task README.
- [x] Replace duplicated verification content | Keep only PR/run references, exact results and the local full-adapter review evidence.
- [x] Recheck the top repetition clusters | Confirm the task README and verification artefact no longer duplicate their checklist content.

## Pull-request allocation

- Original implementation: PR #56.
- Release-window synchronization follow-up: PR #94.
- Editorial-summary follow-up: PR #115, merged to `dev`.
- Exact consumer synchronization exemption: PR #107, merged to `dev`.
- The existing consumer checker already conforms; this follow-up changes the Harness development-promotion checker only.

## Verification summary

- PRs #56, #94, #115 and #107 are merged into `dev`; hosted-run results and the exact development snapshot review are in [verification history](artefacts/verification-history.md).
- The consumer and Harness development release-table checkers validate merged PR identity and release-window membership only; descriptions are editorial and source PR titles/bodies are not inspected.
- Exact-head push CI and Harness version validation passed for PRs #115 and #107. The full standard adapter passed 16/16 checks on exact dev snapshot `12d912a81142f87829ac80e905ec7b3c046a5dc7`.
- The latest dev merge passed CI, Harness release publication and version validation.
- Full-repository repetition review on the exact follow-up snapshot scanned 120 files and 66 Markdown files; no identical file contents were found. The former duplicated task checklist no longer appears in the top clusters; remaining clusters are historical evidence or repeated policy safeguards in distinct contexts.

## Follow-up request — remove duplicated verification content (2026-12-25)

The full-repository repetition review found that `artefacts/verification-history.md` is a copy of this task README. It duplicates the complete task scope and subtask checklist instead of preserving hosted-run evidence. Keep this README as the sole owner of scope/progress and make the artefact evidence-only.

### Subtasks

- [x] Capture repetition review finding | Record that the verification artefact duplicates the task README and creates avoidable repetition clusters.
- [x] Replace duplicated verification content | Keep only PR/run references, exact results and the local full-adapter review evidence.
- [x] Recheck the top repetition clusters | Confirm the task README and verification artefact no longer duplicate their checklist content.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| 595ccfb4f0883c71421760c3d8cf9a477fcf74bc | Dev release table and mid-working version | Remove duplicated verification content | This implementation commit replaces the duplicated task README copy with an evidence-only verification artefact. |
