# Target repository integration

This is the single canonical procedure for installing Harness in a target repository, organizing its AI instructions, defining instruction authority, wiring consumer CI and reading a generated work-context package. Other Harness documents link here; they must not repeat these steps or rules.

Harness owns reusable tools, shared standards and workflows, the baseline adapter and reusable CI. The target owns project rules, project workflows, domain documentation, tests and its optional CI overlay.

## Load both instruction roots before task work

This guide is mandatory for every consumer work-context package, not only for Harness installation or CI changes. For a generated work-context package, read its `INDEX.md` and `manifest.json` first. The generated index is the operational entrypoint for that exact pair of revisions. It requires a paired preflight of the target and Harness root `INDEX.md` files and root agent entrypoints before task-specific analysis; do not treat the two instruction trees as alternatives or finish one and begin work before loading the other.

Then follow both repository indexes completely. The Harness index requires the full shared standards and workflow set; the target index requires the target's own mandatory specifications, standards, workflows and task conventions. Inside the generated ZIP, consumer paths beginning `.harness/` resolve to the sibling `harness/` root: the target submodule directory is intentionally excluded so the selected Harness snapshot is included only once. In a checked-out consumer repository, `.harness/` remains the real submodule path. The target index controls the order of target-owned material, while the Harness index controls the shared set. Read the target root `AGENTS.md` and all nested agent/tool instruction files discovered in the package; load nested instructions before acting in their documented subtree or tool scope. If a target index is absent, the generated index requires reading every file under target `.ai/standards/` and `.ai/workflows/` and still inspecting all target agent/tool instruction files.

The authority table below governs scope and conflicts, not reading order. Reading one instruction tree later does not make it less authoritative. If two applicable mandatory requirements cannot both be met, stop and report the exact owners and conflict; do not silently discard either requirement.

## Inspect the target Git and agentic workflow

Do this preflight before creating branches, changing CI triggers, retargeting PRs, or adding consumer workflow files. The goal is to integrate Harness into the repository's actual operating model, not to impose the Harness repository's own model.

Inspect both the Git process and the agentic process.

**Git evidence to inspect:**

- Default branch and all current branches, including recent activity and their merge bases.
- Recent pull requests: head/base branch pairs, merge methods, draft/ready transitions, review requirements and who performs merges.
- Recent merge history, release tags, GitHub Releases and any documented release cadence.
- Branch protection/rulesets, required checks, allowed merge methods and automatic branch deletion.
- CI workflow triggers and branch filters, including how push and pull-request runs avoid duplicate work.
- Repository task/backlog conventions and any documented branching or release policy.

Branch names alone do not establish a workflow. Treat a branch as active only when recent PR/commit history or current policy supports that conclusion. Distinguish observed configuration from inferred practice; record missing or conflicting evidence.

**Agentic workflow evidence to inspect:**

- Root and nested `AGENTS.md`, `INDEX.md`, `CLAUDE.md`, editor/agent instruction files and hidden instruction directories.
- Task/backlog ownership, mandatory reading order, standards/workflows, commit format and PR description conventions.
- Review stages, test/CI gates, draft-to-ready authority, merge authority and handoff/report requirements.
- Existing automation or agent-specific entry points that might conflict with the Harness caller or duplicate its checks.

**Decision gate:**

1. Summarize the observed Git and agentic workflows with links to their canonical owners and concrete repository evidence.
2. If a coherent workflow exists, propose an integration plan that fits it: preserve its branch names, PR bases, release flow, merge authority, task conventions, agent instructions and CI lifecycle. Do not introduce `dev` merely because Harness uses one.
3. If the workflow is absent or materially ambiguous, say so explicitly. Explain the practical options and recommend one based on the repository's release cadence and collaboration model:
   - **Trunk-based:** `main` plus short-lived feature branches and PRs; simplest for a small repository with frequent integration and no separate release-candidate stage.
   - **Staged integration:** `main <- dev <- feature/*`; feature PRs target `dev`, and a separate promotion PR moves reviewed `dev` to `main`; useful when work needs an integration period before becoming the stable baseline.
   - **Existing release branches:** retain the project's documented release/hotfix model when it already exists; adapt Harness to it rather than replacing it.
4. Explain the proposed branch responsibilities, PR directions, merge-method implications, CI push filters, release/promotion process, synchronization step and agent review/merge responsibilities.
5. Ask the user to select or approve the proposal before creating branches, retargeting PRs, changing merge settings/protection, or changing CI branch filters. Do not silently choose a branch base, merge method, release process or agentic authority.

If no agentic instructions exist, propose a minimal root `AGENTS.md` and `INDEX.md` that link to Harness and preserve the target's canonical documentation. Do not invent project standards or workflows. If instructions conflict, identify the owners and ask for resolution rather than overwriting either side.

## Protect long-lived branches and clean up merged branches

After the user approves the branch model and the consumer CI has produced stable successful check names, instruct the repository owner to configure GitHub protection for every long-lived integration or stable branch. For the staged `main <- dev <- feature/*` model, protect **both `dev` and `main`**; for another model, protect its equivalent long-lived branches. Do not create a `dev` branch solely to apply this recommendation.

Configure classic rules at **Repository Settings → Branches → Add branch protection rule**, or create a repository ruleset under **Settings → Rules → Rulesets**. Target `main` and `dev` explicitly (separate rules or one ruleset matching both), then apply the following requirements:

- Requires changes to arrive through pull requests; disallow direct pushes for routine work.
- Requires the relevant successful CI status checks. Select the exact check names observed on successful runs for that branch; do not guess names or require checks that do not run there.
- Blocks force pushes and branch deletion.
- Requires approval/review according to the repository's actual team size and review policy. Do not invent a reviewer count or require approvals when the owner has not selected one.
- Requires review conversations to be resolved before merge when the repository uses inline review discussions.
- Preserves the selected merge method. In particular, do not enable a linear-history-only rule when the approved workflow relies on merge commits for promotion or synchronization.
- Avoids routine bypass actors; document any narrowly scoped emergency bypass explicitly.

Protect `main` as the stable baseline and `dev` as the integration baseline. Both must receive PR-based, CI-validated changes; the checks may differ only where the repository's workflow intentionally differs. Verify that the rules match the actual PR directions and do not prevent the approved promotion and main-to-dev synchronization.

GitHub's **Automatically delete head branches** setting deletes source branches after merged PRs only. Enable it at **Repository Settings → General → Pull Requests → Automatically delete head branches** for the ordinary merged-PR path. This is separate from branch protection; protected long-lived branches must still reject deletion. In the staged workflow, keep deletion blocked on both `main` and `dev`; tags are unaffected.

GitHub does not apply that setting to closed, unmerged PRs. Add the separate **Merge deleter** workflow below to clean up eligible source branches whenever a PR closes, whether merged or not. It is not CI and must not rerun validation. The reusable workflow skips fork-owned branches, the repository's default branch, explicitly protected branch patterns, branches still used by another open PR, and branches whose head moved after the PR closed. It checks that the current source-branch head still matches the closed PR head immediately before deletion. GitHub's ref-deletion API has no compare-and-delete operation, so a push racing that final check cannot be excluded atomically; repositories requiring that stronger guarantee should keep deletion blocked by branch rules and use manual cleanup. A protected-branch API rejection is reported as a skip, not treated as successful deletion.

Treat these as owner-configured repository settings. The integration agent must report current settings, recommend the exact rules and cleanup toggle, and ask for explicit owner authorization before changing them. After the owner applies them, re-read the rulesets/protection and repository setting and verify the result. If the connector cannot inspect or change an administrative setting, provide the exact GitHub UI path and leave it as an owner action; never claim it was enabled without verification.


## Add the closed-PR branch cleanup workflow

Add a small caller at `.github/workflows/merge-deleter.yml` in each consuming repository. It listens only for PR closure and calls the reusable cleanup implementation from Harness; it is independent of the CI caller. Set `protected_branches` to every long-lived branch or protected branch pattern used by that repository. The default branch is protected automatically.

```yaml
name: Merge deleter

on:
  pull_request:
    types: [closed]

permissions: {}

concurrency:
  group: merge-deleter-${{ github.event.pull_request.head.repo.full_name || github.repository }}-${{ github.event.pull_request.head.ref }}
  cancel-in-progress: false

jobs:
  delete-closed-head:
    permissions:
      contents: write
      pull-requests: read
    uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/merge-deleter-reusable.yml@stable
    with:
      protected_branches: main,dev
```

Use the consumer's actual long-lived branch names instead of copying `main,dev` blindly. A consumer with a different branch model must list its own protected branches and patterns. Pin the reusable workflow to the same Harness release/ref policy selected for that repository. The workflow needs `contents: write` only for the final Git ref deletion and `pull-requests: read` to detect other open PRs. It does not modify PR state, merge anything, run CI or touch release tags.

A close event is the cleanup trigger for both merged and unmerged PRs. If another open PR still uses the same source branch, cleanup is deferred; that later PR's close event gets another cleanup attempt. If new commits were pushed after closure, cleanup is skipped so unrelated work is not lost. Fork branches are never deleted by the target repository workflow.


## Validate before merge; do not repeat CI after merge

Treat the final non-draft pull-request validation as the merge gate. Run the complete required validation against the exact PR merge candidate before the owner merges it; a successful pre-merge result is the validation evidence for that change.

- Keep pull-request events for `opened`, `synchronize`, `reopened` and `ready_for_review` as required by the repository's lifecycle.
- Use push-triggered fast checks only for short-lived working branches when they provide useful feedback or an exact-head snapshot. Preserve the repository's existing branch naming patterns.
- Do not trigger a second validation run on protected long-lived branches such as `main` or `dev` after their PR has already passed its merge gate. Exclude those branches from the validation caller's `push.branches` filters.
- When a push event validates a source branch that already has an open PR, route duplicate `pull_request.synchronize` work away before allocating another runner. If the branch is excluded from push validation (for example, `main` or `dev`), keep its same-repository PR `synchronize` event enabled. Keep fork PR synchronization covered.
- Do not add a post-merge CI requirement. After merge, verify the PR's merged state, destination ref advancement and expected tree/content; do not rerun the same validation suite solely because the merge commit was created.
- Keep genuinely post-merge operations separate from validation. Release/tag publication or deployment may run after merge when the repository explicitly requires it; these operations must not be described as post-merge validation.

For a staged `main <- dev <- feature/*` repository, a typical caller pushes to `feature/**` and listens to the PR lifecycle for feature-to-dev and dev-to-main PRs. It does not run validation on pushes to `main` or `dev`. Adapt the short-lived branch pattern to the target's observed workflow; do not impose these branch names on consumers.

## Add the submodule

Choose one stable path; examples use `.harness/`.

~~~sh
git submodule add https://github.com/Aeomanate/Harness-for-free-ChatGPT.git .harness
git -C .harness checkout main
git add .gitmodules .harness
git commit -m "Add shared work harness submodule"
~~~

Commit the gitlink. The target records a pinned Harness commit. The context builder packages an explicitly selected Harness commit; CI passes the exact workflow SHA it selected and tested, while a manual invocation without `--harness-commit` fetches `origin/main`.

Use the canonical URL `https://github.com/Aeomanate/Harness-for-free-ChatGPT.git`. Initialize only the Harness submodule after cloning with `git submodule update --init -- .harness`.

## Organize consumer AI instructions

Harness and target instructions have separate ownership roots in the work-context package: `harness/` and `target/`. Keep that boundary in the consumer repository.

| Target location | Owns |
|---|---|
| `INDEX.md` | The target's canonical mandatory reading order and navigation |
| `AGENTS.md` | A short target entry point; points to `INDEX.md` and local mandatory instructions |
| `.ai/standards/` | Project-wide domain policy, architecture, coding conventions and product constraints |
| `.ai/workflows/` | Project-specific build, test, release, debugging and other recurring procedures |
| `.ai/tasks/` | Task scope, decisions, status and evidence links |
| `.ai/templates/` | Reusable blank project templates |
| `.github/harness/ci.json` | Optional target-specific CI checks, never the Harness baseline |

When adopting Harness in a repository with existing AI instructions:

1. **Inventory** root and nested `AGENTS.md`/`INDEX.md`, `.ai/`, `CLAUDE.md`, editor/agent instruction files, CI guidance and instruction-bearing project docs. Include hidden files; do not assume the root file is complete.
2. **Classify ownership** as shared Harness policy/procedure, consumer domain policy, consumer workflow, project fact/design, task state, template or tool-specific adapter. Record conflicts before moving content.
3. **Remove shared copies** only after confirming the canonical Harness owner covers them. Link to that owner from a local entry point when needed; do not copy or paraphrase the shared rule.
4. **Move consumer-owned content** into `.ai/standards/`, `.ai/workflows/`, `.ai/tasks/` and `.ai/templates/` by responsibility. Do not keep a catch-all `.ai/rules/` directory; separate policy from procedure.
5. **Keep entry points thin.** Target `INDEX.md` owns target reading order. Root `AGENTS.md` identifies the target root, requires its index/local instructions and points to this Harness contract. Do not duplicate Harness reading order, standards or workflows.
6. **Preserve specialized instructions.** Keep tool-specific files only when required by that tool. They may link to canonical instructions but cannot redefine shared policy. Nested instructions apply only to their documented subtree.
7. **Validate** the complete instruction set, links, indexes, duplicates and generated work-context package. Do not delete ambiguous material until its owner and meaning are clear.

Preserve project-specific requirements, history and valid tool-specific configuration; do not blindly replace existing instruction files.

## Run shared tools from the target repository

When invoking a shared script through `.harness/`, set `HARNESS_WORKSPACE_ROOT` to the target repository root. This keeps repository-relative config paths, Markdown scans, commit-task lookup, snapshot output and work-context collection anchored to the consumer rather than the Harness submodule:

~~~sh
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/run-adapter-checks.sh fast .github/harness/ci.json
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/check_markdown_links.sh
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/utilities/check_commit_message.sh --subject "[Task name] Backlog item: concise detail"
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/build_snapshot.sh
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/create_work_context.sh --harness-dir .harness --output /tmp/work-context.zip
~~~

## Add the target overlay

The standard adapter is owned by Harness. Do not copy it, replace it or edit it from the target repository.

Create `.github/harness/ci.json` in the target repository using [the consumer adapter example](examples/consumer-ci.json). This file is outside the `.harness` submodule and contains only target-specific checks. The reusable workflow checks for it automatically. If it is absent, Harness baseline checks still run; if it exists but is malformed or a symlink, the workflow fails instead of silently ignoring it.

A target config uses the same small command-array schema as the standard adapter:

- `fast`: inexpensive project checks; see [Reusable target CI](#reusable-target-ci) for event selection.
- `full`: project-wide checks on every non-draft PR update, including the ready-for-review transition.
- `pr`: supported by the adapter runner for explicit invocations; the current reusable workflow selects only `fast` or `full`.

Commands execute from the target repository root by default. Set `working_directory` to a safe target-root-relative path when a command needs another directory. `required_paths` are optional capability prerequisites: if one is missing, only that check is skipped and the skip is logged. A check without `required_paths` is not skipped for missing files; its command runs and must report the failure.

The overlay can call shared Harness utilities without copying them. For example, `bash .harness/tools/harness/utilities/check_english_only.sh --root .` runs the shared English-script policy against target-root content. The explicit `--root .` matters because the utility otherwise defaults to scanning the Harness checkout containing the script.

### Verify target-overlay isolation

A target can add this read-only probe to its optional overlay checks to verify the environment that target-controlled commands actually receive:

~~~json
{
  "name": "Harness target-overlay isolation",
  "command": [
    "bash",
    "-c",
    "bash \"$HARNESS_DIR/tools/harness/integration/probes/verify-target-isolation.sh\""
  ]
}
~~~

The probe checks that write-capable GitHub tokens, Actions runtime/OIDC credentials and GitHub command-file variables are empty or unset. It also checks that the mutable Harness repetition report and private evidence workspace are absent before target commands run. It reports variable names only, never credential values. Add the check to the target's fast and full modes when both modes are configured. It is an acceptance probe, not a substitute for inspecting the workflow or the uploaded revision evidence.

## Build the work-context ZIP

Run from the consuming repository root:

~~~sh
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/create_work_context.sh --harness-dir .harness --output /path/to/work-context.zip
~~~

Requires Git, tar, zip, unzip, jq, realpath, sha256sum and sed. The script verifies the Harness path is a registered submodule and leaves the submodule checkout pinned and unchanged. By default it fetches `origin/main`; CI passes the exact refreshed/tested SHA with `--harness-commit`.

The package's exact entries, revision fields, integrity records and inclusion/exclusion rules are defined in [the work-context package format](../core/WORK_CONTEXT.md).

The generated package `INDEX.md` and `manifest.json` are the mandatory first reads. Verify the target, selected Harness and pinned gitlink revisions, then follow the generated index reading order. The builder emits that order; do not create a competing sequence in consumer instructions.

## Instruction authority and conflict resolution

Apply instructions by scope, not by which file was read last.

| Layer | Authority | Boundary |
|---|---|---|
| Platform constraints | Define the outer safety boundary | No repository or user instruction overrides them |
| Explicit user direction | Defines task scope and authorized actions within platform constraints | Repository files cannot grant authority the user did not grant |
| Harness shared standards | Mandatory cross-repository policy for evidence, safe execution, integrity, security, documentation and every standard listed by the Harness index | Consumers may add stricter requirements, not weaken or silently replace them |
| Harness shared workflows | Mandatory baseline procedures for session startup, repository state, validation, evidence and handoff | Consumer workflows may add steps or specialize inputs, not bypass mandatory gates |
| Consumer standards and project specifications | Authoritative for target domain facts, architecture, product requirements and local engineering conventions | Govern areas where Harness is silent; may be stricter but cannot weaken shared Harness policy |
| Consumer workflows | Own recurring project-specific procedures such as build, test, release and deployment | Extend Harness procedures; do not replace them |
| Task records and status | Define current scope, dependencies, progress and evidence pointers | Do not create policy or authorize actions beyond the user request |

Conflict rules:

- Consumer domain rules override generic Harness examples/defaults only where Harness explicitly leaves that domain configurable.
- Harness mandatory shared rules prevail over conflicting consumer rules within the shared rule's scope.
- Consumer workflows add project steps and gates; they cannot omit Harness-required reading, safety, revision, evidence or validation gates.
- Tool-specific instructions explain tool usage; they cannot create competing repository-wide authority or redefine shared procedures.
- If requirements can both be satisfied, satisfy both. If applicable mandatory requirements conflict and cannot both be met, stop and report the exact conflict and owners; never choose silently.
- Record any explicit user-authorized exception with its scope and duration. It cannot override platform constraints.

Harness root `INDEX.md` owns the Harness mandatory reading order. Target root `INDEX.md` owns the target's mandatory reading order. Neither duplicates the other's rules.

## Reusable target CI

The recommended default is one small caller at `.github/workflows/ci.yml`, based on [`workflows/target-ci.yml.example`](workflows/target-ci.yml.example). It calls the reusable workflow; do not copy `.github/workflows/consumer-ci.yml` into the target repository.

The example uses the mutable `@stable` channel, advanced only after a stable Harness GitHub Release is published from a PR merged to Harness `main`. The numbered `1.M.0` release tags remain immutable. Consumers must use `@stable` rather than `@main` or a fixed workflow SHA to receive new reusable-workflow instructions and scripts automatically. Add the daily `schedule` trigger shown in the example so pin refresh continues even when the consumer has no code activity. The caller grants `contents: write`, `pull-requests: write`, `checks: write`, `issues: write` and `actions: write`; the reusable workflow uses these permissions only to create/update a draft pin PR, publish per-PR freshness checks and post one actionable stale-context notice. Scheduled runs inspect open PRs and fail their `Harness freshness` check when relevant Harness-owned paths advanced. The token is not persisted in checkout or passed to target-controlled commands. Use one consumer-ci caller covering push to `dev`, `pull_request` with `synchronize`, `workflow_dispatch` and `schedule`. If multiple consumer-ci callers are used, each must satisfy the same trigger and permission contract; the pin updater updates and dispatches each one. Complete the [Git and agentic workflow decision gate](#inspect-the-target-git-and-agentic-workflow) before selecting branch filters or pin-update PR bases.

The optional `commit-check-mode` input controls only Harness PR commit-subject validation; all other Harness baseline checks, repetition checks, work-context evidence and target overlay checks remain unchanged:
- `auto` (default): read `commit_validation` from the target-owned `.github/harness/ci.json`. Enforce commits authored at or after the configured integration timestamp; pre-integration commits use the configured legacy mode.
- `enforce`: enforce every authored commit, including pre-integration history.
- `warn`: run the complete PR-range check and emit warnings without blocking for any commit.
- `ignore`: skip only the commit-subject check and record that choice in the revision manifest.

Example consumer configuration:

~~~json
{
  "commit_validation": {
    "integration_date": "2026-12-16T13:50:53Z",
    "pre_integration_mode": "warn"
  }
}
~~~

The timestamp is the exact UTC time when the Harness submodule was first integrated. The checker uses each commit's author timestamp; a commit strictly before the configured timestamp is legacy, while a commit at or after it is enforced. Set `pre_integration_mode` to `enforce` when the consumer wants old commits to become blocking. If no integration timestamp is configured, automatic mode enforces every commit. Do not use PR-number cutoffs or weaken other CI gates.

The optional `synchronization-head-ref` and `synchronization-base-ref` inputs identify one same-repository branch synchronization PR. Configure both or neither. Commit-subject validation is skipped only when the PR's head/base refs match that configured direction, the head belongs to the same repository, and both PR SHAs equal the current remote source and target refs. The exemption is recorded in the revision manifest and commit-check report. For that exact current synchronization PR, the consumer freshness gate also skips only the target-base Harness-path comparison: the merge candidate already includes the current target branch, so those base-side changes are the synchronization being validated rather than stale feature work. It still compares the tested Harness workflow SHA with current stable and runs merge-candidate, workflow, target and repetition checks. Stale heads/bases, forks, other branch pairs and ordinary feature PRs receive normal commit and freshness validation. The default is no exemption.

The reusable workflow routes branch pushes before checkout: if an open PR already owns the branch, the push run exits without duplicating validation. It validates the configured Harness path as a direct submodule gitlink, rejects symlink escapes, verifies the `.gitmodules` URL and submodule origin are the canonical Harness repository, and initializes only that submodule (not arbitrary target submodules). It selects the exact Harness reusable-workflow commit exposed by `job.workflow_repository`, `job.workflow_ref` and `job.workflow_sha`, then initializes nested modules at the gitlink revisions recorded by that commit (never remote branch tips). For `@stable`, this is the exact commit resolved from the mutable stable channel at run start. CI compares that tested commit with the current stable tag and creates or updates a draft consumer PR when the committed `.harness/` gitlink or any discovered caller reference is not current. The generated PR advances both together; CI never changes the consumer gitlink directly or merges the generated PR.

Harness checks, workflow-validation output, repetition reports, work context and a revision manifest are uploaded as an immutable artifact before target-controlled commands run; the local evidence workspace is deleted before target commands start. The manifest records the tested target commit, PR head/base, resolved Harness workflow SHA, target's pinned Harness SHA and the work-context ZIP's target/Harness revisions. The work-context builder receives the exact refreshed Harness SHA through `--harness-commit`; the workflow verifies that the package's `.harness.commit` equals the SHA recorded in the revision manifest, as well as checking the target revision and pinned gitlink.

Target-controlled overlay commands run inside an isolated Docker container. The default Harness-owned image includes Bash, Git, jq, Python and the standard filesystem utilities; consumers may pass `target-container-image` when their checks need a different toolchain. The container mounts only the target workspace, uses a private `/tmp`, drops Linux capabilities, enables no-new-privileges and uses a read-only container filesystem. Network access is disabled by default; consumers may set `target-container-network: bridge` only when checks need it. The container receives only an allowlist of non-secret event/context variables and empty credential and runner file-command variables. It does not mount the host runner temp directory, `_runner_file_commands`, the Docker socket or the Harness evidence workspace. Target build outputs remain in the mounted workspace and can be uploaded by the trusted host job after the container exits.

Each routed CI run produces a changed-file repetition report. A branch-push run is skipped when an open PR owns that branch, leaving the PR event as the validation source. Full adapter checks and the target-wide repetition inventory run on non-draft PR `opened`, `reopened`, `synchronize` and `ready_for_review` events; branch pushes without an open PR and draft-PR updates use fast checks. A failed validation job restores a non-draft PR to draft. The reusable workflow owns CI event routing and report production.

The caller must grant `contents: write`, `pull-requests: write`, `checks: write`, `issues: write` and `actions: write`. It must include `workflow_dispatch` so Harness can trigger validation for a generated pin branch. The checkout does not persist credentials; the write-capable token is supplied only to trusted GitHub API steps and is never passed to target commands. Generated pin PRs update the Harness gitlink and reusable-workflow caller reference in one commit, remain drafts, and require consumer-owner review and merge. Target workflows must not set PRs to ready automatically.

## Harness repository release flow

This policy applies only to the Harness repository; it does not establish a branch or release policy for consumers. Harness uses `main <- dev <- feature/*`: feature PRs merge into `dev`, and periodic release PRs merge `dev` into `main`. Use merge-commit merges on `main` and `dev`; squash/rebase merges and direct commits are not counted by the version publisher.

Harness release versions are derived from merge history and immutable tags; the committed `VERSION` file is only the historical baseline marker (`1.4`), not the current release version, and is never updated by automation. `M` counts merges into `main` after the baseline; `D` counts feature/integration merges into `dev` since the latest `main` → `dev` synchronization.

Each counted dev merge creates an immutable `1.M.D-dev` tag and a GitHub pre-release. A main promotion merge increments `M` and creates the stable `1.M.0` tag and GitHub Release; the subsequent `main` → `dev` synchronization resets `D` to zero before another dev merge. The baseline `1.4.0` tag is created with the first main release, never by a dev run. A `main` → `dev` synchronization merge resets the dev counter without creating another tag. The publisher pushes tag refs and creates releases only; it never writes commits or `VERSION` changes to protected branches. If a dev merge introduces or changes workflow files not yet present on default `main`, the immutable `-dev` tag is still published but GitHub Release creation is deferred. The next main-side run backfills that pre-release after the workflow files match the default branch; no workflow-permission escalation or branch bypass is used. The active branch ruleset requires PR merges, allows merge-commit strategy only and has no bypass actors.

After each main release, merge `main` back into `dev` before accepting another feature PR. The repository automatically deletes merged feature branches; release tags are independent Git refs and remain intact.

This release policy applies only to Harness. Consumers independently choose their own branches, CI workflow count, release model, tag policy and reusable-workflow ref.

## Post-integration Harness refresh

Harness updates are automatic but remain reviewable. The mutable `stable` tag advances only after a stable release PR is merged to Harness `main` and its immutable `1.M.0` GitHub Release is published.

1. Perform the one-time consumer migration: move every shared workflow caller to `@stable` and grant the consumer-ci caller the permissions above and triggers below. An older SHA-pinned workflow cannot execute updater code that did not exist in its pinned revision, so it cannot migrate itself. During the bootstrap PR, set `auto-update-pin: false` while the selected target base still has the old caller or lacks the required triggers/permissions; the updater validates that base and must not create a pin PR against an unmigrated caller. After the bootstrap PR merges, open a follow-up PR setting `auto-update-pin: true`; do not leave it disabled. After this initial caller update, the stable workflow handles future Harness pin updates automatically. A fixed SHA, numbered version tag or `@main` cannot receive future reusable-workflow updates. Consumer-ci callers must include `pull_request` with `synchronize`, a `push` trigger covering `dev`, `schedule` and `workflow_dispatch`; merge-deleter callers only need their reusable-workflow ref updated.
2. Include the daily `schedule` trigger from the example. Each scheduled run resolves the current stable channel, compares it with the committed `.harness/` gitlink and inspects open PRs for stale Harness context.
3. When the gitlink or any supported caller reference is behind, Harness CI creates or updates one draft PR for the selected base branch. The generated commit updates the exact stable gitlink and all discovered consumer-ci and merge-deleter caller references to `@stable`; it changes no application files.
   - Set `pin-update-base: dev` to target `dev` directly; merging that pin PR to `dev` immediately triggers the stale-PR scan. Leave it empty to target the consumer's default branch.
4. Harness dispatches each consumer-ci caller workflow on the generated branch so the draft pin PR receives its own validation run. Merge-deleter caller refs are updated in the same commit but are not dispatched; the consumer-ci run validates the complete PR. The generated PR remains under consumer-owner review and merge authority; CI never merges it.
5. No update PR is created when both the gitlink and all discovered caller references already select the current stable channel.

The updater validates that each consumer-ci caller grants the required permissions and includes `pull_request` with `synchronize`, a `push` trigger covering `dev`, `schedule` and `workflow_dispatch`; merge-deleter callers are updated without those trigger requirements. The stable revision is resolved before freshness enforcement; therefore, a consumer already using the `@stable` reusable-workflow entrypoint can still open its pin migration PR if the freshness gate fails after the stable SHA was resolved. A consumer still pinned to an older fixed workflow revision must first perform the one-time migration above; that old workflow cannot run updater code it does not contain. The original run remains failed; the generated `@stable` branch receives a separate validation run. It uses the GitHub API to create/update a dedicated automation branch and PR, does not persist checkout credentials and does not expose the token to target-controlled commands. The generated branch is scoped to its target base branch. Commit-subject validation is bypassed only for one generated commit containing the Harness gitlink and caller-reference-only changes; a separate helper rejects any additional path or commit.

## Harness-scoped PR freshness

Exact configured synchronization PRs are a narrow exception to the target-base path comparison only when the same-repository head/base refs and SHAs match current remote refs. The merge candidate already includes the current target branch; the stable Harness revision is still checked. Stale synchronization refs and ordinary feature PRs are not exempt.

An open PR does not become stale merely because application code changes on its target branch. CI compares the PR head's actual merge base with the current consumer base and compares the tested Harness workflow revision with the current stable release.

- Consumer-side Harness changes include the gitlink, Harness CI caller/configuration, Harness overlay, root/nested agent entrypoints, `.ai/` instructions/templates, GitHub integration configuration and consumer-local Harness scripts. `.ai/tasks/` records and generated artefacts are excluded as task history, not shared agent rules.
- Harness-repository changes include root and nested agent entrypoints/index instructions, shared standards/workflows/roles, portable Harness tools, reusable consumer workflow definitions and supporting CI scripts.
- Unrelated application changes and unrelated consumer workflows do not block the PR.
- Renames and deletions are checked using both old and new paths. Unclassifiable GitHub integration changes, missing comparison objects and rewritten/diverged refs fail closed.
- Affected PRs receive a failing `Harness freshness` check, an actionable comment and are returned to draft. The notice identifies the changed paths and requires updating the branch before continuing.
- Make the check a merge blocker: each consumer's branch ruleset for PRs targeting `dev` must require the `Harness freshness` status check. The Harness repository's `dev` ruleset must require the same check. Without this required-check rule, the failure remains visible but GitHub may still permit merging.
- The Harness repository scans open PRs immediately after a `dev` push. Consumer repositories scan open PRs on schedule and immediately after a push to `dev`; the check is also enforced on each PR validation event.
- Scheduled and `dev`-push refreshes are scan-only: they resolve the stable revision, maintain pin PRs and notify stale PRs without running adapter checks, repetition reviews or work-context packaging.

After a freshness failure, stop implementation work. Update the PR branch with the current integration base and the latest stable Harness pin, rebuild the exact work-context package, verify its manifest revisions, reread both repositories' changed instructions/scripts and reconcile the active task plan before continuing. Do not blindly merge unrelated application changes merely to satisfy the check. The agent's mandatory reread procedure is owned by [the session workflow](../../../.ai/workflows/WORKFLOW.md#harness-freshness-failure-and-context-refresh).

This gate is path-scoped, not a blanket requirement to merge every non-Harness change from `dev`. The canonical ownership patterns and regression fixtures live in `check_harness_freshness.sh`.

## Updating the shared Harness

Use the generated stable-channel pin PR. Do not fetch `main`, move the gitlink manually to a branch tip, or update the workflow reference to a mutable development branch.
