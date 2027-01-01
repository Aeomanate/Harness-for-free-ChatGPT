# Session workflow

This file owns session lifecycle, repository synchronization and safe handoff.

## Session start and continuation gate

Run the complete mandatory reading sequence from the root `INDEX.md` at the beginning of every new session **and every continuation** after interruption, context compaction, a generated summary or a handoff from another assistant/model. This is a hard gate before any user-facing answer or repository action, not merely before editing.

- Re-read the current root `INDEX.md`, README, AGENTS, assistant-operations map, every standard in the standards index and every workflow in the workflow index.
- In a consuming repository, treat the target and Harness instructions as one combined mandatory set. Start with the generated work-context `INDEX.md` and `manifest.json`; read both root indexes and root agent entrypoints as the paired preflight defined there; then complete the full Harness and target reading orders and read the canonical consumer integration guide before task-specific analysis or repository action. The target index retains authority over its own required project documents; the Harness index retains authority over every shared standard and workflow.
- Inspect nested `AGENTS.md`, `CLAUDE.md`, editor/agent files and other tool-specific instructions during the preflight; load each applicable nested instruction before acting within its documented scope. Do not assume the root entrypoint is the whole consumer instruction set.
- Resolve the current repository's default branch, active branch and active pull request; record the exact head before inspection.
- For Harness work, discover the task owner through the canonical task procedure. Use the complete backlog procedure for backlog questions, continuation or resumption, reprioritization, and task selection; use focused owner verification for a known task.
- Then reread the owning task record and only the artefacts needed to establish its current state.
- Before planned implementation, resolve the task owner and record the user's request, scope, constraints, dependencies, acceptance criteria and complete subtask plan in the canonical task file; commit that record first. If a task omission is discovered after implementation has begun, continue safe work and repair it with a new task-record commit or exact-SHA mapping as defined in `TASKS_AND_COMMITS.md`; never rewrite existing commits for routine bookkeeping.
- Search active and archived task records before creating a new task. Extend the best matching parent when the request fits; create a new task only for a distinct user-requested outcome. A prior summary is never a substitute for task capture.
- A prior-session summary is a navigation hint only. It may be incomplete or stale; it never substitutes for these source reads, authorizes an action, or establishes current branch/PR/CI state.
- If the complete reading set cannot be accessed, stop repository work and report the exact missing source; do not silently proceed from memory.

## Resolve repository state

For either a consuming repository or the Harness repository, use the GitHub Connector to resolve the default branch, active branch/head and active pull request. Record the exact head SHA before inspecting or changing files.

## Local tool discovery and capability verification

Before reporting a task-required capability as unavailable, inspect the current execution environment. The inventory is task-scoped; do not dump the complete PATH or assume that the local session and hosted CI runner have identical tools.

1. Identify the concrete capability needed by the task, such as a shell, version-control client, language runtime, build system, test runner, browser, document converter or media utility.
2. Check relevant executables with `command -v` (or the platform equivalent). Record the resolved path and query the tool's version. Check relevant libraries separately through their runtime's import or package-resolution mechanism.
3. Verify the capability at the level the task needs. A version string proves that an executable responds; a minimal command, test or runtime probe establishes whether it can perform the required operation.
4. For browser automation, inspect the automation library and browser executable independently. Playwright's managed-browser listing describes its own browser cache; also check system-installed Chromium/Chrome/Firefox binaries. When using a system browser, pass its exact executable path to the automation library and run a minimal page-navigation or DOM smoke test. Record the browser version returned by the launched process.
5. Classify each relevant result as locally runtime-verified, installed but not runtime-verified, available only in hosted CI, or unavailable in the inspected environment. Do not infer local availability from a CI workflow or CI availability from a local installation.
6. Report only the relevant subset, with paths, versions and verification results. Keep environment-specific inventories in the owning task artefact; shared workflow documentation describes the method rather than promising a fixed toolset.
7. Do not install packages, download browser binaries or change the environment without explicit user approval. If a required capability is absent, first check for an already-installed equivalent before reporting the blocker.

A useful shell preflight is:

```sh
for name in chromium chromium-browser google-chrome firefox git node npm python3 pytest playwright; do
  path=$(command -v "$name" 2>/dev/null || true)
  if [ -n "$path" ]; then
    printf '%-18s %s\n' "$name" "$path"
  fi
done
```

For example, `chromium --version` and `playwright --version` establish separate executable versions. A successful Playwright launch with an explicit system-browser path establishes that the two tools work together in the current environment.

## Local and remote CI capability

Assess local execution, remote observation and remote CI execution independently. A missing local checkout establishes only that local repository commands and tests cannot run in the current workspace.

### Capability states

- **Local execution:** `available`, `partial` or `unavailable`. Base this on the actual checkout, required tools, dependencies and permissions in the current environment.
- **Remote observation:** `available`, `unavailable` or `unknown`. This describes whether the GitHub Connector can inspect the relevant repository, workflow definitions, refs, PRs, runs and logs.
- **Remote CI trigger:** `available`, `pending`, `blocked` or `unknown`. `Available` requires an enabled workflow, a matching event/action and branch filter, satisfied job-level conditions, required permissions and a permitted repository operation that can produce the event. `Pending` means a valid trigger exists but has not occurred; name the actor or lifecycle event still required. `Blocked` requires evidence that no permitted trigger can run the required validation or that a required permission/condition is unavailable.
- **Exact-head CI result:** `absent`, `queued`, `in progress`, `passed`, `failed`, `cancelled`, `skipped` or `stale/unrelated`. A skipped, cancelled, absent or stale run is never a pass.

Do not infer one capability from another. Connector access does not prove that a workflow can run; a missing checkout does not prove that GitHub-hosted CI cannot run; a configured workflow event does not prove that its job-level conditions will pass.

### Decision procedure

1. Resolve the repository, target branch, exact current head, active PR and base/head relationship through the Connector. Keep those identities in the report.
2. Assess local execution separately. If the checkout or required tools are missing, state exactly which local checks are unavailable.
3. For broad repository inspection, use the current repository's canonical recovery path. In Harness, follow **Start in the Harness repository itself**: install and verify an exact-head Actions snapshot when available; otherwise use the Connector Git Data API and snapshot materializer. In a consumer, follow the target integration guide and verify the generated work-context package/manifest at its exact target and Harness revisions. If the applicable recovery path cannot complete, restrict work to focused Connector reads/checks and do not claim local or repository-wide validation.
4. Independently inspect the relevant workflow at the current repository revision. Verify that it is enabled and inspect its event types, action filters, branch filters, job-level `if` conditions, routing helpers, step-level conditions and permissions. A matching `on` declaration alone does not prove that the required job or step will execute.
5. Identify the permitted event that can produce the required validation:
   - A meaningful commit pushed to a short-lived branch can use a configured `push` event. Do not create a no-op or evidence-only commit just to start CI.
   - PR opened/reopened/ready/edited events are usable only when their configured action and job conditions match. The user owns draft-to-ready transitions; never change readiness to obtain CI without explicit authorization.
   - If same-repository PR `synchronize` is deliberately suppressed because the corresponding push event validates the same commit, inspect that push run. A skipped duplicate event is not evidence that the commit was validated.
   - Respect branch-specific routing. A workflow may start on a protected-branch push while its validation route intentionally runs scan-only checks.
6. Inspect workflow runs for the exact commit and event. Match the workflow identity, event, branch, PR association and tested commit. For PR events, inspect the event/PR head and the proposed merge ref according to the workflow's semantics; do not assume the run's `head_sha` is always the PR source SHA.
7. Classify the run accurately. Queued/in-progress means pending; completed success means passed only for the matching validation; failure means failed; cancellation and skip remain distinct; a run for another head is stale/unrelated. Inspect step outcomes to identify its actual scope: scan-only, format-only, fast or full. Never describe a fast or format-only run as full validation.
8. Check snapshot output separately from the CI result. Verify whether the workflow's conditions expected an artifact for that event, then inspect the artifact name and manifest commit. In the current Harness CI, snapshot generation is configured for eligible push events and draft-PR events; a non-draft PR full-validation event does not itself promise a snapshot artifact. A missing artifact is a separate snapshot limitation, not proof that CI did not run or that its checks failed. A successful CI run does not prove that a snapshot artifact was uploaded or that its manifest matches the intended head.
9. If no permitted event exists, or a required permission/condition prevents it, report the exact workflow rule or permission and the evidence. Do not substitute manual dispatch or a reassurance rerun. Follow the CI resource budget in the execution standards.

### Regression scenarios

- **Missing local checkout, remote CI available:** the Connector can read the PR and workflow; the workflow is enabled; a matching permitted push or PR lifecycle event exists. Report local execution unavailable, remote observation available and remote CI available/pending. Inspect the matching exact-head run after the event. Never report CI blocked because the checkout is missing.
- **Missing local checkout, remote CI unavailable:** the Connector cannot inspect the workflow/run evidence, or the workflow is disabled/has no matching permitted trigger, or its required job condition/permission cannot be satisfied. Report local execution and remote CI separately, identify the evidence gap or concrete blocker, and do not claim a run passed.
- **Duplicate PR synchronize event:** when the configured job intentionally skips a same-repository synchronize event, find the corresponding push run for the same commit. If no matching run exists, validation remains absent/pending; the skip is not a pass.
- **Stale successful run:** a successful run belongs to an earlier head or a different PR/event. Report it as stale/unrelated and do not use it as current-head validation.

### Required status report

Report these fields without collapsing them into one generic blocker: **local execution**, **remote observation**, **remote CI trigger**, **exact-head CI result**, **validation mode/scope**, **snapshot artifact status and manifest head**, **repository/head**, **workflow/event**, **evidence link**, **missing checks or next permitted event**.

## Start in a consuming repository

Follow the [target repository integration guide](../../tools/harness/integration/README.md) for the single canonical procedure covering submodule setup, AI-instruction discovery and reorganization, instruction authority, CI wiring, work-context creation and reading order. Do not duplicate those consumer-specific steps or rules in this workflow.

## Start in the Harness repository itself

After the session start/continuation gate has established the current repository state and owning task, use the following exact-head snapshot procedure:

1. Prefer the exact-head Actions artifact `repo-snapshot-<head-sha>`. Install it with `tools/harness/core/install_snapshot.sh` and verify that its manifest commit equals the active branch head before broad scans or whole-repository checks.
2. If unavailable, use `tools/harness/core/fetch_repo_snapshot.sh` with GitHub Connector Git Data API responses and unique blob retrieval. Run prepare, ingest, status and materialize, then verify the manifest commit.
3. If neither snapshot path completes, state the limitation and use focused Connector reads/checks only. Never call a partial bundle a full snapshot or use a stale artifact.
4. Find the canonical content owner before reading or editing dependent files.

## PR review

Follow the independently loadable [PR review workflow](PR_REVIEW.md) and load the [PR reviewer role](../roles/PR_REVIEWER.md) for review assignments. This file owns session lifecycle and handoff, not review methodology.

## Work blocks

- Aim for 20–25 minutes of focused work per block. Do not stop after a trivial operation when a coherent next task is ready and time/context allow.
- Finish a coherent unit with its relevant checks before moving to the next unit.
- After each block, report completed/total subtasks with a compact progress bar, the exact current head and the next mini-plan.
- Do not invent progress, validation or completion claims.

## Implementation and validation

- Keep changes within the user's requested scope. Separate unrelated cleanup and proposals.
- Enforce the task-first gate from [Tasks and commits](TASKS_AND_COMMITS.md) for planned work: capture the request and commit its complete subtask plan before implementation. If an omission is discovered later, use the documented append-only repair path; do not rewrite history or halt unrelated safe progress. Read-only owner discovery is always allowed.
- Before each commit, update the owning task record's progress and verify the exact task title/subtask label. Preserve task history; never silently rename or remove a label already used by a commit.
- Prefer small, reviewable changes with one canonical owner per rule, procedure and executable entry point.
- For every PR, complete the requested implementation and acceptance criteria, then perform a basic self-review before handoff.
- Before opening or continuing a PR, complete the semantic uniqueness comparison in [Tasks and commits](TASKS_AND_COMMITS.md#one-root-problem-one-pr) and [PR review](PR_REVIEW.md#pr-uniqueness-and-consolidation). Do not continue in a narrower new PR when the same root problem belongs in a broader related PR; move the useful work there.
- After every merge into `dev`, re-audit every remaining open dev PR and unmerged task branch against the newly merged outcome and the current development release window. Consolidate duplicate work before marking any remaining PR ready.
- When self-review or CI finds a defect, record its evidence, impact, smallest correction and acceptance condition; fix it when it is in scope and authorized. Do not stop at reporting an issue that can be safely corrected.
- After each fix, inspect the updated full diff, rerun relevant checks and repeat review. Continue until no actionable in-scope defect remains.
- Stop only for a genuine decision boundary: user intent/approval, external repository or owner action, missing permission/infrastructure, or a risk that cannot be resolved safely. Explain the issue, evidence, recommended solution and why it needs that decision; continue independent work.
- After a substantial work block, repeated mistakes, two or more failed validation/fix cycles, a prolonged stall or an unexpected manual recovery, perform a short workflow-improvement retrospective before handoff.
- Identify the recurring friction and its evidence; propose the smallest useful change to a rule, workflow, template or deterministic helper script. Prefer a tested script for repetitive mechanical work over adding more prose or manual checklist steps.
- State the proposed change, expected time/error reduction, risks and validation needed. Add accepted improvements to the owning task/backlog; do not silently expand the current PR with unrelated tooling.
- If no useful improvement is justified, record that conclusion briefly. Do not manufacture a process change.
- Present the user with issues found and the correction/decision path, not merely a claim that work is complete.
- Do not hide dirty fixes or present them as clean solutions. Follow the canonical comparison and disclosure procedure in [PR review workflow](PR_REVIEW.md#dirty-fixes-and-solution-selection).
- Move a PR to Ready for review only after scope completion, the fix-and-recheck loop and required validation. The user owns review, approval and merge; never infer permission to merge.
- Run focused checks first, then relevant repository-wide checks. Record skipped checks and missing prerequisites explicitly.
- A skipped check is not a pass. Classify each result using [the evidence standards](../standards/evidence-standards.md).

## Harness freshness failure and context refresh

The exact current configured same-repository synchronization PR is a narrow exception: its merge candidate already includes the current target branch, so only the target-base path comparison is skipped after the exact ref/SHA classifier passes. The tested Harness revision must still equal current Harness dev. Stale/fork synchronization PRs and all ordinary PRs targeting dev-including task, maintenance and documentation branches-receive the normal freshness gate.

A failed `Harness freshness` check is a hard stop for implementation on that PR. It means shared instructions, scripts or the consumer's Harness integration changed after the work context was last validated.

The agent owns proactive refresh execution throughout consumer work that the user has authorized. At session start and continuation, compare the consumer's committed Harness gitlink and every reusable-workflow caller with the exact current Harness `dev` SHA. When Harness `dev` advances, the agent initiates and carries out the consumer refresh sequence below without waiting for a separate user reminder. "Agent-managed" includes inspecting repository state, creating or updating the maintenance branch and PR, applying the exact pin changes, validating the PR, monitoring owner-controlled integration, and continuing the downstream feature refreshes. The active task's repository scope and explicit cross-repository authorization still apply; a Harness dependency alone does not authorize work in an independent consumer repository. The user retains review, readiness, approval and merge authority for consumer PRs; pause only at those owner-controlled transitions and resume the sequence when the repository state changes. CI remains read-only and never creates or updates pin-refresh PRs.

1. When Harness dev advances, the agent proactively refreshes the consumer dev branch first through a focused, reviewed PR. Set the .harness gitlink and every reusable-workflow caller to the exact current Harness dev SHA. The agent performs these repository updates and prepares the PR; CI does not mutate pins, branches or PRs. Do not use mutable refs or silently alter a pin.
2. Validate the exact consumer-dev refresh PR, resolve its CI findings and keep it available for the consumer owner to review and merge. Do not refresh feature PR branches yet. After the owner merges it, verify the merge and current consumer dev head before proceeding.
3. After the dev refresh merges, allow the consumer dev-push scan to publish Harness freshness failures on open feature PRs that still carry the old Harness context. Do not refresh those feature branches before their failure is observed.
4. For each failed feature PR, read the check and changed-path list. Determine whether the change is in Harness, the consumer or both; stop implementation on that PR until its context is refreshed.
5. Update that feature branch's .harness gitlink and every reusable-workflow caller to the exact current Harness dev SHA, preserving implementation and commit history. Do not rewrite commits.
6. Rebuild the work-context ZIP from the exact PR head and selected Harness commit. Verify the generated manifest's target head, current target base, selected Harness workflow SHA, current Harness dev SHA and committed gitlink.
7. Read the generated package index and manifest first. Then reread both repositories' root indexes/agent entrypoints and every changed instruction, standard, workflow, template, integration config and script. Complete both repositories' mandatory reading sets if their shared instruction roots changed.
8. Compare the existing implementation and active task plan against the new requirements. Record changed decisions/subtasks in the owning task, then revise the implementation so it follows the updated rules. A reread without applying the changed requirements is not completion.
9. Rerun the freshness check and relevant fast validation. Resume implementation only after freshness passes. Full validation remains the pre-merge gate.

Do not refresh a PR merely because unrelated application files changed on its base. If the failing check reports a comparison or ownership error, treat it as a real blocker and resolve the comparison; never override or ignore it. Stale notifications must not change PR draft/ready state; the user retains review, ready-for-review and merge authority.


## Git and handoff

- Use the GitHub Connector for repository access and writes. Do not use shell network clients, git clone or curl.
- Prefer direct GitHub Connector file/tree/commit writes for small changes. Use a patch archive only when a large batch was produced in the ChatGPT local working container and one bulk handoff is materially more reliable or efficient than Connector updates for every file.
- For a large batch created in the online ChatGPT session, use the session patch applier described in [its canonical tool README](../../tools/harness/session/README.md). Small edits continue through the GitHub Connector.
- Before invoking the runner, inspect the complete bundle and intended target branches/dependencies; require a clean target checkout, an `origin` remote and configured Git author identity. The runner accepts exactly one patch directory or ZIP argument.
- The session README owns the bundle format, manifest rules, patch ordering, branch dependency records, preparation/publication guarantees and regression-test contract. Do not duplicate those details here.
- Run `bash tools/harness/session/test_apply_patch_bundle.sh` when changing the applier; do not claim a dry-run mode unless one is implemented.
- Work on a task branch. Do not modify the default branch directly.
- Commit coherent units to the active branch. Create blobs/tree/commit and advance the branch ref with an expected-head check; verify the resulting head.
- Use only a base tree SHA returned by a successful create_tree call or verified by the exact-head snapshot/fallback manifest.
- Before advancing the branch ref, compare parent-to-candidate and inspect all changed paths. Abort on unexpected deletions or suspiciously small file sets.
- After updating the branch, verify the branch head and fetch representative files to confirm no unrelated paths disappeared.
- Never merge, force-push or rewrite history unless explicitly authorized. The user reviews and merges.
- Before handoff, state the exact branch/head, completed work, checks and results, skipped checks, unresolved blockers and review action.
- PR commit validation must exclude commits already reachable from the current target branch ref; a branch update that merges the target into a feature PR must not make target-owned commits appear as new authored work.

### Redundant branch cleanup

Use this procedure only when the user has requested branch cleanup or the active task explicitly includes it. Age, inactivity, branch naming and a closed PR do not prove that a branch is redundant.

Before cleanup, inspect the complete branch and PR inventory, exact source heads, protected/default branch rules and repository setting `delete_branch_on_merge`. Require delete-after-merge to be enabled; otherwise stop before creating cleanup PRs and ask the repository owner to enable it. For each branch, record its current head, compare it with `dev` and the intended retained branch, inspect its complete commit range and check every open/closed PR that references it. Recheck the source head immediately before its merge.

A source branch is eligible for deletion only when every commit that carries useful work is reachable from the intended retained branch, or the user has explicitly confirmed that the remaining work is abandoned. If the source has commits not reachable from `dev`, do not clean it up: open a normal PR to `dev`, perform the complete staged review, fix every actionable in-scope issue, validate the exact PR head and merge it into `dev` first. Keep the branch until the merge is confirmed. Preserve branches with an active PR, another open PR using the head, needed or unreviewed commits, fork ownership, protected/default names, or a head that advanced after inspection. Do not infer abandonment from age or a failed/stale check.

For each eligible source branch:

1. Create a disposable cleanup sink branch. Prefer a base that is already an ancestor of the source head and is not a retained/protected branch. When the source is already fully merged into `dev`, comparing it with `dev` may show zero unique commits; that does **not** by itself prevent cleanup. Find a real source commit whose tree differs from its first parent, and create the sink at that first parent (or another verified ancestor that yields a non-empty commit/file range). This exposes existing history without inventing a commit. Use separate sinks when candidates do not share a suitable base.
2. Open a PR with the redundant source branch as the head and the disposable sink as the base. Confirm the exact head, ancestor relationship and actual diff/commit range; then merge that PR. This is only a branch-retirement merge, not code integration. It must never be merged into `main`, `dev` or another retained branch. With `delete_branch_on_merge` enabled, GitHub automatically removes the merged source head branch.
3. Verify that GitHub removed the exact source ref. If no existing source commit can provide a real PR range, the head changed, GitHub refuses the PR, or the source is otherwise ineligible, stop and report the exact limitation; do not manufacture commits or delete the ref directly.

After all source branches are processed, clean up each sink without merging its contents into a retained branch. Where the Harness merge-deleter workflow is installed, open a final PR with the sink as head and the intended retained branch (normally `dev`) as base, then close it unmerged so the close-event merge-deleter removes the sink. A zero-file-diff PR is valid when the sink still has at least one real commit ahead of the retained branch; GitHub accepts this and the close-event deleter can remove the sink. Verify that the exact sink ref is absent and the deleter run succeeded. If no commit is ahead and GitHub refuses the PR, stop and report the exact owner action; never manufacture a commit, delete the ref directly or merge discarded work into `main`/`dev` merely to remove the sink. If a connector close records only an issue-level event and no deleter run starts, add the exact `/delete-branch` comment to the closed PR; the deleter accepts it only from an owner, member or collaborator and rechecks every normal deletion safeguard.

Verify the final branch inventory and confirm that retained branch heads and trees are unchanged. Record each candidate's commit reachability, PR references, source/sink PRs and verified deletion result in the owning task. Do not run a blind bulk merge or claim cleanup succeeded before the source refs are confirmed absent.


## Branch integration and release routing

The Harness uses `main <- dev <- feature/*`. This is a mandatory merge policy, not a naming convention.

- All feature, task, maintenance, documentation and normal cleanup implementation PRs must target `dev`. Review and merge code changes there first.
- A maintenance-only refresh may merge the exact current `dev` head into an existing feature PR branch so that the PR includes current instructions. This is a base-refresh operation, not a feature integration merge; the feature branch must still target `dev` and must never be promoted directly to `main`.
- For this exact-dev refresh into a feature branch, skip only the source-head merge-tree check because the source's internal merge is not a merge into the feature target; always validate the proposed GitHub merge tree against the feature base.
- Disposable cleanup-sink merges are the other non-integration exception and are governed by the cleanup procedure below. No other merge target outside `dev` is permitted for implementation work.
- No feature/task/maintenance PR may target `main`; do not merge a branch other than the exact current `dev` head into `main`. CI fails every PR targeting `main` unless its head branch is `dev` and its head SHA exactly matches the current remote `dev` head.
- The only other permitted long-lived-branch PR is the exact current `main` → `dev` synchronization, whose head SHA must equal the current remote `main` head. Feature merges to `dev` remain blocked until this synchronization is complete.
- Do not commit or push directly to `main` or `dev`; use protected branches and reviewed PRs. Stable release promotion is a `dev` → `main` PR, never a direct push.
- Before treating this policy as enforced, inspect the active `MainProtect` ruleset and require the `validate` status check for both the default branch (`main`) and `dev`. A failing CI gate does not prevent merge unless GitHub requires that check. If it is absent, stop all merges to the protected branches and ask the repository owner to add it; do not claim that the PR gate alone enforces the policy.
- Disposable cleanup-sink PRs are a narrow retirement mechanism only. They may merge a fully integrated source branch into a disposable sink to trigger automatic source-branch deletion, but their merge commits must never be promoted or merged into either retained branch. See [Redundant branch cleanup](#redundant-branch-cleanup).

The [repository overview](../../README.md#branch-routing-and-cleanup) is the quick entrypoint; this workflow owns the complete procedure.

## Harness development release lifecycle

- Merge feature PRs into `dev` with merge commits. The `publish-version.yml` push workflow publishes a new `1.M.D-dev` tag and GitHub pre-release for each counted feature merge to `dev`; the main-to-dev synchronization resets `D` and does not create a development release.
- A direct commit to `dev` does not advance `D`; a merged PR does. The release publisher derives the counter from first-parent merge history and is idempotent for duplicate push events.
- Before promoting `dev` to `main`, maintain the required `### Changes included in this development release` table at the start of the promotion PR's `## Original task` section, before its severity table. Its rows enumerate every PR merged directly into `dev` since the latest main-to-dev synchronization, in merge order, with the exact PR number/link, a concise Problem case and a concise Change description.
- The `Problem` and `Change` cells are non-empty and at most 120 characters each. They are editorial; do not validate wording, word count, placeholder vocabulary or similarity to source PR titles.
- Each published release renders the corresponding dev-promotion rows as `PR | Problem | Change | Author`. The author is read from merged PR metadata. A dev pre-release without a promoted row uses the source PR's `Release summary` field for Change and is refreshed from the authoritative promotion row after promotion.
- PR bodies separate the concise release-facing `Release summary` from the PR-local `Execution log`. The execution log begins with its purpose statement and records implementation/validation activity; release generation never reads it.
- The publisher's historical backfill is schema-marker-driven and idempotent: when the release-note schema changes, it reconstructs every eligible GitHub Release body from immutable version-tag/merge ancestry, merged PR metadata, the exact promotion inventory (Problem/Change) and each source PR's severity table. It updates release bodies only; it never moves tags or changes release metadata. Releases with no reconstructable PR window remain unchanged and are reported.
- A push to `dev` checks the open promotion PR table; moving the promotion PR to `ready_for_review` checks it again as part of full validation. Do not rely on initial PR-open validation; it is intentionally not triggered.
- The checker uses merged-PR metadata and merge-commit reachability from the exact `dev` head. It must not fetch or inspect source PR titles, bodies, `Original task` sections or severity tables. Missing, extra, duplicate, stale, malformed, wrong-base, wrong-order or unreachable PR rows fail.
- The consumer release-table checker follows the same identity boundary: validate the linked PR number and merged status; keep its description editorial.
- Create pull requests as drafts. The `opened`, `synchronize` and `reopened` events run Harness freshness and associated-PR gates; `ready_for_review` runs full validation before review. The release-table checker retains its separate ready-for-review policy. Do not create a non-draft PR directly.


## Development release-window synchronization gate

A stable promotion advances `main` before the matching main-to-dev synchronization PR is merged. During that interval, feature PRs targeting `dev` must not merge.

- CI checks whether the current `main` head is an ancestor of the current `dev` head using freshly fetched remote refs.
- If main is not reachable from dev, the feature PR fails the synchronization gate. Merge the main-to-dev synchronization PR first; then feature merges may resume.
- The main-to-dev synchronization gate blocks feature merges until the current `main` head is reachable from `dev`; required status checks are the merge gate. CI and release workflows never change PR draft/ready state; the user owns those transitions.
- The main-to-dev synchronization PR (`main` → `dev`) is exempt only when its PR head SHA exactly equals the freshly fetched current `main` head; a fork or stale branch merely named `main` is not exempt. The stable promotion PR (`dev` → `main`) is exempt only when its head SHA equals current `dev`.
- The synthetic proposed merge-tree check remains mandatory. The synchronization gate does not replace merge-tree preservation validation.
- A missing/unresolvable branch ref is a failure, not a reason to skip the gate.
- The Harness freshness gate runs on PR opened, synchronize, reopened and ready-for-review events for every PR targeting dev except the exact main-to-dev synchronization PR. The release-table checker retains its separate ready-for-review policy.
- After synchronization, confirm the next feature merge increments the development counter from D=0 to D=1.
