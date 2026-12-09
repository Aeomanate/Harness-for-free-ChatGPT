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

Commit the gitlink. The target records a pinned Harness commit, while the context builder fetches `origin/main` separately. This preserves reproducibility while providing current shared instructions at session start.

Initialize after cloning with `git submodule update --init --recursive`.

## Build the work-context ZIP

From the target repository root:

```sh
bash .harness/tools/harness/core/create_work_context.sh --harness-dir .harness --output /path/to/work-context.zip
```

Requires Git, tar, zip, unzip, jq and sha256sum. The script verifies the Harness path is a registered submodule, fetches `origin/main`, and leaves the submodule checkout pinned and unchanged.

The ZIP contains four top-level entries:

- `target/`: exact committed target `HEAD`, without Git internals.
- `harness/`: fresh `origin/main` snapshot, not the gitlink checkout.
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

`workflows/work-context.yml.example` is an illustrative target-side workflow caller. Do not copy or vendor Harness directories into the target. Keep a small target-owned workflow in the target repository's `.github/workflows/` and have it invoke the scripts through `.harness/`; use the example only as a reference when authoring that caller. The Harness implementation remains exclusively in the Harness Git submodule.

## Updating the shared Harness

```sh
git -C .harness fetch origin main
git -C .harness checkout FETCH_HEAD
git add .harness
git commit -m "Update shared work harness"
```

The builder includes fetched Harness main even when the target's pinned gitlink has not advanced. The manifest records both revisions.
## Reusable target CI

Call the shared workflow from the target repository; keep its adapter configuration in the target repository (for example, `.github/harness-ci.json`).

```yaml
name: Repository CI

on:
  push:
    branches: ["**"]
  pull_request:
    types: [opened, synchronize, reopened, ready_for_review]

permissions:
  contents: read
  pull-requests: write

concurrency:
  group: repository-ci-${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true

jobs:
  harness:
    uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/consumer-ci.yml@main
    with:
      harness-dir: .harness
      adapter-config: .github/harness-ci.json
```

The reusable workflow checks out the target with its recorded gitlinks, then refreshes the Harness submodule to the latest `origin/main` for that run. Nested Harness submodules are initialized and refreshed recursively. The target repository's committed gitlink is not changed or pushed; the workflow records the resolved Harness SHA independently.

Pushes and ordinary pull-request updates run fast adapter checks plus a repetition report limited to the triggering commit's changed files. The report exposes up to 30 longest clusters for review; it does not scan the full repository. The report is uploaded with the fast CI output and can be retried for an exact earlier commit through a snapshot request. Non-draft pull-request events run the full adapter suite, while the full repository repetition inventory is restricted to the ready-for-review transition and reports the 30 longest clusters. The full runner executes every configured check and reports all independent failures before returning a failing status. If full validation fails on the ready transition, the workflow converts that PR back to draft automatically. The workflow never marks a draft PR ready.

Grant `pull-requests: write` to enable automatic draft restoration. Target workflows must not set the PR to ready automatically.
