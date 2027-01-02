# Consumer CI security and reliability

## Original request

Reconstruction from the user's request: harden the reusable consumer workflow against target-controlled execution and verify its revision-bound evidence in a real consuming repository.

## Severity

Substantial

## Priority

P0 - Critical security and revision-integrity acceptance; it blocks dependent review-workflow acceptance.

## Context and constraints

- Keep the reusable workflow usable by unrelated consuming repositories.
- Do not expose credentials or mutable validation evidence to target-controlled commands.
- Preserve the tested target revision and Harness revision in generated reports.
- Keep the CI resource model simple and avoid duplicate workflow runs.
- The exact `main` → `dev` synchronization PR is the operation that imports current `dev` into the source branch's merge candidate; do not treat the target-side Harness changes as a stale feature branch.
- Full validation is a pre-merge gate; do not require redundant validation runs after merging into protected long-lived branches.
- PR #1 dependency and real-consumer runtime acceptance are satisfied by Resume Builder PR #38.
- Exact-head hosted validation of PR #7 and PR #10 passed on the restored event-driven Harness CI; the real-consumer acceptance run is recorded below.

## Acceptance criteria

- Target-controlled overlay commands run in a container that mounts only the target workspace; host runner temp, command files, credentials and mutable Harness evidence are inaccessible.
- Consumer artifacts identify the exact target commit, PR base/head, selected Harness workflow SHA and target's pinned Harness gitlink.
- A real consuming repository successfully exercises the non-draft full-validation lifecycle defined by the [consumer CI contract](../../../tools/harness/integration/README.md#reusable-target-ci) before merge; no post-merge CI run is required.
- That runtime run also verifies the ready-transfer repetition handoff tracked by the archived consumer CI lifecycle task.
- Exact current `main` → `dev` synchronization PRs retain all validation except commit-subject checks for already-validated main history; stale/non-current synchronization heads are not exempt.
- For that exact synchronization PR only, the target-base Harness-path freshness comparison is not applicable because the merge candidate already includes current `dev`; the selected Harness revision must still equal current Harness dev, and every other validation remains active.
- Scheduled stale-PR scanners must apply the same exact-ref rule: skip only a current same-repository configured synchronization PR; stale sync refs and ordinary feature PRs remain subject to freshness failures.
- Clarification: the exact sync PR still validates the current merge candidate and current Harness dev revision; only the target-base path-diff check is inapplicable because that PR's purpose is to bring the current target branch into the merge candidate.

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
- [x] Remove draft restoration | Keep failed validation as a required-check failure; leave PR readiness under user control.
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
- [x] Exempt exact sync from target freshness | Skip only target-base Harness diff for exact current main-to-dev PRs.
- [x] Skip exact sync in stale PR scans | Exclude only current same-repository synchronization PRs from target-base stale detection.
- [x] Implement sync freshness exception and bootstrap docs | Wire the validated classifier into freshness gates/scanners and document the safe first stable-channel migration.
- Behavior tests exercise exact sync, stale sync and feature PR outcomes; no new source-literal presence assertions are used.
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

- Current consumer PR #16 confirms the remaining gap: after its source/target pair is verified as exact `main` → `dev`, `check_harness_freshness.sh` still compares the intentionally older `main` head against newer `dev` and blocks on `.harness` / consumer caller changes. The merge candidate is based on current `dev`; this exception must skip only that target-base path comparison while retaining the selected-Harness-vs-current-dev check and all PR validation.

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

- PR #2: original reusable consumer-CI implementation; depends on PR #1.
- PR #7: revision-manifest persistence and work-context evidence gate; hosted revalidation follows Task 09.
- PR #10: remote credential redaction on the intended -v2 branch; supersedes PR #8.
- Manual Harness refresh and strict consumer freshness: [PR #155](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/155), targeting `dev`.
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
| 98bfe80951051afb3c4350de41bf117888911461 | Consumer CI security and reliability | Record PR allocation | Preserve the PR-allocation update commit after its temporary duplicate task label was removed. |
| 77291849ef5170fd46f56d943ecece79756884a2 | Consumer CI security and reliability | Capture merge-candidate base validation defect | Preserve the first task-record commit and map its subject's follow-up label to the canonical captured-defect subtask. |


## Progress

- Exact-sync freshness, stale-scanner behavior and the stable-channel bootstrap documentation are complete.
- The branch was refreshed from current `dev` after the branch-routing and behavior-focused test standards merged. The updated workflow and standards were reread; regression coverage is behavior-based.


## Follow-up request - manual, context-first Harness refresh (2026-12-26)

### Original request

> The idea of auto-updating the harness on client is in blocking pr before the agent working on it updated its own context with new harness logic. Ensure the harness repo instructs to do exactly this. We don't need auto-silent harness updates. You must bump into the pr check fail before you manually update the harness on dev and all based on dev prs. It's a strict requirement to be updated with latest harness

### Scope and constraints

- Remove automatic consumer Harness gitlink/caller updates, generated pin-update PRs and mutable stable workflow-channel advancement.
- Consumer .harness gitlinks and every Harness reusable-workflow caller must use the same exact immutable commit SHA.
- Every consumer validation must compare its selected Harness workflow SHA and committed gitlink with the freshly fetched current Harness dev head; stale revisions fail closed.
- Harness repository freshness checks trigger on PR opened, synchronize, reopened and ready-for-review events for every PR targeting dev, excluding only the exact configured main-to-dev synchronization PR.
- Keep the exact configured same-repository main-to-dev synchronization exception narrow: it may skip only target-base path comparison when exact refs and SHAs match current remote refs. It must never bypass exact Harness dev freshness.
- The canonical consumer workflow example must contain a local pin gate that checks current Harness dev independently of the pinned reusable workflow. Dev-push and scheduled scan-only runs must still notify every stale open PR when that local gate fails.
- A freshness failure is a hard stop. Manually update consumer dev and every open PR based on it, rebuild exact-head work contexts, reread changed instructions/scripts, apply the new rules, and only then resume.
- Do not mutate PR draft/ready state automatically. Review, readiness and merge remain user-controlled.
- Do not change consumer repository pins or branches until the Harness policy is merged and the consumer migration is explicitly reviewed.

### Acceptance criteria

- No consumer CI step creates/updates a Harness pin PR or advances a mutable stable channel.
- No generated pin-update branch, validation helper or release-time stable-tag advancement remains.
- The reusable workflow and committed gitlink must match each other and the exact current Harness dev SHA.
- The local consumer gate runs before the pinned reusable workflow and checks the merge candidate for PR events; the reusable workflow independently enforces current-dev freshness and exact-sync classification.
- Exact synchronization PRs skip only the target-base comparison; a newer Harness dev revision still fails them.
- A failed freshness check explains the manual update, context rebuild and instruction reread required.
- Dev pushes and scheduled scans continue to publish stale-PR failures even when the local gate blocks normal validation.
- Stale scanners are read-only with respect to PR draft/ready state.
- Behavior tests cover stale/current revisions, exact sync, ordinary PRs, forks, notifications and fail-closed paths.
- Consumer migration remains a separate reviewed follow-up after this Harness policy is merged.

### Ordered subtasks

- [x] Capture manual refresh request | Record this exact request, scope, constraints and acceptance criteria before implementation.
- [x] Remove automatic client pin updates | Remove generated pin PRs and mutable stable-channel advancement.
- [x] Enforce exact current Harness dev pin | Require the gitlink and reusable workflow SHA to equal current Harness dev.
- [x] Preserve exact main-to-dev sync exception | Skip only target-base comparison for the exact current same-repository sync PR.
- [x] Add consumer-local freshness gate | Check live Harness dev before invoking the pinned reusable workflow.
- [x] Trigger freshness on every dev PR event | Run on opened/synchronize/reopened for every non-sync PR targeting dev.
- [x] Update context-first recovery guidance | Require manual refresh of consumer dev and every open PR based on it.
- [x] Test stale and current revisions | Exercise behavior, exact sync, stale PR notifications and fail-closed paths.
- [x] Align event-specific PR gates | Keep freshness on opened/synchronize/reopened; run PR format checks on pushes, ready and edits.
- [x] Skip post-merge PR validation | Treat closed or merged PR payloads as no active PR context.
- [x] Resolve PR event number fallback | Use the payload number when the nested PR object is absent; keep push-branch lookup.
- [x] Keep PR readiness user-controlled | Remove CI/release automation that changes draft state; rely on required check gates only.
- [x] Allow exact-dev maintenance refreshes | Skip source-head merge-tree validation only for exact current dev into a feature base; retain proposed-tree validation.
- [x] Route dev pushes as scan-only | Keep stale-PR notifications and release-table validation; skip all post-merge repository validation on dev pushes.
- [x] Harden exact-dev refresh classifier | Require full matching SHAs and a nonempty feature base; print normal newline diagnostics.
- [x] Test dev push routing | Cover dev pushes, feature pushes, pull-request events and protected main pushes by behavior.
- [x] Align freshness wording with current dev | Remove stale stable-channel terminology from consumer freshness logs, tests and integration documentation.
- [x] Validate exact-head CI | Pass commit, workflow, fast and full PR checks on the final exact head.
- [x] Record PR allocation | Link the active draft PR before running its stale-context gate.
- [ ] Migrate consumer integration | Update consumer pins and open dev-based PRs only after this Harness policy is merged and reviewed.


### Freshness-gate evidence

- PR #155 failed Harness freshness on its opened event because its branch did not yet include the latest dev instructions.
- The updated P1-5 task, root README and workflow handoff were reread before synchronizing the branch.


### Subsequent freshness-gate evidence

- After the first synchronization, Harness dev advanced again. The dev-push stale scanner marked PR #155 Harness freshness failed before this second synchronization.
- Read the new P1-2 task and updated PR commit-range validator; the merge preserves the exact GitHub Actions bot-owned one-shot commit exemption and user-authored negative case.


## Follow-up finding - merged PR event revalidated after merge (2026-12-26)

The stable-promotion PR #141 produced a delayed validation run after it had merged. The workflow reused the closed PR payload as active context, then the commit-range checker correctly rejected the now-empty range because all commits were already reachable from the updated base. This left the required `validate` check failing on the former `dev` head after successful promotion.

Acceptance criteria:

- Closed or merged PR payloads resolve to no active PR context and skip PR commit/body validation.
- Open PR events retain the existing ready/edit gate behavior.
- Branch pushes still resolve and validate an associated open PR.
- Behavior tests cover open, closed, merged and push-associated PR contexts.


Verification - post-merge PR context:

- Exact-head push CI [run 51964693052](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51964693052) passed, including workflow-definition validation, PR-context behavior tests, fast repository checks, repetition review and exact-head snapshot creation.
- Full repository validation was skipped because PR #155 remains a draft; it runs after the user marks the PR ready.


## Follow-up finding - exact-dev maintenance refresh rejected by source-head merge-tree check (2026-12-26)

The manual refresh PR #158 uses the exact current `dev` head as its source and the existing P0 feature branch as its target. The source head is itself a `main` → `dev` merge commit; it is not a merge into the feature target, so the source-head merge-tree checker cannot identify a target-side parent and rejects the refresh. The GitHub proposed merge candidate is a separate merge into the feature branch and must remain checked.

Acceptance criteria:

- Skip source-head merge-tree validation only when the PR head SHA equals the freshly fetched current `dev` head and the base is neither `main` nor `dev`.
- Continue validating the proposed merge tree against the exact feature base for every PR.
- Preserve source-head merge-tree validation for all other feature PRs and existing cross-branch promotion/synchronization behavior.
- Behavior tests cover exact current-dev refreshes, stale source heads and protected base branches.


## Follow-up finding - PR readiness must remain user-controlled (2026-12-26)

The Harness CI workflow converts a ready PR back to draft after full validation fails. The reusable consumer CI workflow does the same, and the stable release publisher converts ready dev-target PRs to draft while waiting for main-to-dev synchronization. These automated state mutations override the user's review decision and rely on PR write permission; the CI log already showed the mutation failing because the integration lacks that permission.

Acceptance criteria:

- Remove all CI/release workflow steps and helper scripts that change PR draft/ready state.
- Remove the unused stable-promotion PR-pause helper and its tests.
- Reduce PR permissions that were needed only for draft-state mutation.
- Keep failed validation as a failing required check; keep the dev synchronization gate as the merge blocker.
- Workflow contract checks fail if PR-state mutation is reintroduced.
- Update the session workflow to state that the user owns readiness transitions and CI/release workflows never change them.


Verification - PR readiness ownership:

- Exact-head push CI [run 51965954413](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51965954413) passed, including workflow-definition validation and fast repository checks.
- Full validation was skipped because PR #155 remains draft; no workflow changed its draft/ready state.


## Follow-up finding - PR event payload omitted the nested pull-request object (2026-12-26)

The refresh PR #158 validation event reached the workflow without `context.payload.pull_request`. The resolver treated `context.ref` (`refs/pull/158/merge`) as a branch name, searched for an open PR with that head ref, and returned no PR context. As a result, the commit/body/merge-tree gates were skipped even though the PR was open.

Acceptance criteria:

- For PR events with no nested pull-request object, resolve the PR through the root payload `number` and the read-only Pull Requests API.
- For push events, continue resolving an associated open PR from the pushed branch name.
- Do not treat `refs/pull/*` as a branch name.
- Closed/merged PRs still resolve to no active PR context.
- Behavior tests cover nested payload, root-number fallback, push lookup and closed/merged cases.


### Verification - scan-only routing and exact-dev refresh (2026-12-26)

- Exact-head push run [51969970966](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51969970966) passed workflow-definition validation, fast and full adapter suites, behavior tests for PR context and both event routers, merge-tree classifier self-tests, repetition review, patch-applier contract and exact-head snapshot creation.
- Harness version lifecycle validation [51969970975](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51969970975) passed.
- Dev pushes now run stale-PR notification and release-table checks only; repository validation steps are skipped on protected long-lived branch pushes.


## Follow-up request - dev-first refresh and accurate work-context provenance (2026-12-27)

### Original request

> Automatically update the Harness pin in consumer dev first. Then observe the CI failure and read the new instructions from the updated Harness. Correct?

### Scope and constraints

- The agent proactively refreshes the consumer `dev` branch first when Harness `dev` advances. Create a focused, reviewed consumer PR that updates the gitlink and every reusable-workflow caller to the exact current Harness `dev` SHA; do not wait for an existing feature PR to fail before refreshing consumer `dev`.
- This is agent-managed dev-first maintenance, not a CI-driven pin updater. Do not silently mutate pins, generate pin-update PRs from CI, or use mutable refs.
- After the consumer dev pin PR merges, the consumer dev-push stale-PR scan must expose failures on feature PRs still carrying the old Harness context. Do not refresh those feature branches before their freshness failure is observed.
- After each feature PR fails, stop implementation, read the failure and changed paths, rebuild its exact-head work-context package, read the package index/manifest and all changed Harness/consumer instructions, then refresh that PR branch and rerun validation.
- The consumer repository requires `Harness freshness` for PRs targeting `dev`. Harness itself requires only `validate` on `main` and `dev`; its own `Harness freshness` scan is advisory, not a required status check.
- Work-context packaging must identify the actual selected Harness source ref. CI selects the exact current `dev` commit, but the current manifest and package index hardcode `main` even when that exact commit is from `dev`.
- Preserve the exact selected commit and pinned gitlink fields. If an explicit commit is supplied without a source ref, do not falsely label it as `main`.

### Acceptance criteria

- The canonical session workflow and consumer integration guide specify the dev-first refresh sequence above.
- The guides distinguish required status-check ownership: consumer `Harness freshness`; Harness `validate` only.
- `create_work_context.sh` accepts an explicit Harness source ref and records it accurately in the manifest and generated package index.
- Consumer CI passes `dev` with its exact selected Harness workflow SHA.
- Manual default packaging still selects `origin/main`.
- An explicit commit with no supplied source ref is represented without a false branch claim.
- Behavior tests cover default-main, explicit-dev and explicit-commit-without-ref packages, including manifest and index metadata.
- The exact consumer work-context artifact reports Harness `dev` when the selected workflow SHA is current dev.
- Harness fast/full checks, workflow validation, work-context tests and version lifecycle checks pass on the exact PR head.

### Ordered subtasks

- [x] Capture dev-first refresh and provenance | Record this clarification, the metadata defect, owners, dependencies and acceptance criteria.
- [x] Correct dev-first refresh order | Update the canonical session and consumer integration procedures.
- [x] Clarify required check ownership | Require consumer freshness only; keep Harness `validate` as its own required gate.
- [x] Add Harness source-ref metadata | Record the actual selected ref in work-context manifest and index.
- [x] Pass dev ref from consumer CI | Pair `--harness-ref dev` with the exact selected workflow SHA.
- [x] Test work-context provenance | Cover default main, explicit dev and an unlabelled exact commit by behavior.
- [x] Validate exact PR head | PR #168 exact-head full CI and version validation passed.

### Evidence at discovery

- Klawing PR #7 used Harness workflow/gitlink commit `c7d15abc3cee4a905927ead3d385c970916a27ed`, equal to current Harness `dev`.
- Its generated work-context manifest recorded the correct target commit, selected Harness commit and pinned gitlink, but hardcoded `harness.branch = main`.
- Harness `main` was `00c976356f1d42c354ca5ee7bdce1910238c4edf`, while `dev` was `c7d15abc3cee4a905927ead3d385c970916a27ed`; the label was therefore objectively wrong.
- The current integration guide and session workflow say to wait for a consumer freshness failure before updating consumer `dev`; this follow-up clarification supersedes that ordering.
- The current integration guide also says Harness itself must require `Harness freshness`; this conflicts with the owner decision that Harness requires only `validate`.

### PR allocation

- Branch: `P0-4-work-context-provenance-and-dev-first-refresh`
- Base: `dev`
- PR #168 targets `dev` from `P0-4-work-context-provenance-and-dev-first-refresh`; keep it Draft until exact-head full validation passes.


## Follow-up finding - freshness check can pass with missing current Harness SHA (2026-12-27)

A real Klawing PR #26 validation run published a green required `Harness freshness` check, but its output contained `CURRENT_HARNESS_SHA=undefined`. The workflow step reads `process.env.HARNESS_CURRENT_SHA` without declaring that variable in the step's `env` block. It also decides success from `REFRESH_OUTCOME` alone, so missing revision evidence does not fail closed. Klawing's `MainProtect` ruleset then rejected merge with `Required status check "Harness freshness" is expected`, despite the green check-run.

### Scope and acceptance

- Pass `steps.refresh.outputs.harness_current_sha` explicitly to the publishing step.
- Publish success only when refresh succeeded and all required revision fields are non-empty and internally consistent.
- Route scheduled/dev-push stale-PR scans through the same commit-status context; preserve the last validated base and Harness revisions in its compact status description.
- If current Harness SHA is absent, publish a failed freshness check with a clear diagnostic; do not report success.
- Preserve stale/failed refresh behavior and prior evidence marker handling.
- Extract the publishing decision into a small testable helper if needed; behavior tests must verify check create/update outcomes, not source-string presence.
- Test complete valid evidence, missing current Harness SHA, failed refresh, and updating an existing check.
- Run focused behavior tests, Harness fast CI, workflow validation and ready-only full validation; verify the resulting check is accepted by a real consumer ruleset.

### Ordered subtasks

- [x] Capture freshness-check evidence defect | Record the missing environment value, false-success path and real consumer merge rejection.
- [x] Fix and test freshness check evidence | Pass current Harness SHA and fail closed on missing or inconsistent revision evidence; add behavior coverage.

- [x] Validate exact Harness PR head | PR #194 exact-head full CI and version validation passed.
- [x] Verify real consumer required check | Superseded by the fresh-check-run follow-up below; consumer acceptance remains pending there.
- [x] Merge fix to Harness dev | PR #194 merged to `dev`; the later fresh-check-run follow-up tracks remaining consumer acceptance.

### PR allocation

- Branch: `P0-0-fix-freshness-check-evidence`
- Base: `dev`
- PR: #223.

## Follow-up finding - real consumer still rejects the successful freshness check (2026-12-27)

Klawing PR #28 is an exact `main` → `dev` synchronization PR. Its current `Harness freshness` check-run (161170556202) is completed successfully and records the exact current target base `506a502764db679c22d9d0f33c7bfad7dd25332e` and Harness dev `a701a97c1acfd874e25fb62870cdfaff16b3f706`. All other required PR checks also pass, but GitHub still rejects the merge with `Required status check "Harness freshness" is expected.`

The publisher updates the same completed check-run in place across repeated PR events. The check-run remains attached to its original check suite (140923641262), while later check suites for the same PR/head are created without a new `Harness freshness` run. A separate consumer feature PR #29 created its freshness check-run on its initial validation and merged successfully. This supports-but does not yet prove-the hypothesis that updating a completed check-run from an older suite is not sufficient for the consumer's required ruleset.

### Correction to previous PR allocation

- The previous follow-up was implemented and merged as PR #194 (`4ca11029f3648b0276d5a972cb320d5e6ca0b657`). It fixed missing/inconsistent revision evidence and added behavior tests, but the planned real-consumer ruleset verification remains incomplete. The earlier `PR: pending creation` line is historical and is superseded by this correction.

### Scope and acceptance

- Publish a new `Harness freshness` check-run for each PR validation attempt, with a unique external ID tied to the PR, workflow run and attempt. Do not reuse a completed check-run from an earlier check suite.
- Preserve the previous evidence marker in a new failed check when refresh fails; the newest check-run must represent the newest validation attempt.
- Keep fail-closed SHA validation and the exact synchronization-PR exception unchanged.
- Behavior tests cover first publication, a second attempt with an existing completed check, failed refresh with prior evidence, unique run identity and latest-run outcome.
- Verify the new check-run is recognized by Klawing `MainProtect` on exact PR head #28; merge must succeed without bypassing ruleset protection.

### Ordered subtasks

- [x] Publish a fresh check run per validation attempt | Create a new uniquely identified check-run instead of updating a completed prior-suite run.
- [x] Validate exact Harness PR head | Run focused behavior tests, fast CI, workflow validation and ready-only full validation.
- [ ] Verify real consumer required check | Confirm the newest check-run satisfies Klawing `MainProtect` on the exact PR head after the Harness dev refresh is consumed.
- [x] Merge fix to Harness dev | PR #205 merged to `dev` after exact-head full CI; the adjacent consumer-verification item remains pending.

### Current PR allocation

- PR #205: https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/205 - fresh required check-run per PR validation attempt.

### Consumer-verification sequencing

The new publisher cannot be exercised by Klawing while it remains only on this Harness feature branch: Klawing's freshness gate requires the exact current Harness `dev` SHA. Merge this validated fix to Harness `dev`, then immediately refresh Klawing `dev` and verify PR #28's real required-check acceptance. Do not promote Harness to `main` until that consumer verification passes.


## Merged Harness fixes and remaining consumer gate (2026-12-28)

- The earlier dev-first provenance follow-up merged as PR #168; exact-head full CI run #52082558669 and version validation run #52082558657 passed.
- PR #194 merged to `dev`; exact-head full CI run #52114959249 and version validation run #52114959220 passed.
- PR #205 merged to `dev`; exact-head full CI run #52162513617 and version validation run #52162513685 passed.
- The remaining blocker is consumer-side acceptance: refresh Klawing `dev` to the merged Harness `dev` and verify that the newest `Harness freshness` check satisfies Klawing `MainProtect` on PR #28. The latest `Verify real consumer required check` subtask remains unchecked; no Harness `main` promotion is authorized by this task.


## Follow-up finding - required freshness check remains expected across check suites (2026-12-29)

### Request and observed state

Request reconstruction: resolve the required `Harness freshness` status so Klawing PR #35 can merge through its existing protected ruleset, then continue the authorized merge sequence.

Klawing PR #35 head `cfc64ba72f38ac94a7b31a23f97d5e105abc71d3` has nine successful check runs, including a successful `Harness freshness` check from GitHub Actions integration 15368. Its check run belongs to suite `141447472876`, while the later Repository CI run belongs to suite `141447490085`. The exact head's commit-status endpoint reports `pending` with zero statuses. Klawing ruleset `MainProtect` requires context `Harness freshness` from integration 15368 and rejects the merge as expected.

The current publisher creates a new check run through `github.rest.checks.create` using the workflow's `GITHUB_TOKEN`. Unique check-run IDs per attempt (introduced by PR #205) still allow GitHub to associate the manually created run with an earlier check suite. The required check therefore remains absent from the latest suite.

### Scope and acceptance

- Publish the required `Harness freshness` result as a commit status using `github.rest.repos.createCommitStatus`, with exact PR head SHA and context.
- Preserve the fail-closed revision-evidence decision and concise success/failure diagnostics.
- Preserve previous successful evidence markers in a failed status description or workflow-owned log evidence where useful; do not depend on check-run output fields.
- Remove manual check-run creation and check-run lookup from this publisher.
- Grant `statuses: write` in the reusable workflow and the consuming caller's reusable-workflow job.
- Update the canonical consumer integration guide and caller example to include the required permission.
- Behavior tests cover valid success, failed refresh, missing/invalid SHA evidence, tested/current Harness mismatch, exact PR head SHA, exact context, repeated attempts updating the same status context, refusal to publish without a valid PR head, and stale-scan suppression when a newer status arrives during comparison.
- Verify on Klawing PR #35 that the commit-status endpoint contains the required context from integration 15368 and that `MainProtect` accepts the exact head without bypass.

### Ordered subtasks

- [x] Capture status-publisher defect | Record the stale-suite evidence, required context and current publisher behavior.
- [x] Migrate stale-PR scan publisher | Publish scanner outcomes through the same commit-status context and preserve prior revision evidence.
- [x] Publish freshness as commit status | Replace manual check-run creation with a commit status on the exact PR head.
- [x] Grant reusable status-write permission | Grant status publication and lookup in the reusable workflow.
- [ ] Grant consumer caller status permission | Pass statuses: write from the consuming workflow job.
- [x] Update consumer integration contract | Document the status permission in the canonical guide and example.
- [x] Test status publication behavior | Cover success, failure, evidence validation, repeated attempts and scanner writes.
- [ ] Validate Harness PR head | Pass focused tests, workflow validation, fast checks and ready-only full validation.
- [ ] Refresh Klawing PR #35 | Pin the merged Harness dev SHA and grant the caller permission.
- [ ] Verify MainProtect accepts PR #35 | Confirm the required status is recognized and merge normally.

### Pull-request allocation

- Branch: `P0-0-fix-freshness-status-publication`
- Base: `dev`
- PR: pending creation.



## Follow-up finding - refreshed consumer PRs fail merge-candidate base validation (2026-12-29)

### Request and observed state

Request reconstruction: correct the reusable consumer CI merge-candidate validation so a PR branch refreshed with the current target branch passes the exact parent check, then refresh and validate the affected Klawing PRs.

Klawing PR #34 and PR #36 both contain a merge from the current Klawing `dev` head `2b657380fe2d24c6223de990f31abde164c9e8db`. Their GitHub PR event still reports the older base SHA `db164c9c1b9d4bd7ffe793712cab79b7dcfb5668`. The reusable workflow correctly resolves the live target base as `current_base_sha`, but compares merge-candidate parent 1 with the stale event value `PR_BASE_SHA`. Both PRs therefore fail at `Select exact reusable-workflow revision and pinned nested modules` despite passing Harness pin freshness.

The Harness dev revision at discovery is `8dd8dc8b077d4ccf2518227273c9a6b86dd3cb19`. The current Harness CI and version-validation runs on that exact dev head passed. Klawing PR #34 DesignDocs validation passed; both reusable-workflow jobs fail on the same parent comparison.

### Scope and constraints

- Compare merge-candidate parent 1 with the freshly resolved `current_base_sha`.
- Keep parent 2 strictly equal to `PR_HEAD_SHA` and require exactly two parents.
- Keep `PR_BASE_SHA` as the event-time base for commit-range validation and revision evidence.
- Extract the parent contract into one reusable Harness utility and cover it with temporary-Git-repository behavior tests.
- Add the behavior test to the fast Harness adapter, document the utility in its canonical README and update the Harness architecture ownership map.
- Preserve synchronization-PR classification, Harness freshness, commit-range checks and every other consumer validation gate.
- Do not change Klawing gameplay or design content. Refresh the affected consumer PRs only after this Harness fix is merged to dev.

### Dependencies

- Existing owner: [Consumer CI security and reliability](README.md).
- Git with temporary repository support and Bash.
- The consumer checkout must have fetched the current target base ref before the helper runs.
- Klawing PR #34 and PR #36 are the real-consumer regression cases.

### Acceptance criteria

- A valid two-parent merge candidate passes when its first parent equals the live current base, even when the event-time base SHA is older.
- Wrong base parent, wrong PR head parent, single-parent commits and octopus merges fail with actionable diagnostics.
- The reusable workflow supplies `current_base_sha` and `PR_HEAD_SHA` to the helper.
- `PR_BASE_SHA` remains the event-time value for commit-range validation and revision manifest evidence.
- The regression test runs in the fast Harness adapter and passes locally and in exact-head CI.
- Workflow-definition validation, Harness fast checks, ready-only full validation and Harness version validation pass on the exact PR head.
- After merge, Klawing PR #34 and PR #36 pass the corrected parent validation using the exact current Harness pin; PR #36 remains draft while its user-owned implementation is incomplete.

### Ordered subtasks

- [x] Capture merge-candidate base validation defect | Record the stale event base, live base and two affected consumer PRs.
- [x] Add tested merge-candidate validator | Self-test passes advanced live base, stale base, wrong head, single-parent and octopus cases.
- [x] Integrate live-base validation into consumer CI | Compare parent 1 with `current_base_sha`, parent 2 with `PR_HEAD_SHA`, and retain `PR_BASE_SHA` for event-time range/evidence.
- [x] Register and document regression coverage | Added the behavior test to fast/full adapters and documented utility/ownership.
- [ ] Validate exact Harness PR head | Pass focused behavior tests, workflow validation, fast checks, ready-only full validation and version validation.
- [ ] Refresh and validate Klawing PR #34 and PR #36 | Update both branches to the merged Harness dev SHA, rebuild exact-head work contexts and verify consumer CI; keep PR #36 draft.
- [x] Record merge-candidate fix PR allocation | Opened draft PR #224 with the canonical task scope, acceptance criteria and overlap review.
- [x] Add exact SHA mapping for task-record commit | Mapped commit `77291849ef5170fd46f56d943ecece79756884a2` to the canonical captured-defect subtask without rewriting history.

### Pull-request allocation

- Branch: `P0-0-fix-consumer-merge-candidate-base-validation`
- Base: `dev`
- PR: [#224](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/224).


## Follow-up finding - target checkout removes reusable workflow source (2027-01-02)

### Request and observed state

Request: fix the consumer CI failure and continue the dependent Resume Builder work.

Resume Builder consumer run #53323163913 failed in the reusable workflow after the exact Harness workflow-source checkout. The workflow checks out its own source into `.harness-workflow/`, then checks out the target repository at the workspace root. The target checkout uses the default `clean: true`; its cleanup removes the untracked `.harness-workflow/` directory. The next GitHub Script step therefore fails to require `.harness-workflow/.github/scripts/resolve-stable-harness-release.js`.

The same path is used by the earlier event-routing step. That step currently succeeds because it runs before target checkout; the baseline-resolution step runs after target checkout and fails. This is a workspace lifecycle defect, not a missing script in the pinned Harness revision.

### Scope and constraints

- Preserve the exact reusable-workflow source checkout and its revision binding.
- Preserve target checkout with recorded submodules and full Git history.
- Ensure target checkout cannot delete the Harness workflow source directory.
- Keep all existing target validation, pin freshness, evidence and isolation gates unchanged.
- Add a regression test that exercises the workflow's source-preservation contract, not a brittle test for arbitrary source wording.
- Keep this fix in Harness, the canonical owner of the reusable workflow. Consumer repositories should not duplicate Harness scripts or work around the path.

### Acceptance criteria

- The exact Harness workflow source remains available at `.harness-workflow/` after target checkout.
- Baseline resolver and subsequent workflow steps can load their scripts from that directory.
- Regression coverage fails if the target checkout is configured to clean the workspace after the Harness source checkout without an equivalent safe preservation strategy.
- Existing workflow-definition validation and all Harness fast checks pass.
- Exact-head full validation and version validation pass before merge.
- A real Resume Builder consumer run generates its paired work-context artifact and completes preflight.

### Ordered subtasks

- [x] Capture checkout-lifecycle failure | Record exact run and source/target checkout ordering.
- [x] Record implementation progress | Preserve the exact task mapping for the implementation commit.
- [x] Preserve Harness workflow source during target checkout | Disable destructive cleanup on the target checkout and verify both required Harness scripts remain present immediately afterward.
- [ ] Add regression coverage | Verify the workflow source preservation contract.
- [ ] Validate exact PR head | Run focused tests, workflow validation, fast checks and ready-only full CI.
- [ ] Refresh Resume Builder consumer pin | Update the target gitlink and reusable callers to the current Harness dev revision in a focused target PR.
- [ ] Resume GoITeens general-resume PR | Refresh PR #81 and pass exact-head paired preflight and full CI.

### Pull-request allocation

- Branch: `task/consumer-ci-workflow-source-preservation`
- Base: `dev`
- PR: pending.

| 9a80afdab9fc4293982a9b3678a362394702580e | Consumer CI checkout source preservation | Preserve Harness workflow source across target checkout | Kept the separately checked-out reusable workflow source outside target checkout cleanup and added an immediate post-checkout file-presence gate. |
| cec9dfcd975a7837571ebc78620ae5020d6642ed | Consumer CI checkout source preservation | Record implementation progress | Recorded the implementation commit's exact mapping and completion state without rewriting earlier commits. |
