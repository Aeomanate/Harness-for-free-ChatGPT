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
