# Work-context package format

See `../integration/README.md` for the consumer contract and invocation.

The builder emits:

| Entry | Source | Ownership |
|---|---|---|
| `target/` | Exact committed target HEAD | Target-owned policy and project facts |
| `harness/` | Fresh Harness `origin/main` | Shared execution procedure and reusable tools |
| `manifest.json` | Generated from both Git trees | Machine-readable revisions and file-integrity records |
| `INDEX.md` | Generated from packaged files | Mandatory navigation and reading order |

The manifest distinguishes the target's Harness gitlink SHA from the fetched Harness main SHA. Never assume they match. The ZIP contains source snapshots, not Git history or working-tree changes.