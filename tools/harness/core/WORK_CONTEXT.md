# Work-context package format

See `../integration/README.md` for the consumer contract and invocation.

The builder emits:

| Entry | Source | Ownership |
|---|---|---|
| `target/` | Exact committed target HEAD | Target-owned policy and project facts |
| `harness/` | Exact Harness commit selected for this run | Shared execution procedure and reusable tools |
| `manifest.json` | Generated from both Git trees | Machine-readable revisions and file-integrity records |
| `INDEX.md` | Generated from packaged files | Mandatory navigation and reading order |

The manifest distinguishes the target commit, the target's Harness gitlink SHA, and the selected Harness source SHA. Its `harness.branch` records the selected `main` or `dev` ref when supplied; it is null when an explicit commit is selected without a source ref. The builder does not move the checked-out submodule revision.

Tracked symbolic links in either archived source tree are rejected before inventory generation. They are never silently omitted from the manifest. The output parent must already exist, the output must be outside the target working tree, and existing outputs are never overwritten.

The ZIP contains committed source snapshots, not Git history, staged changes, unstaged changes or untracked working-tree files. Target tracked changes outside the Harness submodule must be committed or stashed before packaging. Nested submodule contents are excluded; their gitlink pins are recorded in the manifest.

The target `.harness/` submodule directory is intentionally omitted from `target/`; the selected Harness snapshot is included once at the package root as `harness/`. When following a consumer document inside this ZIP, resolve a target-side `.harness/<path>` reference as `harness/<path>`. In a live consumer checkout, continue to use `.harness/<path>`.

The generated package `INDEX.md` is produced by `create_work_context.sh`. Its reading order requires the canonical consumer integration guide for every package, pairs the target and Harness entrypoints, and must remain aligned with the integration contract; the integration contract test checks this order and verifies that root and nested target instruction files remain packaged.
