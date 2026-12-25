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

## Additional user request — release-driven pin refresh and stale PR enforcement

> "Let's change that. Make a PR for harness to enable for any consumer auto-update of the harness pin not from referencing to the main. It must be a pr which is merged to the main, and older prs should be updated to allow ai be updated with new instructions and scripts. But even though auto update can merge to dev directly, you must be notified somehow about it while working on the older pr. Thus, any older pr must be on the newest dev branch - and ci must fail otherwise. Thus, you'll re-read changed rules and apply them immediately."

### Scope and constraints

- Any consuming repository using the supported Harness integration can discover the newest published stable Harness release without resolving a mutable `main` branch as its release source.
- CI creates or updates a normal consumer PR for the Harness submodule gitlink; it never commits the pin directly to a protected branch and never merges that PR unattended.
- The reusable workflow itself must remain updateable for consumers already integrated with an older release; define a stable, non-`main` entrypoint and a safe migration path rather than relying on an old pinned workflow to magically execute new code.
- Preserve exact revision evidence: caller workflow revision, selected released Harness revision, current consumer gitlink and generated work-context revision must be separately recorded and verified.
- A PR targeting `dev` is valid only when its tested merge candidate is based on the current `dev` head. Missing refs, stale merge candidates and base advancement are blocking failures.
- When `dev` advances while older PRs remain open, notify each affected PR/agent and publish a failing base-freshness check on its head; the next agent action must refresh the work context and reread changed Harness and consumer instructions before continuing.
- Keep full validation as the pre-merge gate; do not add redundant post-merge validation to protected branches.
- Preserve existing task/commit mapping, branch policy, draft ownership and user-controlled merge authority.

### Dependencies

- Existing release/version publication and immutable Harness tags.
- Reusable consumer CI caller and the current revision-selection/work-context builder.
- Existing main/dev synchronization and synthetic merge-candidate validation.
- GitHub Actions permissions required to open/update a consumer PR, notify stale PRs and publish check results.

### Acceptance criteria

- A consumer does not need to reference Harness `main` to receive supported CI improvements after the initial migration.
- The latest stable release is selected deterministically from published releases/tags; prereleases and untrusted refs are excluded.
- A successful refresh creates or updates one dedicated pin-update PR per consumer, with the exact selected release and gitlink diff; no direct protected-branch write or unattended merge occurs.
- The PR explains that updated Harness instructions/scripts are now available and links immutable CI evidence for the selected revision.
- Existing consumers have a documented migration path that updates the reusable-workflow entrypoint and grants only the permissions needed for PR creation.
- Every PR targeting `dev` fails its freshness check when its merge base/candidate does not include the current `dev` head.
- A push to `dev` immediately marks every affected open PR with a failing freshness check and a concise notification identifying the new base revision and required refresh action.
- A refreshed PR reruns validation against the newest `dev` and selected Harness release; the work-context package exposes the new instructions before agent work resumes.
- Regression tests cover current base, stale base, missing base ref, multiple open PRs, and no-op/up-to-date pin refresh.
- The Harness PR follows the repository's feature-to-dev then dev-to-main promotion policy; it must be included in a validated development release to `main`, not pushed directly to `main`.

### Planned subtasks

- [x] Capture release-driven pin and base-freshness requirements | Record consumer update and stale-PR gates.
- [x] Define stable non-main workflow entrypoint | Ensure old consumers can receive updater improvements.
- [x] Discover latest stable Harness release | Resolve immutable tag and reject prereleases/untrusted refs.
- [x] Create or update consumer pin PR | Advance the gitlink and stable caller ref through a dedicated reviewable PR.
- [x] Enforce current dev ancestry in PR CI | Fail only when Harness-owned paths changed after the PR diverged.
- [x] Notify and fail stale open PRs on dev push | Publish per-PR check results and actionable notices.
- [x] Rebuild and reread updated work context | Require agents to apply changed instructions before further work.
- [x] Add regression coverage and migration docs | Verify release selection, permissions and stale-base behavior.
- [ ] Validate and hand off release PR | Run exact-head fast checks and version validation.


### Implementation subtasks

- [x] Add Harness-scoped freshness gate | Detect Harness-owned path changes in both repositories.
- [x] Enforce Harness-scoped PR freshness | Exempt unrelated application changes while blocking changed instructions and tooling.
- [x] Publish stable channel tag | Advance a mutable consumer channel only after a stable release is published.
- [x] Advance stable consumer channel | Wire the release publisher to update the channel after main releases.
- [x] Resolve stable Harness channel | Compare the tested workflow revision with the current stable release.
- [x] Test Harness-scoped freshness gate | Add fast/full regression fixtures for unrelated and Harness-owned changes.
- [x] Create reviewable Harness pin PRs | Generate a draft consumer PR for a newer stable gitlink.
- [x] Scope generated pin branches | Keep pin-update branches distinct by target base.
- [x] Avoid recursive pin PRs | Do not create another update PR from the generated update branch.
- [x] Validate generated pin PRs narrowly | Exempt only one generated commit changing the gitlink and stable caller references.
- [x] Update consumer template to stable channel | Add stable caller reference, write permissions and scheduled refresh.
- [x] Document release-driven consumer refresh | Define migration, generated PR and Harness-scoped freshness behavior.
- [ ] Migrate existing consumers and older PRs | Update current consumer callers to stable and refresh affected PRs after Harness release.
- [x] Preserve migration after stale validation | Allow pin PR creation and stale-PR notification when the stable SHA resolved but the old Harness freshness gate failed.

- [ ] Validate hosted release lifecycle | Verify stable tag publication, consumer pin PR creation and stale-PR notification in a real consumer.
- [x] Record implementation progress and exact subtask mapping | Preserve commit ownership for the implementation sequence.

### Refinement — Harness-scoped freshness, not blanket dev freshness

- A PR may remain based on an older `dev` when intervening changes are unrelated to Harness. Ordinary application/product changes alone must not invalidate it.
- Freshness is required when the newer `dev` changes Harness-owned content in the Harness repository, or changes the consumer's Harness integration surface (Harness gitlink, reusable-workflow caller/configuration, adapter/check scripts, generated work-context rules, Harness-specific agent instructions or standards).
- The gate must compare the PR's tested base against the current `dev` and classify the intervening changed paths using an explicit, documented ownership map. Renames/deletions and missing comparison data must be handled conservatively; an unclassifiable Harness-owned change blocks.
- If both repositories are involved, compare both the Harness release/workflow revision and the consumer integration revision. A Harness release alone must not force a consumer PR refresh unless it changes the selected supported release or the consumer's required integration contract; pin-refresh PRs handle that separately.
- Affected PRs receive a failing check and actionable notification naming the changed Harness area and the required update. Unrelated dev changes leave their freshness check passing.
- After refresh, regenerate the exact work-context package from the updated consumer head and selected Harness release, then reread all changed Harness and consumer instructions before any further implementation.

### Additional regression cases

- [x] Intervening non-Harness dev-only changes do not block an older PR.
- [x] Harness-owned Harness-repository changes block older PRs.
- [x] Consumer-side Harness integration/instruction/script changes block older PRs.
- [x] Mixed Harness and non-Harness changes block only because of the Harness portion.
- [x] Path renames/deletions and unclassifiable ownership are detected conservatively.
- [x] A no-op Harness release that does not alter consumer contract does not create unnecessary stale-PR failures.


### Additional implementation subtasks

- [x] Gate Harness PR freshness | Block stale Harness-owned changes on Harness dev.
- [x] Enforce Harness dev freshness | Run the self-repository gate on PRs targeting dev.
- [x] Notify stale Harness PRs | Publish failing checks and actionable comments after dev advances.
- [x] Test Harness repository freshness | Cover unrelated and Harness-owned development changes.
- [x] Grant scoped freshness permissions | Enable only the API permissions required for pin PRs and notifications.
- [x] Document per-PR freshness notifications | Explain scheduled checks and caller permissions.


### Final implementation mapping

- [x] Gate Harness PR freshness | Add self-repository comparison against current dev.
- [x] Narrow consumer workflow freshness | Ignore unrelated workflow files unless they call Harness CI.
- [x] Validate generated pin PRs automatically | Dispatch consumer workflows for generated update branches.
- [x] Fix consumer caller detection | Require a reusable-workflow caller and validate its permissions.
- [x] Correct reusable caller matching | Move prior caller refs to the stable release channel.
- [x] Enable generated pin PR validation | Add workflow_dispatch and scoped Actions permission.
- [x] Document generated pin CI dispatch | State the migration requirements and token scope.
- [x] Dispatch all consumer callers | Trigger each discovered caller after updating the pin branch.
- [x] Repair generated pin PR implementation | Replace the malformed intermediate script with a complete implementation.
- [x] Restrict stale workflow detection | Avoid blocking unrelated consumer workflow changes.


### Generated pin validation and stale-PR enforcement

- [x] Validate stable pin PRs narrowly | Enforce one generated commit containing only the gitlink and caller-ref changes.
- [x] Test generated pin PR contract | Verify valid updates pass and application-file changes fail.
- [x] Document generated pin validator | Publish the exact scope of the automation exception.
- [x] Block stale consumer PR merges | Restore affected consumer PRs to draft after a Harness freshness failure.
- [x] Block stale Harness PR merges | Restore affected Harness PRs to draft after relevant dev changes.
- [x] Fix generated pin self-test entrypoint | Run the validator fixtures before normal range parsing.
- [x] Use portable caller-ref matching | Validate the old caller reference with POSIX shell expressions.
- [x] Fix generated pin fixture | Compare two real Harness gitlink revisions instead of adding a new gitlink.
- [x] Repair generated pin validation block | Delegate workflow validation to the standalone tested helper.
- [x] Run generated pin self-test portably | Invoke the helper through Bash in CI and fixtures.

- [x] Implement stable pin refresh and stale-PR enforcement | Deliver the complete release-driven update and freshness lifecycle.


### Follow-up validation repairs

- [x] Refine Harness-scoped PR freshness | Keep unrelated dev changes non-blocking while requiring Harness context refresh.
- [x] Repair workflow definition contract | Validate the new event-base and path-scoped freshness mechanism.
- [x] Remove orphaned workflow fragment | Restore the consumer workflow to one complete validation sequence.

- [x] Automate consumer pin PRs | Create reviewable consumer updates for the latest stable Harness release.

- [x] Record stable and current base revisions | Preserve the selected stable tag and current consumer base in CI evidence.

- [x] Include consumer agent templates in freshness scope | Treat changed agent templates as Harness-owned instructions in both CI gates.
- [x] Include consumer agent templates in stale-PR notifications | Keep the scheduled scanner's path ownership aligned with the local gate.

- [x] Document freshness and stable channel utilities | Describe the canonical tools for scoped freshness and stable release publication.

- [x] Scope freshness to PR divergence | Compare current dev with the PR's actual merge base, not a blanket base SHA.

- [x] Fetch stable channel safely | Force-refresh only the mutable stable tag while preserving immutable version tags.


### Path ownership and rename coverage

- [x] Detect Harness renames and deletions | Preserve old paths during local Git comparisons.
- [x] Detect consumer Harness renames | Include previous filenames in scheduled comparison results.
- [x] Test path ownership edge cases | Exempt unrelated consumer workflows and block Harness callers, renames and deletions.
- [x] Keep rename fixture intact | Avoid restoring a moved instruction file during the self-test.
- [x] Fail closed on unclassified GitHub integration paths | Treat unknown consumer GitHub configuration as Harness-owned except known non-Harness metadata.


### Agent handoff and canonical documentation

- [x] Document stable consumer migration and generated pin PR contract | Define the stable caller, permission, dispatch, review and update behavior.
- [x] Require agent context refresh after stale checks | Stop work, rebuild exact work context, reread changed rules and apply them before resuming.
- [x] Explain stable consumer channel in repository overview | Link the stable tag lifecycle to reviewable consumer pin updates.

- [x] Enforce stable refresh contract in workflow checks | Protect caller permissions, dispatch, stable pin updates and stale-PR notifications.
- [x] Clarify stable refresh trigger | Create pin PRs when either the gitlink or reusable caller reference is stale.

- [x] Correct freshness fixtures | Isolate caller and rename cases so each regression test proves its intended ownership path.

- [x] Isolate freshness fixtures | Reset unrelated test changes between caller, instruction and rename scenarios.

- [x] Fail closed on unreadable consumer workflows | Treat unavailable changed workflow content as Harness-owned until ownership can be verified.

- [x] Fix external Harness fixture | Reuse the committed rename revision rather than committing an untracked test file.

- [x] Fix agent workflow cross-reference | Point integration guidance to the repository-root mandatory freshness procedure.

- [x] Compare PR head with current base | Compute Harness-owned path changes from the actual merge base.

- [x] Consolidate stable consumer implementation into reviewable PR | Preserve the complete task history and final acceptance state.

- [x] Record exact task mapping | Preserve ownership for the long migration documentation commit.

- [x] Test stable channel publication | Verify advancement, no-release no-op, prerelease rejection and divergent-history rejection.
- [x] Document stable tag publisher test | Describe the stable tag publisher's regression coverage.

- [x] Test stable tag advancement | Exercise the mutable stable release tag publisher against a local remote.

- [x] Test stable channel publication in adapter | Run the stable-tag publisher regression suite in fast and full CI.


### Task-history path ownership

- [x] Exempt task records from Harness freshness | Keep task backlog/history changes outside the shared-instruction ownership scope.
- [x] Exempt consumer task records before shared instruction matching | Apply the consumer-side exclusion before the broad AI-instruction matcher.
- [x] Exempt consumer task records from scheduled freshness scans | Keep scheduled path ownership aligned with the local gate.
- [x] Exempt Harness task records from stale-PR scans | Keep Harness backlog edits from staling unrelated feature PRs.
- [x] Test task-history exemptions | Verify both consumer and Harness task-file edits remain non-blocking.
- [x] Record task-history freshness exceptions | Preserve the exact ownership refinement in the active task.

- [x] Document task-history exclusion | Explain why task records and generated artefacts do not stale unrelated PRs.

- [x] Fix stable publisher self-test variable expansion | Ensure `--self-test` and the prerelease fixture read their shell variables.

- [x] Support multiple caller references per workflow | Validate all @stable replacements while rejecting any unrelated workflow edits.

- [x] Require scheduled consumer refresh | Ensure at least one reusable-workflow caller periodically refreshes pins and stale-PR checks.
- [x] Verify scheduled consumer refresh contract | Keep the workflow-definition checker aligned with the updater's schedule requirement.

- [x] Create migration PRs from stale callers | Run the stable pin updater once the stable revision is resolved, even when the old workflow ref fails freshness.
- [x] Verify stale caller migration path | Protect the migration behavior with workflow contract checks.

- [x] Run migration PR creation after stale refresh failure | Use an explicit always condition after the stable revision is resolved.
- [x] Verify migration PR execution after refresh failure | Keep the workflow contract test aligned with the always-guarded step.

- [x] Avoid pin updates on cancellation | Permit migration recovery after refresh failure without creating side effects after cancellation.
- [x] Verify non-canceled migration execution | Guard the cancellation behavior in workflow contract checks.

- [x] Document stale caller migration recovery | Explain why the migration PR can be created while the original validation remains failed.

- [x] Quote non-canceled migration condition | Keep the leading negation valid in GitHub Actions YAML.
- [x] Verify quoted non-canceled migration condition | Ensure the contract checker matches the YAML-safe expression.

- [x] Quote workflow expression in shell assertion | Use literal single quotes around the Actions expression in the Bash contract checker.

- [x] Simplify migration contract assertion | Match the non-canceled expression without nested shell quoting.

### Follow-up validation fixes

- [x] Remove target-controlled JavaScript interpolation | Pass workflow inputs through environment variables and validate Harness paths and pin-update branch names.

- [x] Document the one-time stable workflow migration | Explain why older SHA-pinned callers need a single consumer-side migration before automatic pin updates can run.

- [x] Test multiple open consumer PR scans | Verify every same-repository PR is refreshed while forks and generated pin PRs are excluded.

- [ ] Require Harness freshness in branch rulesets | Configure `Harness freshness` as a required status check for PRs targeting `dev` in Harness and every consumer; repository ruleset administration is not available through the current GitHub connection.

- [x] Identify current consumer base in stale notices | Map the current-base-aware notification and deduplication change.

- [x] Identify the current base in stale consumer notices | Include current base and stable revisions in check summaries and deduplication markers.
- [x] Test stale notice revision deduplication | Verify a later dev base gets a new actionable notice and missing base refs fail closed.

- [x] Record task mappings | Preserve append-only task ownership for the new dev-filter regression tests.

- [x] Skip consumer default-branch post-merge validation | Keep the pre-merge PR candidate as the validation gate; reserve scheduled maintenance for later refreshes.
- [x] Verify consumer default-branch routing | Assert the reusable workflow skips default-branch push validation while preserving dev scans.

- [x] Preserve stable migration after stale validation | Ensure pin PR creation and stale-PR scanning proceed after stable SHA resolution even when freshness fails.
- [x] Record migration recovery mappings | Map the workflow recovery conditions and task-history repair.

- [x] Preserve stable pin migration after freshness failure | Run the generated pin updater when the current stable SHA was resolved even if the old caller's freshness check failed.
- [x] Preserve stale-PR scans after freshness failure | Notify open consumer PRs whenever the stable SHA is available, without masking the original validation failure.

- [x] Reject excluded dev push filters | Ensure wildcard branch filters cannot silently exclude `dev`.
- [x] Test excluded dev push filters | Cover negative wildcard filters and explicit multi-branch inclusion.


- [x] Fix pin updater permission validation | Verified the JavaScript regex accepts normal YAML write permissions; no code change was needed.
- [x] Track Harness root instructions | Include root AGENTS.md and INDEX.md changes in freshness enforcement.
- [x] Complete revision manifest fields | Bind current consumer base and stable Harness SHA in jq output.
- [x] Run stale scan after refresh failure | Notify older consumer PRs even when this scheduled branch is stale.
- [x] Validate exact generated stable SHA | Reject generated pin PRs that do not select the resolved stable commit.
- [x] Add pin updater regression tests | Cover valid permissions, missing permissions, no-op and generated PR updates.
- [x] Run dev notifications after failed checks | Keep Harness and consumer stale-PR scans independent of unrelated validation failures.
- [x] Advance successful freshness baseline | Reset target and stable comparison revisions after a clean scheduled scan.
- [x] Test no-op stable release freshness | Ensure releases without Harness-owned changes do not stale consumer PRs.

- [x] Clarify generated pin validator log | Report caller workflow file count accurately.

- [x] Fix workflow assertion quoting | Keep the GitHub expression literal in the shell grep assertion.

- [x] Track all root agent entrypoints | Include root AGENTS.md, CLAUDE.md, GEMINI.md, INDEX.md and README.md in freshness checks.

- [x] Refresh existing pin PR metadata | Update the existing draft PR body and restore draft state after its generated branch changes.
- [x] Validate every consumer workflow caller | Reject generated pin PRs that leave any non-stable reusable-workflow reference.

- [x] Migrate every Harness workflow caller | Move consumer-ci and merge-deleter reusable workflow references to the stable channel.
- [x] Validate every stable workflow caller | Reject generated pin PRs that leave any Harness reusable workflow on another ref.
- [x] Test multi-workflow consumer migration | Cover multiple caller files and dispatch only consumer-ci entrypoints.

- [x] Track merge-deleter freshness changes | Treat consumer merge-deleter caller refs as Harness-owned paths in both freshness gates.

- [x] Track nested Harness agent entrypoints | Include nested AGENTS.md, CLAUDE.md and GEMINI.md files in local and dev-push freshness checks.

- [x] Scan consumer PRs on dev pushes | Run stale-PR checks immediately after a Harness pin update is pushed or merged to dev, as well as on schedule.

- [x] Preserve dev push scans with promotion PR | Do not suppress dev pushes when an open dev-to-main promotion PR exists.

- [x] Require consumer PR validation trigger | Require pull_request and synchronize events so refreshed older PRs rerun their freshness checks.

- [x] Normalize consumer workflow line endings | Accept CRLF YAML when validating required caller triggers.

- [x] Keep schedule/dev scans lightweight | Skip expensive validation and work-context packaging while retaining stable pin updates and stale-PR notifications.

## Verification note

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
| 346cbc35d42968cb4f2c2600f85c07f654b988ed | Consumer CI security and reliability | Document stable consumer migration and generated pin PR contract | The full migration and generated PR contract is a long descriptive label; preserve its exact ownership without rewriting the commit. |
