# Target repository integration

The Harness is consumed as a Git submodule. Target repositories retain their own rules, adapter configuration and project documentation; the shared Harness supplies portable procedures and tools.

## Add the submodule

Choose one stable path; examples use `.harness/`.

```sh
git submodule add https://github.com/Aeomanate/Harness-for-free-ChatGPT.git .harness
git -C .harness checkout main
git add .gitmodules .harness
git commit -m "Add shared work harness submodule"
```

Commit the gitlink. The target records a pinned Harness commit. The context builder packages an explicitly selected Harness commit; CI passes the exact SHA it refreshed and tested, while a manual invocation without `--harness-commit` fetches `origin/main`.

Initialize only the Harness after cloning with `git submodule update --init -- .harness`; this leaves unrelated target submodules untouched.

## Run shared tools from the target repository

When invoking a shared script through `.harness/`, set `HARNESS_WORKSPACE_ROOT` to the target repository root. This keeps repository-relative config paths, Markdown scans, commit-task lookup, snapshot output and work-context collection anchored to the consumer rather than the Harness submodule:

```sh
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/run-adapter-checks.sh fast .github/harness/ci.json
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/check_markdown_links.sh
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/utilities/check_commit_message.sh --subject "[Task name] Backlog item: concise detail"
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/build_snapshot.sh
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/create_work_context.sh --harness-dir .harness --output /tmp/work-context.zip
```

For CI, pass the resolved Harness SHA explicitly: `HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/create_work_context.sh --harness-dir .harness --harness-commit "$HARNESS_SHA" --output /tmp/work-context.zip`. The Markdown link checker and commit-message checker also accept `--root PATH` for explicit root selection.

## Build the work-context ZIP

From the target repository root:

```sh
bash .harness/tools/harness/core/create_work_context.sh --harness-dir .harness --output /tmp/work-context.zip
```

Requires Git, tar, zip, unzip, jq, realpath, sha256sum and sed. The script verifies the Harness path is a registered submodule and leaves the submodule checkout pinned and unchanged. By default it fetches `origin/main`; CI must pass `--harness-commit "$HARNESS_SHA"` using the exact SHA already refreshed and validated in that run. Tracked symlinks are rejected rather than omitted from the manifest. The output parent must already exist and the output must be outside the target working tree.

The ZIP contains four top-level entries:

- `target/`: exact committed target `HEAD`, without Git internals.
- `harness/`: exact Harness commit selected by `--harness-commit`; without that option, the latest fetched `origin/main`, not the gitlink checkout.
- `manifest.json`: source commit IDs, submodule pin, generation time and per-file SHA-256/size.
- `INDEX.md`: ownership map, reading order and complete file inventory.

The target snapshot is commit-based. Uncommitted tracked changes are rejected; untracked files are not included. Commit anything that must be included. Git metadata and nested submodule contents are not packaged. The target's `.gitmodules` records the Harness submodule; its actual files appear only under `harness/`.

## Reading order and authority

1. Read package `INDEX.md` and `manifest.json` first.
2. Read `harness/README.md`, `harness/INDEX.md`, `harness/AGENTS.md`, then `harness/.ai/workflows/WORKFLOW.md`.
3. Read target-root `AGENTS.md`, project instructions and status documents.
4. Load only relevant harness rules/workflows and target-specific documentation.
5. Target-owned rules define project scope and domain behavior. Harness rules define shared execution procedure. If they conflict, stop and report the conflict.

Do not treat the alphabetical file inventory as a reading order. The generated index separates ownership and supplies the authoritative entry sequence.

## CI example

`workflows/work-context.yml.example` is a minimal GitHub Actions workflow for a consuming repository. Copy it into the target repository's `.github/workflows/`, adjust the submodule path if needed, and retain the ZIP as an Actions artifact.

## Updating the shared Harness

```sh
git -C .harness fetch origin main
git -C .harness checkout FETCH_HEAD
git add .harness
git commit -m "Update shared work harness"
```

The builder includes fetched Harness main even when the target's pinned gitlink has not advanced. The manifest records both Harness revisions and direct gitlink pins for the target and Harness trees; submodule contents are not copied into either snapshot.