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

## Follow-up finding — contradictory release-table policy (2026-12-26)

The post-merge review found that `.ai/workflows/WORKFLOW.md` describes editorial release-table summaries and PR-identity-only validation, while `.ai/workflows/TASKS_AND_COMMITS.md` still requires exact normalized source-title equality and inspection of source PR bodies. The owning task's 2026-12-25 clarification explicitly supersedes that earlier behavior. The two canonical workflows must state the same current contract.

Acceptance criteria:

- Both workflow owners require only exact merged PR identity, release-window membership and table structure for release-table validation.
- The `Change` description remains editorial, non-empty and within the documented 120-character display limit.
- Neither workflow requires source-title equality or source PR-body inspection.
- Task/commit traceability and the promotion PR's own body validation remain separate checks.
- Existing checker and regression tests continue to enforce the task-record contract.

## Follow-up request — remove duplicated verification content (2026-12-25)

The full-repository repetition review found that `artefacts/verification-history.md` is a copy of this task README. It duplicates the complete task scope and subtask checklist instead of preserving hosted-run evidence. Keep this README as the sole owner of scope/progress and make the artefact evidence-only.

## Follow-up request — release notes from merged development PRs (2026-12-26)

> Investigate harness repo release flow. I don't see any summary based on merged to dev prs in the releases. And I don't see any summary for merged prs into dev for dev releases. Fix that and create a pr for it.

### Scope and constraints

- Extend the existing dev-release task; do not create a duplicate release-flow task.
- Keep merge-derived immutable tags, version counters, stable/dev channel boundaries, synchronization resets and idempotence unchanged.
- A development pre-release must describe the exact feature PR represented by its first-parent merge.
- A stable release must describe the development PRs included in its promoted source since the latest main-to-dev synchronization, resolved from first-parent development merge history.
- Resolve PR identity by exact merge commit SHA from GitHub merged-to-dev metadata; derive each summary from the source PR's Problem and Impact sections. The promotion-table checker independently validates the complete development batch before stable promotion.
- Preserve deterministic ordering, exact repository/PR links and safe Markdown escaping. Do not overwrite an existing release's notes on reruns.

### Acceptance criteria

- Every counted `1.M.D-dev` release has a useful summary for its corresponding merged-to-dev PR.
- Every `1.M.0` stable release has a useful summary covering the exact merged-to-dev PR batch promoted by that release.
- Main-to-dev synchronization merges do not create a development release or appear as feature changes.
- Existing generated releases receive one idempotent notes-only v2 backfill; immutable tags and release metadata remain unchanged. After backfill, table/legacy notes are preserved, while interim dev notes are refreshed when their authoritative promotion row appears.
- Missing or ambiguous source PR metadata fails publication rather than publishing generic or incomplete notes.
- Regression tests cover normal feature merges, multiple PR stable batches, sync boundaries, missing PR metadata, Markdown-special characters, reruns and protected-branch immutability.
- Update canonical release-flow documentation and utility descriptions.



## Follow-up request — table-driven release notes and historical backfill (2026-12-27)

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
- [ ] Execute historical release backfill | Verify every existing release has a four-column description after the dev publisher runs.
- [x] Validate release fix | Push checks, version lifecycle tests and full repository checks passed on the exact PR head.
- [ ] Validate and merge release fix first | Merge only into dev after the final PR review gate passes.
- [x] Record exact-SHA commit mappings | Map authored implementation commits to the canonical follow-up subtasks.


## Verification — release-note implementation

- Promotion-table checker and release-note behavior tests passed in the full repository CI run after the final implementation changes.
- Release lifecycle tests passed, including author attribution, authoritative stable rows, notes-only historical backfill, immutable tag preservation, idempotence and failure on missing author metadata.
- The exact PR head passed the push CI and version lifecycle workflows; PR-ready full CI also passed.
- Historical release bodies are not considered backfilled until the publisher runs from the merged `dev` head and each GitHub Release body is inspected.


## Follow-up finding — promotion tables must be scoped to their release batch (2026-12-27)

The stable publisher failed after PR #177 because the release-note generator merged every historical promotion table into one global PR-number index. PRs #176 and #177 both contain rows for PRs #168 and #170, but their editorial summaries differ. A historical release must use the promotion table for its own exact development batch; a later promotion must not conflict with or rewrite the earlier batch's source rows.

### Acceptance criteria

- Stable release notes select the single promotion table whose ordered PR-number set exactly matches the stable release's ordered development merge set.
- Historical stable releases select their own matching table even when later promotions repeat some of the same PRs with different editorial summaries.
- Development pre-releases select the earliest modern Problem/Change row containing their PR; use a legacy Change-only row only when no modern row exists. Later modern promotions must upgrade interim or legacy notes without allowing still-later revisions to rewrite the first modern row.
- Two conflicting tables for the exact same stable batch fail closed.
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
- [ ] Model exact promotion batches in release lifecycle tests | Build distinct authoritative promotion inventories for each stable batch.
- [ ] Assert interim dev release backfill | Verify a later promotion refreshes an earlier development pre-release exactly once.
- [x] Align follow-up task labels with authored commits | Keep each implementation commit mapped to a canonical subtask label.
- [ ] Correct release-note test assertion escaping | Ensure the diagnostics and legacy-fallback behavior tests assert their actual output.
- [ ] Model separate promotion windows in release lifecycle tests | Give each stable batch its own authoritative promotion table and verify historical backfill chooses the matching batch.
- [ ] Assert all interim dev releases are backfilled | Verify every interim development release is refreshed once when its authoritative promotion row becomes available.
- [ ] Record interim dev backfill coverage | Keep the task checklist aligned with the exact behavior tests and commit labels.
- [x] Diagnose unmatched stable release batches: Show expected and available inventories | Report the expected ordered PR set and available promotion batches when no exact modern batch exists.
- [ ] Preserve legacy fallback when no exact historical batch exists | Allow explicit legacy backfill to derive missing rows from source PR metadata when no exact table is available.
- [ ] Preserve explicit legacy backfill without exact batch | Keep older releases eligible only under the explicit legacy mode when no exact modern promotion inventory exists.
- [ ] Test legacy backfill fallback for unmatched batches | Ensure a later table is not reused for an older stable batch without an exact table.
- [ ] Test stable release diagnostics for mismatched batches | Assert expected and available ordered PR sets appear in fail-closed errors.
- [ ] Record legacy fallback behavior and tests | Keep the task acceptance and authored commit labels aligned.
- [x] Record exact fallback test coverage | Preserve the earlier behavior-test commit's original task label.
- [ ] Run exact-head full CI and release lifecycle checks | Validate the generator and backfill against the real merged promotion history.
- [ ] Prefer modern promotion rows for development backfill | A prior legacy row must not hide a later authoritative Problem/Change row.
- [ ] Upgrade legacy-marked releases when modern rows appear | Re-run legacy-marked dev and stable releases and update only their bodies when authoritative rows become available.
- [ ] Diagnose unmatched stable release batches | Report the expected ordered PR set and available promotion inventories when no exact match exists.
- [ ] Execute and verify historical release backfill | Confirm every reconstructable release has the correct four-column table and immutable tags remain unchanged.
- [ ] Merge the generator fix to dev and promote it | Publish the repaired stable release only after the exact release table passes.


| 6ad90950d250be672cfe603932f368449c6fe85f | Dev release table and mid-working version | Align follow-up task labels with authored commits | Adds exact SHA mappings for earlier implementation commits. |
| 37b5432e40da34bcfb445a661753d5c5e21d3347 | Dev release table and mid-working version | Upgrade legacy-marked releases when modern rows appear | Adds the requirement to revisit legacy-marked releases after modern promotion rows become available. |
| d8e0f338b00fd224d06e0540fbda63a6be7d373c | Dev release table and mid-working version | Upgrade legacy-marked releases when modern rows appear | Updates the publisher to rebuild legacy-marked release bodies when better authoritative rows become available. |

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| 00a926fa06c088a40c522cf511340f06fc6aacd6 | Dev release table and mid-working version | Align follow-up task labels with authored commits | Aligns the new follow-up checklist labels with the implementation commit history. |
| 046d40e11ffb99dbd200dc30831e6e15c7b2bfe3 | Dev release table and mid-working version | Replace duplicated verification content | Adds the exact SHA mapping for the evidence-only artefact implementation commit. |
| 07265bd3f28d6d95d8f8319d31abbfa777bee35f | Dev release table and mid-working version | Correct release-note test assertion escaping | Corrects the modern-promotion fixture so its legacy table is parsed as real rows. |
| 125537e0437e21562d439f8b497ad146ffc834e1 | Dev release table and mid-working version | Implement historical release backfill | Corrects temporary paths and release tag matching. |
| 14a42b9fd6dd46c0b9c954252ee365d42cfe13ed | Dev release table and mid-working version | Add behavior-focused tests | Corrects the severity-table fixture after expanding the release inventory. |
| 188effc8759448b3f459d0900b9e766097ef8819 | Dev release table and mid-working version | Capture repetition review finding | Records the repetition-audit finding that the verification artefact duplicated the task README. |
| 2cb5eed987b5100c0a037365ff34bc04193d7a97 | Dev release table and mid-working version | Capture promotion-table collision and recovery plan | Captures the release-batch collision and recovery plan. |
| 2fe18aad8e868b60827635ff361a3c75b3959709 | Dev release table and mid-working version | Generate four-column release descriptions | Requires authoritative promotion rows for new stable releases. |
| 31b65b54f38bf303f06e3754e0736c612396f6fd | Dev release table and mid-working version | Generate four-column release descriptions | Corrects stable note-builder argument handling. |
| 377e34514896b3760277c162bcd0a2b526ec24ad | Dev release table and mid-working version | Record legacy fallback behavior and tests | Records the explicit legacy-backfill compatibility contract. |
| 417fefac197e104f6cdde9e7a7ca1fdcfc65afaa | Dev release table and mid-working version | Assert all interim dev releases are backfilled | Verifies all interim development releases are refreshed. |
| 427e47090590609076898d5e37f7511277e19af1 | Dev release table and mid-working version | Add behavior-focused tests | Adds validation for promotion-table cells and fixtures. |
| 42908eac799633da513272d66ea409b36ce2c4e3 | Dev release table and mid-working version | Correct release-note test assertion escaping | Corrects diagnostic and legacy-fallback test regexes. |
| 44e384fcdede397420f4a2bb5e459031bdb3da7c | Dev release table and mid-working version | Model separate promotion windows in release lifecycle tests | Adds distinct historical and current promotion windows to lifecycle tests. |
| 44f97df05e8c24227f9b917a099eb3440de17c66 | Dev release table and mid-working version | Assert interim dev release backfill | Verifies an interim development release is refreshed. |
| 4a3a266f0e1fb631022fa1cf884a0af691fa1e16 | Dev release table and mid-working version | Expand dev promotion table to Problem and Change | Ensures empty editorial cells produce focused validation failures. |
| 4db6dafc91f81c32816749b758cfd52ece7f4898 | Dev release table and mid-working version | Add behavior-focused tests | Adds author attribution and promotion inventory data to publisher fixtures. |
| 52b25604367cb74a2a98f21040457faa135d9306 | Dev release table and mid-working version | Recheck the top repetition clusters | Records the full-repository repetition review and confirms the duplicated checklist was removed. |
| 557368029d20077e30566e981a6c14186f8b7de3 | Dev release table and mid-working version | Implement historical release backfill | Repairs the backfill loop structure. |
| 595ccfb4f0883c71421760c3d8cf9a477fcf74bc | Dev release table and mid-working version | Replace duplicated verification content | Replaces the duplicated task README copy with an evidence-only verification artefact. |
| 5b990c65a75a20ec925df2258ed6dfb1010ae4be | Dev release table and mid-working version | Record exact fallback test coverage | Records exact test coverage for the legacy fallback behavior. |
| 5f4a2f44373cf58f2721828d0da1fe1bd19c6546 | Dev release table and mid-working version | Diagnose unmatched stable release batches: Show expected and available inventories | Adds fail-closed diagnostics for unmatched stable release batches. |
| 61fe125726e11514d002ec3d7eb358b1bbd6c189 | Dev release table and mid-working version | Add behavior-focused tests | Corrects the promotion-table regression fixtures. |
| 6ab887df14ae303eb6d4cda73558279bcf660533 | Dev release table and mid-working version | Generate four-column release descriptions | Adds the table-driven release-note generator and behavior tests. |
| 726e2983aee7398437cad221ee10d06fc277394e | Dev release table and mid-working version | Select promotion inventory by exact release batch | Records exact stable batch selection; the legacy subject is preserved by SHA mapping. |
| 848e9b829c9df6fc1506beeadfb0b562ff98cc08 | Dev release table and mid-working version | Prefer modern promotion rows for development backfill | Captures the rule that a modern row supersedes legacy-only wording. |
| 88cb70d21cb59c4374af89dd2cd0437b8ec78c6a | Dev release table and mid-working version | Implement historical release backfill | Adds the release-history backfill flow to the publisher. |
| a89167f8cd419694a0cda5db5f32081dd0ebdff1 | Dev release table and mid-working version | Preserve explicit legacy backfill without exact batch | Keeps old releases eligible for source-derived fallback only in legacy mode. |
| b98507b3fa6539012ccae94f62eb5f77316d7a59 | Dev release table and mid-working version | Update release documentation | Updates release lifecycle and utility documentation. |
| bd5b6b6d061c198ad44317c79a3d17c34a5eeecc | Dev release table and mid-working version | Align follow-up task labels with authored commits | Records exact SHA ownership for the historical follow-up commits. |
| c6338b6d7b51ea89316bed661b2f1b63dc72c33a | Dev release table and mid-working version | Correct duplicate-row behavior fixture | Corrects duplicate-row behavior coverage. |
| c971aba1c6383196d095a42068ba26b95dad037a | Dev release table and mid-working version | Capture table-driven release request and plan | Records the complete follow-up request and acceptance plan before implementation. |
| cf8f2dff24325040d026f34bd8cf54dbc90bb370 | Dev release table and mid-working version | Expand dev promotion table to Problem and Change | Updates the checker to validate the three-column promotion inventory. |
| d79d8d6c72a81520f940473fd3a23c0fae072fae | Dev release table and mid-working version | Test legacy backfill fallback for unmatched batches | Tests that a later promotion table is not reused for an unmatched historical batch. |
| dfdd85533aad472e5c1497253c39a626c98e6827 | Dev release table and mid-working version | Test release-window-specific promotion selection | Adds release-window selection tests. |
| e56a59ea254fd9d163c8421d184fbba70c92e0f9 | Dev release table and mid-working version | Record interim dev backfill coverage | Records the interim release backfill test coverage. |
| e8c8a22e58fe162f04ddaaa9c38df195c6c8a9f9 | Dev release table and mid-working version | Validate release lifecycle and repository checks | The verification-evidence commit used a descriptive subject label; preserve its exact SHA and map it to the canonical release-validation subtask. |
| eb8a3b6df0222d9fe9f991d5735af4fe33f857f8 | Dev release table and mid-working version | Update release documentation | Aligns the canonical workflow and root documentation with the four-column release contract. |
| ec98a4aa0bee26be9323279d710a7aaa1c06c437 | Dev release table and mid-working version | Prefer modern promotion rows for development backfill | Implements earliest-modern-row precedence for development release notes. |
| ec9fbc94a83d2500b017aa77c31aee48fc784569 | Dev release table and mid-working version | Diagnose unmatched stable release batches | Records the expected and available promotion inventory evidence for the stable-batch diagnostic. |
| edf773ad7c3c99ba4dad4db29e897efcf390c562 | Dev release table and mid-working version | Model exact promotion batches in release lifecycle tests | Adds exact promotion batch fixtures. |
