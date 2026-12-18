# Target repository integration

This is the single canonical procedure for installing Harness in a target repository, organizing its AI instructions, defining instruction authority, optionally wiring consumer CI and reading a generated work-context package. Other Harness documents link here; they must not repeat these steps or rules.

Harness owns reusable tools, shared standards and workflows, the baseline adapter and reusable CI. The target owns project rules, project workflows, domain documentation, tests and its optional CI overlay.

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

## Consumer CI and release ownership

Harness installation does not require a consumer GitHub Actions workflow. CI, branching, versioning, release tags, GitHub Releases and deployment remain owned entirely by the consumer repository; Harness does not create, replace, consolidate or prescribe those workflows.

Preserve every existing consumer workflow. A consumer may have one CI workflow or several independent workflows. Do not delete or merge them as part of Harness integration. If the consumer wants Harness baseline CI, call the reusable workflow from one existing CI workflow or add a dedicated caller. The default recommendation is one CI entry point that runs Harness baseline checks and reads optional target-specific check requests from `.github/harness/ci.json`; keep unrelated project workflows separate. Add more Harness callers only when separate event scopes or validation responsibilities justify the duplicate runs.

If the consumer has no established branching model, suggest—but do not enforce—the Harness-recommended pattern: permanent `dev`; feature branches merge into `dev`; a separately reviewed and approved `dev` → `main` PR is the release boundary; delete merged feature branches, never delete `dev`. Consumers with an existing branch model keep it. Harness reusable CI must not assume branch names or merge targets.

The Harness repository's own version automation is not a consumer release workflow. It tracks Harness merges as `1.M.D`: each merged PR into Harness `dev` advances `D`; each merged PR into Harness `main` advances `M` and publishes an immutable `1.M.D` tag. The legacy `1.4` file is the `1.4.0` baseline; subsequent merge events write three-part versions. This behavior applies only inside `Aeomanate/Harness-for-free-ChatGPT`.

## Optional target CI requests

The standard adapter is owned by Harness. Do not copy it, replace it or edit it from the target repository.

If the consumer chooses to call Harness reusable CI and wants target-specific checks, add `.github/harness/ci.json` using [the consumer adapter example](examples/consumer-ci.json). This file is outside the `.harness` submodule and contains only target-specific check requests. It is optional: without it, Harness baseline checks still run; if it exists but is malformed or a symlink, the workflow fails instead of silently ignoring it.

A target config uses the same small command-array schema as the standard adapter:

- `fast`: inexpensive project checks; see [Reusable target CI](#reusable-target-ci) for event selection.
- `full`: project-wide checks on every non-draft PR update, including the ready-for-review transition.
- `pr`: supported by the adapter runner for explicit invocations; the current reusable workflow selects only `fast` or `full`.

Commands execute from the target repository root by default. Set `working_directory` to a safe target-root-relative path when a command needs another directory. `required_paths` are optional capability prerequisites: if one is missing, only that check is skipped and the skip is logged. A check without `required_paths` is not skipped for missing files; its command runs and must report the failure.

The overlay can call shared Harness utilities without copying them. For example, `bash .harness/tools/harness/utilities/check_english_only.sh --root .` runs the shared English-script policy against target-root content. The explicit `--root .` matters because the utility otherwise defaults to scanning the Harness checkout containing the script.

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
| Consumer CI, release and deployment workflows | Entirely consumer-owned; may use any workflow count, branch model, version scheme and release process | Harness integration does not create or require these workflows |
| Consumer agent workflows | Own project-specific build, test, release, debugging and other recurring AI procedures | Extend shared agent procedures where applicable; they do not inherit Harness's own repository release automation |
| Task records and status | Define current scope, dependencies, progress and evidence pointers | Do not create policy or authorize actions beyond the user request |

Conflict rules:

- Consumer domain rules override generic Harness examples/defaults only where Harness explicitly leaves that domain configurable.
- Harness mandatory shared rules prevail over conflicting consumer rules within the shared rule's scope.
- Consumer agent workflows add project steps and gates; they cannot omit Harness-required reading, safety, revision, evidence or validation gates.
- Tool-specific instructions explain tool usage; they cannot create competing repository-wide authority or redefine shared procedures.
- If requirements can both be satisfied, satisfy both. If applicable mandatory requirements conflict and cannot both be met, stop and report the exact conflict and owners; never choose silently.
- Record any explicit user-authorized exception with its scope and duration. It cannot override platform constraints.

Harness root `INDEX.md` owns the Harness mandatory reading order. Target root `INDEX.md` owns the target's mandatory reading order. Neither duplicates the other's rules.

## Reusable target CI

Harness reusable CI is optional. If selected, use the caller example at [`workflows/target-ci.yml.example`](workflows/target-ci.yml.example) as a new `.github/workflows/ci.yml` only when the consumer has no suitable CI workflow, or add its reusable job to an existing workflow. Do not copy `.github/workflows/consumer-ci.yml` from Harness; call it as a reusable workflow.

The example uses `@main` so it follows the latest Harness reusable workflow automatically. This is a recommendation, not a requirement: consumers may use any valid branch, tag or commit-SHA ref to control upgrades. The reusable workflow records `job.workflow_ref` and `job.workflow_sha`, then checks out and tests that exact resolved SHA. Preserve existing consumer workflows; multiple CI workflows are valid, while one Harness caller is the default to avoid duplicate baseline runs.

Adapt caller events and permissions to the consumer's existing CI needs. The example includes `push`, `pull_request` and the `opened`, `reopened`, `synchronize` and `ready_for_review` PR types, plus `contents: read` and `pull-requests: write`. Pass `harness-dir` when the submodule path is not `.harness`.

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

The reusable workflow routes branch pushes before checkout: if an open PR already owns the branch, the push run exits without duplicating validation. It validates the configured Harness path as a direct submodule gitlink, rejects symlink escapes, verifies the `.gitmodules` URL and submodule origin are the canonical Harness repository, and initializes only that submodule (not arbitrary target submodules). It selects the exact Harness reusable-workflow commit exposed by `job.workflow_repository`, `job.workflow_ref` and `job.workflow_sha`, then initializes nested modules at the gitlink revisions recorded by that commit (never remote branch tips). When the caller references `@main`, GitHub resolves main at run start; the job does not fetch a later main tip. Checkout credentials are not persisted.

Harness checks, workflow-validation output, repetition reports, work context and a revision manifest are uploaded as an immutable artifact before target-controlled commands run; the local evidence workspace is deleted before target commands start. The manifest records the tested target commit, PR head/base, resolved Harness workflow SHA, target's pinned Harness SHA and the work-context ZIP's target/Harness revisions. The work-context builder receives the exact refreshed Harness SHA through `--harness-commit`; the workflow verifies that the package's `.harness.commit` equals the SHA recorded in the revision manifest, as well as checking the target revision and pinned gitlink. The target overlay receives empty `GITHUB_TOKEN`, `GH_TOKEN`, `ACTIONS_RUNTIME_TOKEN`, `ACTIONS_RUNTIME_URL` and `ACTIONS_RESULTS_URL` variables; the write-capable token is reserved for Harness-owned routing and the final draft-restoration action.

Each routed CI run produces a changed-file repetition report. A branch-push run is skipped when an open PR owns that branch, leaving the PR event as the validation source. Full adapter checks and the target-wide repetition inventory run on non-draft PR `opened`, `reopened`, `synchronize` and `ready_for_review` events; branch pushes without an open PR and draft-PR updates use fast checks. A failed validation job restores a non-draft PR to draft. The reusable workflow owns CI event routing and report production.

Grant `pull-requests: write` in the caller to enable automatic draft restoration. The reusable workflow does not persist checkout credentials or pass its write-capable token to target commands; the final restoration action receives the token explicitly. Target workflows must not set the PR to ready automatically.

## Updating the shared Harness

~~~sh
git -C .harness fetch origin main
git -C .harness checkout FETCH_HEAD
git add .harness
git commit -m "Update shared work harness"
~~~

Consumer CI resolves the reusable workflow exact SHA once and uses that same SHA for the Harness submodule during the run. The target committed `.harness` gitlink remains pinned and unchanged. Update the gitlink separately when intentionally advancing the local consumer pin.
