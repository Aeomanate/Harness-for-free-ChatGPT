# Dev release table and mid-working version

## Original request

Require every PR merged directly into Harness `dev` since the latest `main` → `dev` synchronization to appear in the development promotion PR's header table, with its exact PR number and a short description. Validate the table against merged PR metadata and source PR bodies. Run checks on branch pushes and when a PR becomes ready for review, not on initial PR opening. Ensure each merge to `dev` publishes a new mid-working version.

## Follow-up request (2026-12-25)

> Consumer release-table checker - must be only pr # check that was merged. Description might be a pr summary.

This clarification supersedes the earlier requirement to match source PR titles or inspect source PR bodies for release-table rows.

## Severity

Substantial

## Priority

P1 - Release completeness and traceability are required before a development batch can be promoted to stable.

## Context and constraints

- Harness uses `main <- dev <- feature/*` with merge commits on both long-lived branches.
- The latest release-window boundary is the most recent reachable PR merged from `main` into `dev`.
- Only PRs whose base is `dev` count as direct development integrations. A PR merged into a stacked feature branch is represented by the final PR that merges that branch into `dev`.
- Preserve the merge-derived version model: each counted feature merge into `dev` produces `1.M.D-dev`; main-to-dev synchronization removes only PR sources already reachable from main from the outstanding `D` count; unpromoted PRs remain counted, and the sync itself creates no development release; direct commits do not advance `D`.
- Keep the existing main-only stable publication boundary and current push/ready/body-edit validation events.
- The release-window synchronization gate is owned by the P0 consumer-CI task; do not duplicate that implementation here.

## Acceptance criteria

- A `dev` → `main` promotion PR places a `### Changes included in this development release` table at the start of `## Original task`, before its severity table, using exact `PR` and `Change` columns.
- The table contains exactly every PR merged directly into `dev` after the latest reachable main-to-dev synchronization, in merge order. Each PR number links to the exact Harness repository PR.
- Reject missing, extra, duplicate, malformed, stale, non-merged, wrong-base, wrong-order or unreachable PR rows.
- The `Change` cell is editorial: require only a syntactically present, non-empty value within the display limit of 120 characters. Generated release-description rows add the highest non-empty source-PR severity immediately after the PR number and sort by `Substantial`, `Additive`, `Fixes`, then `Unspecified`, preserving merge order within each severity. Bump the release-note schema marker so v2 descriptions are regenerated during historical backfill. Do not validate wording, word count, placeholder vocabulary, similarity to the source title, source PR body structure, source `Original task` content or source severity tables.
- The development release-table checker must use merged-PR metadata for identity and release-window membership; it must not fetch or inspect source PR titles or bodies.
- The promotion PR's own body structure and its own severity table remain validated independently.
- The consumer release-table checker validates the linked PR number's repository membership and merged status only; its description is editorial. The existing consumer checker and tests already meet this contract, so no consumer-code change is required.
- Keep the current event contract: no validation on initial PR opening; validate on branch pushes, `ready_for_review` and applicable promotion-body edits.
- Keep the existing `1.M.D-dev` publisher and main-only stable release behavior unchanged.

## Follow-up request (2026-12-27)

> Add a severity column immediately after PR# in release notes, and sort the release table by severity.

Interpretation: order severity from highest to lowest using the required task categories: Substantial, Additive, Fixes. Preserve merge order for rows with equal severity.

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
- [x] Align release-table policy owners | Remove the stale exact-title/source-body requirement from the canonical workflow.
- [x] Capture release notes request and acceptance plan | Record the 2026-12-26 request and acceptance criteria.
- [x] Resolve development PR metadata and summaries | Match each development merge to one merged PR and extract Problem/Impact.
- [x] Build stable summaries from promoted dev PRs | Include the exact ordered development batch after the latest sync.
- [x] Preserve notes and reject incomplete metadata | Preserve existing release notes and fail before tag creation on missing metadata.
- [x] Test release note behavior and idempotence | Cover both channels, sync boundaries, reruns and missing metadata.
- [x] Document release summaries and CI contract | Update the root release flow, utility docs and workflow checks.
- [x] Require both release summary sections | Reject source PRs missing either Problem or Impact.
- [x] Escape untrusted summary Markdown | Prevent PR-body Markdown or HTML from injecting release-note content.
- [x] Match stable summaries to included dev PR sources | Require both merge parents to be reachable from the promoted source.
- [x] Replace string-presence workflow assertions | Keep release-note tests behavioral and rely on workflow validation.
- [x] Validate release lifecycle and repository checks | Exact-head full CI passed after the task record refresh (run #52077134633); release lifecycle passed (run #52077134664).
- [x] Create reviewable dev PR | Open draft PR #162 targeting dev.
- [x] Refresh branch from current dev | Maintenance PR #165 merged the exact dev head after PRs #164 and #166; the updated branch is 31 commits ahead and 0 behind dev.

- [x] Add owner-approved stable release ledger | Historical direction superseded by publisher-owned uniqueness; no ledger asset was implemented.
- [x] Audit historical stable release duplicates | Preserve the duplicate audit as input to the corrected publisher backfill.
- [x] Clarify candidate readiness and severity inventory | Preserve owner approval for stable publication.
- [x] Replace ledger asset with Git-history uniqueness | Superseded; release membership remains publisher-derived.
- [x] Correct release publisher uniqueness direction | Make release membership and uniqueness the publisher's responsibility.
- [x] Fix backfill diagnosis | Record the v4 marker bypass defect.
- [x] Reconcile marked releases | Regenerate and compare marked release descriptions.
- [x] Reject duplicate PR identities | Fail closed when multiple development merges resolve to one PR number.
- [x] Add regression fixtures for stale v4 descriptions and duplicate PR identities | Cover generator identity collisions.
- [x] Repair stale v4 release descriptions | Cover duplicate rows in an already-v4 historical release.
- [x] Consolidate release uniqueness plan | Remove ledger designs from the active plan.
- [x] Preserve batch test coverage | Keep publisher batch boundaries responsible for dev cardinality.
- [x] Map historical task commits | Preserve exact task references for earlier commits.
- [x] Restore historical task mappings | Restore canonical subtask labels and exact SHA mappings for the existing branch history.

- [x] Fix historical commit validation false positive | Permit ordinary wording while retaining exact placeholder rejection.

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
- PR #131 merged the editorial-summary policy correction; the checker and regression suite confirm PR-identity-only validation.
- Full-repository repetition review on the exact follow-up snapshot scanned 120 files and 66 Markdown files; no identical file contents were found. The former duplicated task checklist no longer appears in the top clusters; remaining clusters are historical evidence or repeated policy safeguards in distinct contexts.

## Follow-up finding - contradictory release-table policy (2026-12-26)

The post-merge review found that `.ai/workflows/WORKFLOW.md` describes editorial release-table summaries and PR-identity-only validation, while `.ai/workflows/TASKS_AND_COMMITS.md` still requires exact normalized source-title equality and inspection of source PR bodies. The owning task's 2026-12-25 clarification explicitly supersedes that earlier behavior. The two canonical workflows must state the same current contract.

Acceptance criteria:

- Both workflow owners require only exact merged PR identity, release-window membership and table structure for release-table validation.
- The `Change` description remains editorial, non-empty and within the documented 120-character display limit.
- Neither workflow requires source-title equality or source PR-body inspection.
- Task/commit traceability and the promotion PR's own body validation remain separate checks.
- Existing checker and regression tests continue to enforce the task-record contract.

## Follow-up request - remove duplicated verification content (2026-12-25)

The full-repository repetition review found that `artefacts/verification-history.md` is a copy of this task README. It duplicates the complete task scope and subtask checklist instead of preserving hosted-run evidence. Keep this README as the sole owner of scope/progress and make the artefact evidence-only.

## Follow-up request - release notes from merged development PRs (2026-12-26)

> Investigate harness repo release flow. I don't see any summary based on merged to dev prs in the releases. And I don't see any summary for merged prs into dev for dev releases. Fix that and create a pr for it.

### Scope and constraints

- Extend the existing dev-release task; do not create a duplicate release-flow task.
- Keep merge-derived immutable tags, version counters, stable/dev channel boundaries, synchronization resets and idempotence unchanged.
- A development pre-release must describe the exact feature PR represented by its first-parent merge.
- A stable release must describe the development PRs included in its promoted source since the latest main-to-dev synchronization, resolved from first-parent development merge history.
- Match each dev merge to its PR by exact merge SHA and derive interim text from that PR's Problem/Impact. The separate promotion checker verifies the complete ordered batch before stable promotion.
- Preserve deterministic ordering, exact repository/PR links and safe Markdown escaping. Do not overwrite an existing release's notes on reruns.

### Acceptance criteria

- Each `1.M.D-dev` tag must identify the single PR merged into dev for that increment.
- Each `1.M.0` tag must list precisely the dev PR batch included in its promotion.
- Main-to-dev synchronization merges do not create a development release or appear as feature changes.
- Existing generated releases receive one idempotent notes-only v2 backfill; immutable tags and release metadata remain unchanged. After backfill, table/legacy notes are preserved, while interim dev notes are refreshed when their authoritative promotion row appears.
- Missing or ambiguous source PR metadata fails publication rather than publishing generic or incomplete notes.
- Regression tests cover normal feature merges, multiple PR stable batches, sync boundaries, missing PR metadata, Markdown-special characters, reruns and protected-branch immutability.
- Update canonical release-flow documentation and utility descriptions.



## Follow-up request - table-driven release notes and historical backfill (2026-12-27)

Release descriptions must be concise PR-by-PR tables with four columns: PR number, short problem case, short change description, and PR author. The problem and change values come from the corresponding row in the dev-to-main promotion inventory; the author is the GitHub PR author. The existing generator incorrectly uses long Problem/Impact paragraphs and omits authors. The existing promotion inventory had only PR/Change columns and now requires a short Problem column; existing promotion PR #167 was updated to the three-column format.

### Acceptance criteria

- Promotion inventory schema is exactly `PR | Problem | Change`; each text field is non-empty and at most 120 characters. The checker validates table structure and exact PR membership/order, not editorial wording.
- Release descriptions render a readable table with `PR | Problem | Change | Author`, preserving merge order and canonical PR links.
- Stable releases use the exact dev promotion table rows for the included merge window; PR authors come from merged PR metadata.
- Development pre-releases use the matching row when a promoted inventory exists. For the current unpromoted development window, generate an interim row from the source PR's concise Problem and implementation summary, then replace it with the authoritative promotion row when that batch is promoted.
- Add a safe, idempotent one-time backfill script that updates existing generated GitHub Release bodies from immutable tags, merged PR metadata and promotion tables. It must preserve tag refs and release metadata, and fail closed on missing/ambiguous PR or row data.
- Backfill every existing dev/stable release with a verifiable PR batch; report any release that cannot be reconstructed instead of inventing data.
- Behavior tests cover row parsing, author attribution, ordering, missing/duplicate rows, interim dev notes, stable windows, Markdown escaping and idempotent backfill.
- Document the release table and historical backfill behavior in the root README and release utility guide.

### Subtasks

- [x] Capture table-driven release request and plan | Record the four-column release contract and historical backfill acceptance criteria.
- [x] Expand dev promotion table to Problem and Change | Keep exact PR inventory and merge order.
- [x] Generate four-column release descriptions | Resolve PR identity and author; use authoritative table rows.
- [x] Implement historical release backfill | Rebuild each existing release from immutable tags and verified PR batches.
- [x] Add behavior-focused tests | Cover both channels, table data, author attribution and safe update behavior.
- [x] Test historical release backfill | Verify notes-only updates, idempotence and fail-closed missing metadata.
- [x] Update release documentation | Explain the source of each displayed field and the backfill command.
- [x] Return stable release notes from builder | Invoke the table-note generator for stable publication and historical backfill.
- [x] Execute historical release backfill | Verify every existing release has a four-column description after the dev publisher runs.
- [x] Validate release fix | Push checks, version lifecycle tests and full repository checks passed on the exact PR head.
- [x] Validate and merge release fix first | Merge only into dev after the final PR review gate passes.


## Verification - release-note implementation

- The isolated release lifecycle simulation passed after modelling separate promotion inventories, verifying the five expected notes-only backfill edits, and checking idempotence.
- Behavior tests cover exact stable-batch matching, modern development-row precedence, duplicate rows, unmatched-batch diagnostics and explicit legacy fallback. Full repository CI passed on implementation head `1776aae`; the latest task-record cleanup is pending exact-head revalidation.
- The attempted stable publication stopped before creating release `1.20.0` or its tag; both were confirmed absent.
- The repaired publisher re-evaluates legacy-marked release bodies so a later authoritative modern row can upgrade them. Existing tag refs remain immutable; backfill edits release descriptions only.

## Follow-up finding - promotion tables must be scoped to their release batch (2026-12-27)

The stable publisher failed after PR #177 because the release-note generator merged every historical promotion table into one global PR-number index. PRs #176 and #177 both contain rows for PRs #168 and #170, but their editorial summaries differ. A historical release must use the promotion table for its own exact development batch; a later promotion must not conflict with or rewrite the earlier batch's source rows.

### Acceptance criteria

- Stable release notes select the single promotion table whose ordered PR-number set exactly matches the stable release's ordered development merge set.
- Historical stable releases select their own matching table even when later promotions repeat some of the same PRs with different editorial summaries.
- Development pre-releases select the earliest modern Problem/Change row containing their PR; use a legacy Change-only row only when no modern row exists. Later modern promotions must upgrade interim or legacy notes without allowing still-later revisions to rewrite the first modern row.
- For an exact stable batch represented by both legacy and modern tables, prefer the modern Problem/Change table; conflicting modern tables (or conflicting legacy-only tables when no modern exists) fail closed.
- Duplicate PR rows inside one promotion table fail closed.
- If historical stable release has only a legacy table, use its change cell and derive the missing problem from source PR metadata only in the explicit legacy-backfill mode.
- A new stable release without an exact authoritative promotion table fails closed.
- Preserve deterministic selection by promotion merge time, exact PR merge order, author attribution, safe Markdown and idempotent notes-only backfill.
- Revisit `source=legacy` release descriptions on later runs; upgrade them when an exact modern promotion row becomes available, while keeping unchanged legacy fallbacks idempotent.

### Subtasks

- [x] Capture promotion-table collision and recovery plan | Record the failure from PR #177 and the per-release table-selection contract.
- [x] Select promotion inventory by exact release batch | Match stable releases to the exact ordered PR set in their own promotion.
- [x] Test release-window-specific promotion selection | Cover historical and current stable batches plus development pre-release selection.
- [x] Correct duplicate-row behavior fixture | Ensure duplicate rows are detected as duplicates, not malformed Markdown.
- [x] Model exact promotion batches in release lifecycle tests | Build distinct authoritative promotion inventories for each stable batch.
- [x] Assert interim dev release backfill | Verify a later promotion refreshes an earlier development pre-release exactly once.
- [x] Correct release-note test assertion escaping | Ensure the diagnostics and legacy-fallback behavior tests assert their actual output.
- [x] Model separate promotion windows in release lifecycle tests | Give each stable batch its own authoritative promotion table and verify historical backfill chooses the matching batch.
- [x] Assert all interim dev releases are backfilled | Verify every interim development release is refreshed once when its authoritative promotion row becomes available.
- [x] Record interim dev backfill coverage | Keep the task checklist aligned with the exact behavior tests and commit labels.
- [x] Diagnose unmatched stable release batches: Show expected and available inventories | Report the expected ordered PR set and available promotion batches when no exact modern batch exists.
- [x] Preserve explicit legacy backfill without exact batch | Keep older releases eligible only under the explicit legacy mode when no exact modern promotion inventory exists.
- [x] Test legacy backfill fallback for unmatched batches | Ensure a later table is not reused for an older stable batch without an exact table.
- [x] Test stable release diagnostics for mismatched batches | Assert expected and available ordered PR sets appear in fail-closed errors.
- [x] Record legacy fallback behavior and tests | Keep the task acceptance and authored commit labels aligned.
- [x] Remove superseded duplicate-PR mapping noise | Drop SHA mappings for unmerged PR #179 commits after consolidating the implementation into PR #181.
- [x] Run exact-head full CI and release lifecycle checks | Validate the generator and backfill against the real merged promotion history.
- [x] Prefer modern promotion rows for development backfill | A prior legacy row must not hide a later authoritative Problem/Change row.
- [x] Upgrade legacy-marked releases when modern rows appear | Re-run legacy-marked dev and stable releases and update only their bodies when authoritative rows become available.
- [x] Prefer modern stable inventory over legacy exact batch | Choose modern rows when the same ordered stable batch also has a two-column legacy inventory.
- [x] Execute and verify historical release backfill | Confirm every reconstructable release has the correct four-column table and immutable tags remain unchanged.
- [ ] Merge the generator fix to dev and promote it | Publish the repaired stable release only after explicit owner approval and exact release-table verification.




- [x] Skip and report unreconstructable pre-PR stable releases | Historical backfill skips stable tags whose source window predates all merged development PRs, while normal stable publication and non-empty windows still fail closed.

## Superseded implementation history

- PR #179 was closed as a duplicate and replaced by PR #181. Its unmerged implementation commits were consolidated into this task branch; no merged history was rewritten, so their obsolete SHA mappings are not retained here.
## Follow-up finding - immutable dev tags must retain historical version assignments (2026-12-27)

The new outstanding-PR counter correctly preserves pre-sync work, but replaying the full historical merge list recalculates versions for already-published merges. This collides with immutable tags whose D values were assigned under the earlier reset-on-sync behavior.

- Existing `1.M.D-dev` tags remain authoritative for the exact merge commit they already reference.
- A historical merge without a tag may receive a new tag only when the version name is unused.
- When the outstanding-PR count proposes a version name already owned by another merge, advance D to the next unused value; never move, overwrite or reuse an immutable tag.
- Add lifecycle coverage for an occupied version candidate, preservation of its owning merge's immutable tag, collision-free D allocation, and rejection of moved tags.

### Subtask

- [x] Preserve existing immutable dev tag assignments | Reuse each existing dev tag for its exact merge; allocate unused D values for untagged merges without collisions.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| a56de5fde525db176f2bc29e93f1ef9cbe5f69ba | Dev release table and mid-working version | Define and enforce the PR release-summary contract | Added the explicit PR release summary, separated execution-log content and changed interim release source selection. |
| 14d12b40659719cb8b3a5b1e86c9d897b85a8c31 | Dev release table and mid-working version | Add regression coverage and documentation | Updated release-note fixtures and versioning regression cases for the new source contract. |
| 31cf1e0681be30b096451e18f1ca4d12b7d70d67 | Dev release table and mid-working version | Add regression coverage and documentation | Recorded content-policy and documentation changes for the release-summary contract. |
| 218c028cb8c7093e2763504ffbd44aec012ca139 | Dev release table and mid-working version | Add regression coverage and documentation | Corrected the task title in the ownership map and preserved exact commit traceability. |
| 9e91a0eaba5456f4b52d084e2398f67a66f2a1bf | Dev release table and mid-working version | Repair affected source PR metadata | Recorded the closed-PR validation issue discovered while updating historical source PR bodies. |
| ff9f550a91cc223fbeccebf568b711597f6ae511 | Dev release table and mid-working version | Repair affected source PR metadata | Added release-facing metadata for newly merged dev PRs that were included in the outstanding interim-release source set. |
| 4a075ab1fe6d7f0ece6b19c7852522021599deb0 | Dev release table and mid-working version | Capture release-summary ownership follow-up | The commit records the user's release-summary/execution-log correction and its complete scope; the follow-up task entry was lost during branch refresh, so restore it and map this exact commit. |
| 628de5c6e2460d325995586ff5b141cc82ac3a0e | Dev release table and mid-working version | Add owner-approved stable release ledger | The initial persistent-ledger direction was superseded; preserve this historical commit's ownership only. |
| aea67d6a0cc9199da8cd8456edda64088b114051 | Dev release table and mid-working version | Audit historical stable release duplicates | Recorded the initial duplicate audit; its remediation now belongs to publisher reconciliation. |
| 489bf299248361162def7ec3662e90cd3261e4d3 | Dev release table and mid-working version | Clarify candidate readiness and severity inventory | Clarified owner approval boundaries; stable release execution remains manual. |
| f03cc6be6bc967b3e6d22113cbc184c17fa15b4b | Dev release table and mid-working version | Replace ledger asset with Git-history uniqueness | Superseded by publisher-derived release membership; no ledger asset is implemented. |
| 436818f46653a6a0efe7f82256933373b2feeba2 | Dev release table and mid-working version | Correct release publisher uniqueness direction | Replaced the ledger approach with publisher-owned membership and uniqueness. |
| 2fb107bc6f239438ca1df06c925543771446ca51 | Dev release table and mid-working version | Fix backfill diagnosis | Recorded the confirmed v4 marker short-circuit defect. |
| 112ebce58c9e93ea9700057986ed015a0c8ee9b0 | Dev release table and mid-working version | Reconcile marked releases | Removed the v4 marker bypass and made historical descriptions reconcile against generated output. |
| 3dac5ef3027cb9d0a1f86c7f713f79b89513cadb | Dev release table and mid-working version | Reject duplicate PR identities | Added the duplicate PR identity invariant in the release-note generator. |
| 8110d5b1ee469b769c5fa1d5d1704f5487d2848c | Dev release table and mid-working version | Add regression fixtures for stale v4 descriptions and duplicate PR identities | Added generator regression coverage for duplicate PR identities. |
| cda03cdae4646038e6aa452530917f6cde9e76e9 | Dev release table and mid-working version | Repair stale v4 release descriptions | Added the v4-marked historical backfill regression fixture. |
| 4c6f299f6a5203e818293bc9e5fce89941323356 | Dev release table and mid-working version | Consolidate release uniqueness plan | Removed superseded ledger proposals from the active task direction. |
| 0ba68d0d3021c0277fc7f20c4f5cdda60256119d | Dev release table and mid-working version | Preserve batch test coverage | Preserved generator batch tests; dev batch cardinality remains enforced by the publisher. |
| 1781b9279b5827aa44c5d4d7ea24ca25d0ae0abd | Dev release table and mid-working version | Map historical task commits | Mapped the historical commits to their canonical task items. |

## Follow-up finding - synchronization must preserve unpromoted dev PRs (2026-12-27)

Historical backfill stopped at stable release `1.9.0`: its source ended at a main-to-dev sync, and the publisher discarded dev PRs that were not present in the sync's main parent. The development version counter also reset unconditionally, which could reuse a D number while unpromoted dev work remained.

- A main-to-dev sync removes only dev PR merges whose source commit (the merge's second parent) is already reachable from that sync's main parent; other dev PRs remain in the release window.
- A stable promotion after the sync includes pre-sync dev PRs that the sync did not promote to main.
- The development D counter counts outstanding dev PR merges and resets only for PRs whose source commits are already included in main; no pre-sync unpromoted work may cause a version-tag collision.
- The dev promotion-table checker and stable publisher use the same ordered PR-set rule.
- Historical backfill handles stable tags at sync boundaries and continues through all reconstructable releases.

### Subtask

- [x] Preserve unpromoted dev merges across main-to-dev syncs | Keep only PRs not already reachable from the sync's main parent in the stable batch and D counter.

- [x] Add severity to release-note tables | Add a Severity column immediately after PR, derive each row's highest non-empty original-task severity from the source PR body, sort rows by severity descending (Substantial, Additive, Fixes), and preserve merge order within each severity.
- [x] Record implementation and verification status | Mark completed release-window and severity subtasks after hosted lifecycle and CI validation.


## Follow-up request - correct release severity classification (2026-12-27)

The stable release 1.23.0 contains severity classifications that do not consistently describe the actual requested changes. The existing policy does not sufficiently distinguish changing an established contract from implementing, protecting or repairing behavior within that contract. Correct the policy first; only then reclassify source PRs #192, #193, #194 and every other affected PR based on its actual diff and original request. Do not pre-assign severity before the corrected rule is approved.

- Correct and test the severity assignment policy before changing any source PR descriptions.
- Reclassify every affected source PR from its actual requested outcome and implementation diff, without rewriting merge history.
- Bump the generated release-note schema marker so historical release backfill regenerates descriptions from corrected source metadata.
- Verify the publisher reconstructs every release from immutable tags, merged PR metadata and promotion tables; report any release that cannot be reconstructed rather than fabricating rows.

### Subtask

- [x] Correct release severity classifications | Preserve the initial plan commit's exact task/subtask metadata.
- [x] Record initial plan commit mapping | Preserve the exact task label used by the first mapping-repair commit.
- [x] Preserve original plan task label | Keep the exact label used by the follow-up task-label repair commit.
- [x] Repair historical commit task mappings | Retain exact task items for the assistant-authored plan and mapping repairs.
- [x] Preserve original planning subtask label | Keep the initial plan commit's exact label as a completed item for its historical SHA mapping.
- [x] Repair historical mapping table placement | Place the original plan commit mapping under the canonical table header.
- [x] Correct severity assignment policy | Policy corrected and merged in PR #198; severity follows the actual requested outcome and contract impact.
- [x] Correct source PR severity classifications | Audited 65 source PRs and corrected context-inflated classifications in PR #200; #192 is Fixes, #193 Additive and #194 Fixes.
- [x] Document severity source and backfill | Documented authoritative source metadata, fail-closed validation and schema-triggered notes-only regeneration in PR #200.
- [x] Add severity metadata gate | PR #200 makes release generation fail closed when a source PR lacks exactly one valid three-row severity table.
- [x] Regenerate historical release descriptions | PR #200 bumped the schema and publisher run #209 regenerated 85 releases; one already had the completed v4 description.
- [x] Verify generated severity output | Verified all 86 release bodies and 135 rows for v4 schema, five populated columns, author attribution and severity order.


## Follow-up - audit source severity across all published releases (2026-12-27)

The corrected severity policy is now merged to `dev` by PR #198. The release audit found 65 distinct source PRs represented across 84 existing GitHub Releases. Many source PRs have been classified Substantial because their descriptions mention important surrounding contracts, implementation safeguards, tests or preservation requirements, rather than because the requested change actually changed those contracts. Correct the source PR metadata first, then regenerate every reconstructable release description from the publisher's immutable-tag, merged-PR and promotion-table inputs.

### Initial classification inventory

The following is the first-pass target classification under the corrected policy; review each source PR's original request and actual diff before changing it. The release generator uses the highest actual task severity when a PR contains more than one inseparable requested outcome.

| Expected release severity | Source PRs |
|---|---|
| **Substantial** | #198, #175, #168, #155, #136, #115, #110, #108, #106, #105, #95, #94, #90, #89, #56, #55, #52, #51, #49, #36, #17, #24, #19 |
| **Additive** | #193, #185, #170, #164, #162, #150, #146, #135, #114, #111, #102, #99, #47, #45, #38, #28 |
| **Fixes** | #194, #192, #186, #182, #181, #166, #163, #160, #156, #153, #143, #140, #132, #131, #128, #126, #124, #122, #119, #117, #116, #107, #97, #91, #40, #34 |

### Acceptance and order

- Audit every source PR represented in the 86 current releases; include the four earliest PRs that are not present in the first page of the closed-PR listing. The complete inventory includes #160 and #156, which were missing from the first-pass severity grouping.
- Reclassify only from the original request and implementation diff; retain valid Substantial classifications and correct context-inflated classifications.
- Keep preservation constraints, tests, acceptance criteria and implementation safeguards out of higher-severity rows unless they are themselves requested outcomes.
- Preserve multiple categories only when the PR truly contains multiple inseparable requested outcomes; generated release severity is the highest such category.
- Bump the release-note schema marker and add tests proving all older schema versions are backfilled.
- Run the publisher's historical backfill against all 86 existing releases; preserve immutable tags and non-generated metadata, and report releases that cannot be reconstructed rather than inventing rows.
- Verify all release bodies, severity sorting, merge order, author attribution, and idempotence after the backfill.

### Subtask

- [x] Audit all published PR severities | Review every source PR's original request and actual implementation diff.
- [x] Correct merged PR severity tables | Update only classifications that violate the corrected severity policy.
- [x] Complete source PR inventory | Include the remaining historical release rows in the audited source set.
- [x] Bump release-note schema marker for severity audit | Make corrected source severity classifications trigger historical notes regeneration.
- [x] Record legacy fixture mapping | Preserve the historical v2 legacy backfill test commit through an exact SHA mapping.
- [x] Record historical schema mapping repair | Preserve the intermediate schema-marker mapping commit without rewriting it.
- [x] Regenerate severity-audited historical descriptions | Publisher run #209 completed the v4 backfill: 85 updated, one unchanged and zero unreconstructable.
- [x] Verify all release batches | Checked all 86 release bodies and 135 rows for sorting, provenance, author attribution, valid severity and unchanged tags.


### Source metadata audit result

All 65 source PRs represented across the 86 releases were reviewed against their original request and implementation summary. Source severity tables now reflect the corrected policy; the only multi-category source PR retained is #185, whose actual requested outcomes include an additive severity column and fixes to release-window/version behavior. The generator's resulting top-level severity for every source PR matches the reviewed classification inventory.

- [x] Correct release metadata gate | Capture the strict severity metadata fixture correction before implementation.
- [x] Fix escaped-source fixture metadata | Add required severity tables to release-note test fixtures.
- [x] Record escaped-fixture task ownership | Preserve the late task mapping for the historical fixture-plan commit.


### Verification evidence (2026-12-27)

- Severity policy: PR #198. Source PR audit, strict metadata gate and schema-v4 generator: PR #200.
- Publisher run #209: 85 historical descriptions regenerated, one already-correct v4 description retained, zero unreconstructable releases.
- Independent release API audit: 86 releases and 135 PR rows. Every release has the v4 marker and `PR | Severity | Problem | Change | Author` header. Every row has five populated cells, a valid severity and author; severity is ordered Substantial → Additive → Fixes. No malformed rows, `Unspecified` severities or duplicate PR identities within an individual release.
- Verified stable release 1.23.0: #193 is Additive; #192 and #194 are Fixes. The table matches the corrected source PR metadata.
- Four repeated assignments were identified: #19 (1.5.0/1.6.0), #24 (1.7.0/1.8.0), and #168/#170 (1.19.0/1.20.0). The publisher correction below owns the fix; no ledger migration or second assignment store is used.
- Earlier backfill changed release descriptions only and preserved stable tags. The corrected publisher now derives each batch from the preceding stable source; the canonical post-merge backfill must still be verified.

## Release-note uniqueness and historical reconciliation (2026-12-27)

Stable promotion remains owner-approved and owner-merged. Development PR validation and development pre-release publication remain automatic. A stable release is published only for a merged PR from dev to main or from a generated release/harness-<version>-stable-promotion branch. Its PR batch is the development-merge delta since the preceding stable release's source commit; main-to-dev synchronization still removes sources already reachable from main. Promotion inventories supply Problem/Change wording only.

### Confirmed publisher defect

`backfill_existing_release_notes` skipped every release whose body already carried `<!-- harness-release-notes:v4;source=table -->`. The marker proves only the output schema, not that the rows are current or unique. This prevented historical releases with duplicate/stale PR rows from being repaired.

The immediate correction is to regenerate the expected description from the immutable release tag and validated merge history for every supported release, compare the complete generated body, and edit only when it differs. Preserve unreconstructable legacy descriptions and fail closed on ambiguous metadata. Re-running must be a no-op.

### Required generator invariants

- A dev prerelease corresponds to exactly one merged-to-dev PR and contains exactly that one PR row.
- A stable release contains only dev PR merges reachable from its source and not already reachable from the preceding stable source. Every PR number occurs once in the release.
- Main merges from dev or a generated release/harness-<version>-stable-promotion branch are valid stable promotions; feature/fix branches are not.
- Main merges whose merged PR head branch is not a recognized promotion source do not publish stable releases.
- A historical stable tag with development merges but no new PRs gets an explicit empty table; a pre-feature release with no reconstructable dev merges retains its legacy description.
- Reject duplicate PR identities even if separate merge SHAs resolve to the same PR number.
- Release membership comes from validated Git merge history, never from promotion-table membership. Promotion inventories provide wording only.
- No persistent release ledger or second assignment database is created.

### Historical correction

The previous audit identified these repeated PR assignments across stable release descriptions:

| PR | Earliest stable release | Later duplicate release | Promotion PRs |
|---:|---|---|---|
| #19 | 1.5.0 | 1.6.0 | #21 → #23 |
| #24 | 1.7.0 | 1.8.0 | #26 → #27 |
| #168 | 1.19.0 | 1.20.0 | #176 → #177 |
| #170 | 1.19.0 | 1.20.0 | #176 → #177 |

Preserve the earliest assignments: #19 in 1.5.0, #24 in 1.7.0, and #168/#170 in 1.19.0. PRs #23 and #27 are main-only merges, not dev promotions; their 1.6.0 and 1.8.0 descriptions must not carry forward earlier dev PR rows. PR #177's corrected inventory contains #175 only, so 1.20.0 contains #175 and not #168/#170. Preserve all immutable tags.

### Acceptance criteria

- The publisher reconciles marked and unmarked supported release descriptions against freshly generated expected content; v4 markers never bypass reconciliation.
- A v4/table-marked release containing a duplicate PR row is repaired by historical backfill.
- Re-running after repair makes no additional release edits.
- Dev release generation rejects zero, ambiguous or multiple PR identities for its single merge.
- Stable release generation emits the exact dev-merge delta since the preceding stable source and rejects duplicate PR numbers.
- Non-dev main merges do not create stable releases; unintegrated dev promotions still fail closed.
- Behavioral tests cover stale v4 backfill, duplicate PR identities on distinct merge SHAs, promotion-table wording reuse without membership reuse, previous-source deltas, main-only merges, synchronization boundaries, consecutive promotions and idempotent retries.
- Historical stable descriptions contain no repeated PR assignments; earliest assignments and immutable tags remain unchanged.
- Stable candidate approval, merge and publication remain owner-controlled. This task must not merge dev into main or publish a stable release.

### Subtasks

- [x] Remove the v4 marker short-circuit from historical backfill.
- [x] Reject duplicate PR identities mapped to distinct development merge SHAs.
- [x] Add regression fixtures for stale v4 descriptions and duplicate PR identities.
- [x] Run and fix the complete release-note generator and publisher integration tests.
- [x] Verify the stable merge-window calculation against consecutive promotions and synchronization cases; fix only reproducible membership defects.
- [x] Prevent stable PR carry-forward across releases | Build each stable release from the dev-merge delta since the preceding stable tag and ignore non-promotion main merges.
- [x] Regenerate the four affected historical stable descriptions and verify unique PR membership.
- [x] Correct PR #177's inventory to contain #175 only.
- [x] Verify owner-only stable promotion behavior and immutable tag preservation.

Do not create `release-ledger.json`, a Git-history assignment database, or a separate uniqueness workflow. The publisher and immutable Git history remain the source of truth.


## Verification - post-PR #204 historical backfill audit (2026-12-28)

PR #204 merged the corrected stable-batch publisher into `dev`. The post-merge release API audit found 90 releases (19 stable and 71 development pre-releases). All 90 descriptions contain the v4 marker and the exact five-column `PR | Severity | Problem | Change | Author` header; every release has unique PR rows and populated table cells. No PR identity is repeated across stable releases. The historical backfill report records 85 descriptions regenerated, one already-correct description retained and zero unreconstructable releases.

The release objects and version tags are left unchanged by this cleanup. The publisher's future release batches are the functional correction; the previous stable-release consolidation proposal is closed as cosmetic. PR #204's generator fix is merged to `dev`; stable promotion remains owner-controlled and is intentionally pending explicit approval.


## Follow-up request - separate release summaries from execution logs (2026-12-28)

> Review also our release notes flow. I see you take as change description the execution log. It's an execution log - name it so and lead appropriately.

The release generator currently derives an interim development release's Change cell from the first bullet in the source PR's `Execution / implementation` section. That section records work performed and validation evidence. It is PR-local execution history and is not release-description content.

### Scope and constraints

- Keep the existing merge-derived version model, immutable tags, dev/main publication boundaries, promotion-window membership, severity ordering and stable-release owner approval unchanged.
- Keep execution chronology and validation evidence in the source PR's execution section, renamed `Execution log`, with an introductory sentence explaining its purpose.
- Add an explicit concise `Release summary` field to PR bodies. Its content is editorial release-facing change description, limited to 120 characters.
- For an interim dev pre-release, use the source PR's Release summary. If the exact promotion inventory later contains the PR, use that inventory row as the authoritative Problem/Change wording.
- Stable releases continue to use the exact promotion inventory row for Problem and Change.
- Never derive release-facing Change text from Execution log, Handoff, validation evidence or implementation chronology.
- Missing or malformed release summaries fail closed for new development releases. Historical migration must explicitly repair affected source PR metadata before regenerating interim descriptions.
- Keep the planning-process note as a standing assistant instruction: provide a first plan draft, then a deeper plan with the intention of every direction, before implementation.

### Acceptance criteria

- PR body structure requires Problem, Impact, Original task, Release summary, Execution log and Handoff in that order.
- Release summary is non-empty, editorial and at most 120 characters; it describes the resulting capability or behavior in release-consumer language.
- Execution log begins with a clear explanation that it records PR-specific implementation and validation activity.
- The generator reads Release summary for interim Change text and contains no extraction path from Execution log.
- Stable release wording and membership remain sourced from the exact matching promotion inventory.
- Tests prove that execution-log bullets never appear in release descriptions, missing summaries fail closed, promotion rows override interim summaries, and stable batch boundaries remain unchanged.
- Historical release backfill regenerates eligible bodies idempotently; immutable tags and release metadata remain unchanged.
- Document and validate the revised PR and release contracts.

### Subtasks

- [x] Capture release-summary ownership follow-up | Restore the user's request and exact commit ownership.
- [x] Define and enforce the PR release-summary contract | Add the explicit Release summary section and rename/introduce Execution log with its purpose.
- [x] Remove execution-log extraction from release generation | Use only the PR Release summary for interim dev Change text.
- [x] Preserve promotion inventory authority | Keep exact promotion rows authoritative for stable releases and promoted dev summaries.
- [x] Repair affected source PR metadata | Add editorial summaries to merged PRs needed by outstanding interim releases.
- [ ] Regenerate and audit release descriptions | Bump the schema and verify idempotent notes-only backfill.
- [x] Add regression coverage and documentation | Validate content ownership, fail-closed behavior and unchanged version boundaries.

### Pull-request allocation

- Release-summary source correction: Harness PR #221, branch `P1-1-separate-release-summaries-from-execution-logs`.

### Source PR metadata reconciliation (2027-01-01)

- Updated the six later merged dev PR bodies: #214, #218, #222, #223, #224 and #225.
- Together with the original 22 source PRs, all 28 merged dev PRs represented by the outstanding interim development-release windows now have a Release summary and the required Execution log lead. PRs #226 and #227 were also updated to the six-section body format, but they target feature branches and are excluded from the dev release source count.
- Checked every source PR body for the six required section headings, a non-empty Release summary of at most 120 characters, and the required Execution log purpose statement.
