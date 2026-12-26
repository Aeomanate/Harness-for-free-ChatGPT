# Consumer CI security and reliability

## Original request

Reconstruction from the user's request: harden the reusable consumer workflow against target-controlled execution and verify its revision-bound evidence in a real consuming repository.

## Severity

Substantial

## Priority

P0 — Critical security and revision-integrity acceptance; it blocks dependent review-workflow acceptance.

## Context and constraints

- Keep the reusable workflow usable by unrelated consuming repositories.
- Do not expose credentials or mutable validation evidence to target-controlled commands.
- Preserve the tested target revision and Harness revision in generated reports.
- Keep the CI resource model simple and avoid duplicate workflow runs.
- Full validation is a pre-merge gate; do not require redundant validation runs after merging into protected long-lived branches.
- PR #1 dependency and real-consumer runtime acceptance are satisfied by Resume Builder PR #38.
- Exact-head hosted validation of PR #7 and PR #10 passed on the restored event-driven Harness CI; the real-consumer acceptance run is recorded below.

## Acceptance criteria

- Target-controlled overlay commands run in a container that mounts only the target workspace; host runner temp, command files, credentials and mutable Harness evidence are inaccessible.
- Consumer artifacts identify the exact target commit, PR base/head, selected Harness workflow SHA and target's pinned Harness gitlink.
- A real consuming repository successfully exercises the non-draft full-validation lifecycle defined by the [consumer CI contract](../../../tools/harness/integration/README.md#reusable-target-ci) before merge; no post-merge CI run is required.
- That runtime run also verifies the ready-transfer repetition handoff tracked by the archived consumer CI lifecycle task.
- Exact current `main` → `dev` synchronization PRs retain all validation except commit-subject checks for already-validated main history; stale/non-current synchronization heads are not exempt.

## Implementation

- [x] Isolate workflow credentials | Target overlay receives no write-capable token or Actions runtime credentials; checkout credentials are not persisted.
- [x] Probe all runner command files | Include GITHUB_STEP_SUMMARY in the isolation probe and regression loop.
- [x] Correct Docker probe environment | Pass GITHUB_STEP_SUMMARY as an explicit Docker environment argument.
- [x] Protect Harness evidence | Upload Harness-owned reports and work context before target commands; remove all local evidence first.
- [x] Isolate target commands | Run overlay checks in a container with only the target workspace mounted; probe credentials, private evidence and host command-file isolation.
- [x] Guard container hardening | Assert the actual reusable workflow retains non-root execution, dropped capabilities, no-new-privileges, read-only filesystem, private tmpfs and network-off default.
- [x] Remove snapshot evidence before target checks | Stage the snapshot report with private evidence, then delete its target-visible copy before overlay execution.
- [x] Validate configured paths | Reject unsafe Harness paths, symlinks and escapes; require the canonical remote and direct submodule gitlink.
- [x] Preserve pinned dependencies | Initialize nested submodules at recorded gitlink revisions and verify their status.
- [x] Correct validation triggers | Select full checks for non-draft PR events; document the caller event set, including `synchronize`.
- [x] Avoid duplicate consumer runs | Route branch pushes away when an open PR owns validation.
- [x] Scope draft restoration | Restore draft only after the final validation gate fails on a non-draft PR.
- [x] Bind reports to tested revisions | Pass the refresh step's exact Harness SHA to the work-context builder; verify target commit, Harness main commit and pinned gitlink against the revision manifest.
- [x] Persist revision evidence before target execution | Write `revisions.json` before step outputs and require successful work-context packaging and verification before running the target overlay.
- [x] Preserve draft fast checks | Run the fast Harness adapter suite on every draft PR update; reserve full validation for non-draft PRs.
- [x] Avoid post-merge validation duplication | Keep full validation on the final PR candidate and exclude protected long-lived branch pushes from the consumer validation caller; verified by Harness PR #36 and consumer PR #12.
- [x] Fix syntax-check roots | Run Harness checks from the Harness root and reject missing root inputs.
- [x] Separate provider checks | Keep workflow/API validation in provider-specific workflow tooling, outside portable core.
- [x] Validate workflow definitions | Maintain a pinned actionlint validator for Harness and target workflow files.
- [x] Update action dependencies | Pin supported checkout, artifact and GitHub-script action releases.
- [x] Align dependent documentation | Apply the current two-user maturity invariant and content-based patch-runner contract to PR2; fix broken lifecycle links.
- [x] Run full Harness inventory | Full adapter passed locally after the link corrections: 10 executed, 0 skipped, 0 failed; 52 files and 31 Markdown files inventoried.
- [x] Record real-consumer acceptance | Document the exact Resume Builder run, image digest, revision evidence and artifact outcomes.
- [x] Exempt exact main-to-dev synchronization commits | Skip commit-subject revalidation only for the configured same-repository source/base pair when both PR SHAs exactly match current remote refs; retain every other CI gate.
- [x] Record sync exemption implementation evidence | Preserve the exact-head fast-check, PR-check and version-validation results for this change.
- [x] Document stable consumer migration | Specify one-time migration, generated pin PR contract, permissions, review and stale handling in the integration guide.
- [x] Record legacy subject mapping | Map the historical overlength commit subject to the canonical documentation subtask without rewriting history.
- [x] Test stable tag advancement | Verify stable tag moves only to valid stable releases and rejects prerelease, no-op and divergent history.
- [x] Record stable-tag test mapping | Preserve the historical test commit with an exact mapping to its canonical subtask.
- [x] Test stable channel publication in adapter | verify release and tag advancement
- [x] Document stable tag publisher test | describe release and ancestry safeguards
- [x] Exempt task records from Harness freshness | avoid blocking unrelated task history changes
- [x] Exempt consumer task records before shared instruction matching | keep unrelated task changes non-blocking
- [x] Exempt consumer task records from scheduled freshness scans | avoid false stale notices
- [x] Exempt Harness task records from stale-PR scans | keep task history non-blocking
- [x] Test task-history exemptions | prove consumer and Harness task edits do not stale PRs
- [x] Document task-history exclusion | clarify non-Harness task records do not stale PRs
- [x] Fix stable publisher self-test variable expansion | execute the test mode and prerelease stub correctly
- [x] Support multiple caller references per workflow | validate all ref replacements without permitting extra edits
- [x] Require scheduled consumer refresh | reject callers that cannot automatically discover stable releases
- [x] Verify scheduled consumer refresh contract | guard the automatic stable update trigger
- [x] Create migration PRs from stale callers | run pin updater when stable revision was resolved
- [x] Verify stale caller migration path | keep pin updater active after freshness failure
- [x] Run migration PR creation after stale refresh failure | bypass implicit success condition
- [x] Verify migration PR execution after refresh failure | require always-guarded pin update
- [x] Avoid pin updates on cancellation | allow stale migration after failure but not canceled runs
- [x] Verify non-canceled migration execution | keep failure recovery without canceled side effects
- [x] Document stale caller migration recovery | create pin PR after stable resolution even when freshness fails
- [x] Quote non-canceled migration condition | keep leading exclamation valid in YAML
- [x] Verify quoted non-canceled migration condition | keep contract assertion YAML-compatible
- [x] Quote workflow expression in shell assertion | avoid Bash parameter expansion
- [x] Simplify migration contract assertion | avoid nested quoting in shell
- [x] Clarify generated pin validator log | count caller workflow files rather than references
- [x] Reject excluded dev push filters | cover negative branch patterns
- [x] Record task mappings | map dev push-filter regression and tests
- [x] Preserve stable migration after stale validation | create recovery PRs when stable SHA resolves
- [x] Record migration recovery mappings | map stale validation pin and scan guards
- [x] Skip consumer default-branch post-merge validation | retain PR pre-merge gate
- [x] Identify current consumer base in stale notices | include revision-aware notification markers
- [x] Document the one-time stable workflow migration | clarify the bootstrap boundary
- [x] Record remaining historical mappings | Preserve each additional historical commit with an exact SHA mapping in this task record.

## Verification note

- Docs PR #16 exposed a consumer sync-PR failure: 39 commits already present on `main` were revalidated as new commits when synchronizing `main` into `dev`; the commit-subject gate failed while the other consumer checks passed. Evidence: [Docs PR #16 run 51607043059](https://github.com/Aeonancefi/Docs/actions/runs/51607043059). The fix must exempt only the exact current `main` → `dev` synchronization, never ordinary feature PRs or stale/fork heads.
- Exact-head fast validation for the new classifier, workflow contract, and self-tests passed: [run 51608733060](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51608733060). Harness version validation passed: [run 51608733070](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51608733070). Full validation remains pending the user-controlled ready-for-review transition.
- The implementation is tracked in [Harness PR #107](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/107). The exact-head push fast check passed: [run 51609473558](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51609473558); the exact-head PR fast check passed: [run 51609637577](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51609637577); Harness version validation passed: [run 51609473573](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51609473573). The self-tests cover exact current sync, stale source and target SHAs, forks, unrelated branch pairs, disabled/incomplete configuration and missing refs. PR #107 was integrated with the current dev history on 2026-12-25; exact-head full validation must pass before merge.

- Push run 50760989314 exposed a malformed Docker probe argument after the step-summary probe was added. The test now passes `GITHUB_STEP_SUMMARY` with an explicit `--env` flag; exact-head PR #51 run [50761169770](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50761169770) passed afterward.

## Hosted revalidation

- [x] Revalidate PR7 and PR10 | PR #7 ready-event run #49118988289 and PR #10 ready-event run #49119033412 passed exact-head hosted checks; both full adapters executed 11/11 with no skips or failures.

## Runtime acceptance

- [x] Exercise an actual consumer | Resume Builder PR #38 exercised the reusable workflow on a real non-draft PR.
- [x] Verify credential and evidence isolation | Target-controlled probes confirmed no write-capable credentials or mutable Harness evidence were accessible.
- [x] Verify revision integrity | The consumer run recorded the exact target, PR, Harness workflow and gitlink revisions.
- [x] Run the non-draft consumer lifecycle | Exact-head PR #38 full validation passed before merge.

## Runtime acceptance evidence

- Consumer: Aeomanate/ChatGPT-Resume-Builder PR #38, exact-head full PR run [#50786633143](https://github.com/Aeomanate/ChatGPT-Resume-Builder/actions/runs/50786633143).
- Harness candidate: PR #51 workflow commit `2a500a886faa2260ad9b09b019b76157f4943bad`; immutable runtime image `ghcr.io/aeomanate/chatgpt-resume-builder-ci@sha256:bb9c30878f56c09b8a66547de2d3affead3a6d7f4b514470eb801ae3b2655c08`.
- The package was public and the workflow pulled the image anonymously. Target execution used network-off, read-only, non-root isolation with dropped capabilities and a workspace-only mount. Probes confirmed that write-capable tokens, Actions runtime credentials, command files and private Harness evidence were unavailable.
- The full target adapter completed 4 checks with 0 skipped and 0 failed; Windows build and Harness baseline validation also passed. Fast and full repetition checks passed.
- Build artifact: `target-build-61e13d36e913b6f3ca20b1e4c0a36f36151c5501`; DOCX ZIP integrity and two-page PDF rendering/embedded Nunito Sans were verified. Harness evidence artifact was also preserved.

## Pull-request allocation

- PR #137: manual Harness refresh, immutable client pins and strict freshness enforcement.

- PR #2: original reusable consumer-CI implementation; depends on PR #1.
- PR #7: revision-manifest persistence and work-context evidence gate; hosted revalidation follows Task 09.
- PR #10: remote credential redaction on the intended -v2 branch; supersedes PR #8.
- PR #9: owns the Task 09 recovery plan and implementation; CI restoration and real-consumer acceptance are complete. Owner-only draft recovery and required-check settings remain tracked in Task 09.

## Verification status

- Detailed evidence for early PR2 snapshots, draft CI and the local full-adapter rerun is preserved in the [archived PR1/PR2 content audit](../archive/pr1-pr2-content-audit/artefacts/content-audit.md). Keep that historical CI chronology in its audit artefact rather than duplicating it here.
- PR #1 head `b69a0f0cd2b154c6374b1ea6c9d8fd4500c9112e` passed CI run #48824121526. PR #2 head `4a876e6a36281d6d36fe75e2508a87119242ef43` passed CI run #48832946350. Both PRs have since merged (PR #1 first, PR #2 second); these run IDs are historical validation evidence, not current status.
- Real-consumer runtime acceptance completed on Resume Builder PR #38; exact evidence is recorded in the Runtime acceptance evidence section.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| 1be78485624f97c5cecdec4f354ea37c0949d719 | Consumer CI security and reliability | Record sync exemption implementation evidence | The evidence commit predates canonical task-linked subjects and has multiple possible late task owners; preserve its history and map it to the exact evidence-recording subtask. |
| 346cbc35d42968cb4f2c2600f85c07f654b988ed | Consumer CI security and reliability | Document stable consumer migration | Preserve the historical overlength label; map it to the concise documentation item now recorded in this task. |
| 6163e98bef065cda96e1fd4ccf270f81897b02d3 | Consumer CI security and reliability | Test stable tag advancement | Preserve the stable-tag regression test commit; map it to the canonical test subtask. |
| b8914ace827c4e331069b2edf3d9458d804bacd5 | Consumer CI security and reliability | Test stable channel publication in adapter | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| c53beb956a09938948811ca612b09631e1d3fd21 | Consumer CI security and reliability | Document stable tag publisher test | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| b852f6980f423dc929b3a1e68d21707e0e7d1a96 | Consumer CI security and reliability | Exempt task records from Harness freshness | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| df8be7db0522cb4f82f028649ede4a614a0eeb25 | Consumer CI security and reliability | Exempt consumer task records before shared instruction matching | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| bada3f24e63e24333fe43252c53dd0826677cbc6 | Consumer CI security and reliability | Exempt consumer task records from scheduled freshness scans | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| 6c74cbdaa16b3867c9f4dcbd2034f950da25988f | Consumer CI security and reliability | Exempt Harness task records from stale-PR scans | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| 36f5c29687bfe49ba0ab3480564218aacbd9f13f | Consumer CI security and reliability | Test task-history exemptions | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| afe35f970d29f82302b651249256a4a7135bbc3e | Consumer CI security and reliability | Document task-history exclusion | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| c554844662c007d22f315cd2375ad9de7f9b89a5 | Consumer CI security and reliability | Fix stable publisher self-test variable expansion | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| bb267d956877d5f2eb4faaa38cbf4399841fd5dc | Consumer CI security and reliability | Support multiple caller references per workflow | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| d18e7dccaed939baa57b97d03eeff4e5ad28a4cd | Consumer CI security and reliability | Require scheduled consumer refresh | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| 6029d067272095d8941a1c4687bc0e608966129f | Consumer CI security and reliability | Verify scheduled consumer refresh contract | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| e03b6dee8f0a6c8532eefd9994b7de5b8f6ce808 | Consumer CI security and reliability | Create migration PRs from stale callers | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| cf4d814109ed4d1a65577afc81dd0dab236df31c | Consumer CI security and reliability | Verify stale caller migration path | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| ce70829ae497982fd6d7ad2572cb54418d3db93e | Consumer CI security and reliability | Run migration PR creation after stale refresh failure | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| 2f6975962403117929eba5fd8a4b1d5d1c67e3f1 | Consumer CI security and reliability | Verify migration PR execution after refresh failure | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| 6a4a83a313be147425fddc805336ad73b7e7f701 | Consumer CI security and reliability | Avoid pin updates on cancellation | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| d5b6afb84eb7d9263ce7b06680982449be6b42c3 | Consumer CI security and reliability | Verify non-canceled migration execution | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| 6f325ddd80d34d7900468bd8f7e88ee580f0d133 | Consumer CI security and reliability | Document stale caller migration recovery | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| 91e4e857037211d131466c7e58fbc825bed56bbb | Consumer CI security and reliability | Quote non-canceled migration condition | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| 022f81c449e51d5bd5a1ae3eaad402bb7d94c216 | Consumer CI security and reliability | Verify quoted non-canceled migration condition | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| 8c83d308960751bd9583721d35db0e71ca92a298 | Consumer CI security and reliability | Quote workflow expression in shell assertion | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| c645783018c56f190183a03b14d6c2728643f1bb | Consumer CI security and reliability | Simplify migration contract assertion | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| a27e800fd4ea80f0b4cb285d54b82739caae1821 | Consumer CI security and reliability | Clarify generated pin validator log | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| 8e5ebf9c9f513b78e7470dc15b6f6fa26452b2c5 | Consumer CI security and reliability | Reject excluded dev push filters | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| debea96754a4406708a93247c214a24681129be2 | Consumer CI security and reliability | Reject excluded dev push filters | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| 988fa6df28914176e2bc724138acb68480596ddb | Consumer CI security and reliability | Record task mappings | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| bcc002a6c15f1f46520b9e2421d5bdca66152551 | Consumer CI security and reliability | Preserve stable migration after stale validation | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| 40c729101ebbcf23c9d61b6e559729a927d73c48 | Consumer CI security and reliability | Preserve stable migration after stale validation | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| 6fc3bf12a0c9c2bdfe66974b05d8521a500e12e9 | Consumer CI security and reliability | Preserve stable migration after stale validation | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| 7512d29a810ac0220e1ec714ef7c94aa00e7969a | Consumer CI security and reliability | Record migration recovery mappings | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| 87233b4c387286d1d94fcd271856eb294f778a7f | Consumer CI security and reliability | Skip consumer default-branch post-merge validation | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| f9429fe02d0991811cf74a5453d3026aa42e074e | Consumer CI security and reliability | Skip consumer default-branch post-merge validation | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| 8bf86defeb725b0511a43803261a6a58b5bd4176 | Consumer CI security and reliability | Identify current consumer base in stale notices | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| 0a7ee6bfbee084497da30ccd78285bc039db871b | Consumer CI security and reliability | Document the one-time stable workflow migration | Preserve this historical implementation commit and map its task subject to the canonical subtask. |
| eda9e6341848e871d2ab484fe8f2628878d253ff | Consumer CI security and reliability | Enforce current Harness freshness | Preserve the exact branch commit; its subject contains placeholder wording, so permit it only through this explicit SHA mapping. |
| 46ae19f349d1979396f65d4240416ed6b21e3d88 | Consumer CI security and reliability | Test stale and current revisions | Preserve this historical commit subject; its detail contains placeholder wording, so accept it only through this exact SHA mapping. |


## Follow-up request — manual, context-first Harness refresh

**Original request**

"Ensure the harness repo instructs to do exactly this. We don't need auto-silent harness updates. You must bump into the pr check fail before you manually update the harness on dev and all based on dev prs. It's a strict requirement to be updated with latest harness"

**Scope and constraints**

- Remove automatic client-side Harness pin advancement and generated pin-update PRs.
- A PR based on `dev` must fail its required Harness freshness check when its committed Harness revision is not the current required Harness revision.
- A freshness failure is a hard stop: update the consumer branch and Harness pin manually, rebuild the exact work context, read the updated Harness instructions and workflows, apply changed requirements, then rerun validation.
- After Harness changes are integrated into Harness `dev`, update the consumer's `dev` pin through its normal reviewed PR process and refresh every open PR based on consumer `dev` before implementation resumes.
- Never update the submodule, reusable-workflow ref, or working context silently in CI. CI reports the stale revision and fails; the agent owns the explicit update and reread.
- Keep Harness reusable workflow execution revision-bound. Do not use a mutable `@stable`, `@dev` or `@main` reference as a substitute for a reviewed consumer update.

**Acceptance criteria**

- Harness root instructions and canonical consumer integration guidance state the manual context-first refresh procedure.
- Consumer CI does not mutate the Harness gitlink, rewrite reusable-workflow refs, create pin-update PRs or silently select a newer Harness work context.
- Every non-draft PR validation compares its pinned Harness revision against the required current Harness revision and fails with an actionable freshness diagnostic when stale.
- A Harness change merged to Harness `dev` causes the consumer `dev` check and every open consumer PR based on `dev` to fail freshness until manually refreshed.
- The update procedure requires merging the latest consumer `dev` into each affected PR, updating the Harness gitlink and immutable workflow SHA, rebuilding the exact-head work context, reading the updated mandatory instruction set and applying new rules before implementation resumes.
- Regression tests prove stale PR failure, exact-current pin success, no automatic mutation and no generated pin PR path.
- A real consumer integration validates the manual refresh lifecycle; all required checks pass before the PR is marked ready.

**Ordered subtasks**

- [x] Require manual Harness refresh | Define the strict context-first policy in canonical Harness instructions.
- [x] Remove automatic client pin updates | Remove stable-channel mutation and generated pin PR behavior from reusable consumer CI.
- [x] Enforce current Harness freshness | Fail consumer PR checks when the pinned Harness revision is stale against Harness dev.
- [ ] Test stale and current revisions | Cover exact-current pins, stale pins, workflow refs and no-mutation behavior.
- [ ] Migrate consumer integration | Update Resume Builder dev and every open dev-based PR manually.
- [ ] Verify context-first recovery | Prove the agent must reread changed Harness rules before resuming implementation.
