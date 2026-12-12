# Target repository integration

The Harness is consumed as a Git submodule. The Harness repository supplies the reusable code and its own baseline checks; the target repository owns only its project-specific overlay, rules and documentation.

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

## Run shared tools from the target repository

When invoking a shared script through `.harness/`, set `HARNESS_WORKSPACE_ROOT` to the target repository root. This keeps repository-relative config paths, Markdown scans, commit-task lookup, snapshot output and work-context collection anchored to the consumer rather than the Harness submodule:

~~~sh
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/run-adapter-checks.sh fast .github/harness/ci.json
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/check_markdown_links.sh
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/utilities/check_commit_message.sh --subject "[Task name] Backlog item: concise detail"
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/build_snapshot.sh
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/create_work_context.sh --harness-dir .harness --output /tmp/work-context.zip
~~~

The Markdown link checker and commit-message checker also accept `--root PATH` for explicit root selection.

## Add the target overlay

The standard adapter is owned by Harness. Do not copy it, replace it or edit it from the target repository.

Create `.github/harness/ci.json` in the target repository using [the consumer adapter example](examples/consumer-ci.json). This file is outside the `.harness` submodule and contains only target-specific checks. The reusable workflow checks for it automatically. If it is absent, Harness baseline checks still run; if it exists but is malformed or a symlink, the workflow fails instead of silently ignoring it.

A target config uses the same small command-array schema as the standard adapter:

- `fast`: inexpensive project checks on branch pushes without an open PR and on draft-PR updates.
- `full`: project-wide checks on every non-draft PR update, including the ready-for-review transition.
- `pr`: supported by the adapter runner for explicit invocations; the current reusable workflow selects only `fast` or `full`.

Commands execute from the target repository root by default. Set `working_directory` to a safe target-root-relative path when a command needs another directory. `required_paths` are optional capability prerequisites: if one is missing, only that check is skipped and the skip is logged. A check without `required_paths` is not skipped for missing files; its command runs and must report the failure.

The overlay can call shared Harness utilities without copying them. For example, `bash .harness/tools/harness/utilities/check_english_only.sh --root .` runs the shared English-script policy against target-root content. The explicit `--root .` matters because the utility otherwise defaults to scanning the Harness checkout containing the script.

## Build the work-context ZIP

Run from the repository root:

~~~sh
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/create_work_context.sh --harness-dir .harness --output /path/to/work-context.zip
~~~

Requires Git, tar, zip, unzip, jq, realpath, sha256sum and sed. The script verifies the Harness path is a registered submodule and leaves the submodule checkout pinned and unchanged. By default it fetches `origin/main`; CI passes the exact refreshed/tested SHA with `--harness-commit`. Tracked symlinks are rejected rather than omitted from the file manifest. The output parent must already exist and the output must be outside the target working tree.

The ZIP contains four top-level entries:

- `target/`: exact committed target HEAD, without Git internals.
- `harness/`: exact Harness commit selected by `--harness-commit`; without that option, the latest fetched `origin/main`, not the gitlink checkout.
- `manifest.json`: source commit IDs, submodule pin, generation time and per-file SHA-256/size.
- `INDEX.md`: ownership map, reading order and complete file inventory.

The target snapshot is commit-based. Uncommitted tracked changes are rejected; untracked files are not included. Commit anything that must be included. Git metadata and nested submodule contents are not packaged. The target's `.gitmodules` records the Harness submodule; its actual files appear only under `harness/`.

## Reading order and authority

1. Read package `INDEX.md` and `manifest.json` first.
2. Read `harness/README.md`, `harness/INDEX.md`, `harness/AGENTS.md`, then `harness/.ai/workflows/WORKFLOW.md`.
3. Read target-root `AGENTS.md`, project instructions and status documents.
4. Load only relevant harness rules/workflows and target-specific documentation.
5. Target instructions govern project behavior; Harness instructions govern shared procedures. Report conflicts before proceeding.

Use the generated index's prescribed reading order; the file list is only an inventory.

## Reusable target CI

Use the canonical caller example at [`workflows/target-ci.yml.example`](workflows/target-ci.yml.example); keep the actual workflow YAML in that file rather than duplicating it here.

The reusable workflow routes branch pushes before checkout: if an open PR already owns the branch, the push run exits without duplicating validation. It validates the configured Harness path as a direct submodule gitlink, rejects symlink escapes, verifies the `.gitmodules` URL and submodule origin are the canonical Harness repository, and initializes only that submodule (not arbitrary target submodules). It selects the exact Harness reusable-workflow commit exposed by `job.workflow_repository`, `job.workflow_ref` and `job.workflow_sha`, then initializes nested modules at the gitlink revisions recorded by that commit (never remote branch tips). When the caller references `@main`, GitHub resolves main at run start; the job does not fetch a later main tip. Checkout credentials are not persisted.

Harness checks, workflow-validation output, repetition reports, work context and a revision manifest are uploaded as an immutable artifact before target-controlled commands run; the local evidence workspace is deleted before target commands start. The manifest records the tested target commit, PR head/base, resolved Harness workflow SHA, target's pinned Harness SHA and the work-context ZIP's target/Harness revisions. The work-context builder receives the exact refreshed Harness SHA through `--harness-commit`; the workflow verifies that the package's `.harness.commit` equals the SHA recorded in the revision manifest, as well as checking the target revision and pinned gitlink. The target overlay receives empty `GITHUB_TOKEN`, `GH_TOKEN`, `ACTIONS_RUNTIME_TOKEN`, `ACTIONS_RUNTIME_URL` and `ACTIONS_RESULTS_URL` variables; the write-capable token is reserved for Harness-owned routing and the final draft-restoration action.

Each routed CI run produces a changed-file repetition report. A branch-push run is skipped when an open PR owns that branch, leaving the PR event as the validation source. Full adapter checks and the target-wide repetition inventory run on non-draft PR `opened`, `reopened`, `synchronize` and `ready_for_review` events; branch pushes without an open PR and draft-PR updates use fast checks. A failed validation job restores a non-draft PR to draft. The reusable workflow owns CI event routing and report production; the [session workflow](../../../.ai/workflows/WORKFLOW.md#implementation-and-validation) owns assistant-side report review and handoff.

Grant `pull-requests: write` in the caller to enable automatic draft restoration. The reusable workflow does not persist checkout credentials or pass its write-capable token to target commands; the final restoration action receives the token explicitly. Target workflows must not set the PR to ready automatically.

## Updating the shared Harness

```sh
git -C .harness fetch origin main
git -C .harness checkout FETCH_HEAD
git add .harness
git commit -m "Update shared work harness"
```

The consumer workflow checks out the exact Harness commit resolved for the reusable workflow without changing the target's recorded gitlink. Manual work-context builds without `--harness-commit` still fetch `origin/main`. Update the gitlink separately when intentionally advancing the target's pinned Harness revision.
