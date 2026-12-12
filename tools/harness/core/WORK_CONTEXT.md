# Work-context package format

See `../integration/README.md` for the consumer contract and invocation.

The builder emits:

| Entry | Source | Ownership |
|---|---|---|
| `target/` | Exact committed target HEAD | Target-owned policy and project facts |
| `harness/` | Exact Harness commit selected for this run | Shared execution procedure and reusable tools |
| `manifest.json` | Generated from both Git trees | Machine-readable revisions and file-integrity records |
| `INDEX.md` | Generated from packaged files | Mandatory navigation and reading order |

The manifest distinguishes three revisions: the target's Harness gitlink SHA, the selected Harness source SHA, and the target commit. The builder does not move the checked-out submodule revision. See the [integration guide](../integration/README.md) for revision selection and invocation.

Tracked symbolic links in either archived source tree are rejected before inventory generation. They are never silently omitted from the manifest. The output parent must already exist, the output must be outside the target working tree, and existing outputs are never overwritten.

The ZIP contains committed source snapshots, not Git history, staged changes, unstaged changes or untracked working-tree files. Target tracked changes outside the Harness submodule must be committed or stashed before packaging. Nested submodule contents are excluded; their gitlink pins are recorded in the manifest.

The generated package `INDEX.md` is produced by `create_work_context.sh`. Its reading order and authority pointer must remain aligned with the canonical [target repository integration guide](../integration/README.md); the integration contract test checks the generated index and verifies that root and nested target instruction files remain packaged.
