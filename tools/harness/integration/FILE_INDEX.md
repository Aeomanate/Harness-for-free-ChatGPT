# Harness file index

This is the navigation map for the shared Harness repository. It is not a substitute for the generated `INDEX.md` inside a target work-context package, which inventories both repositories at exact revisions.

## Start here

| Order | File | Purpose |
|---:|---|---|
| 1 | `README.md` | Repository overview and entry point |
| 2 | `AGENTS.md` | Root-level assistant instructions |
| 3 | `.ai/README.md` | Operating-policy map |
| 4 | `.ai/workflows/WORKFLOW.md` | Session startup, execution and handoff |
| 5 | `tools/harness/ARCHITECTURE.md` | Component boundaries and adapter contract |
| 6 | `tools/harness/integration/README.md` | Submodule consumption and context packaging |

## Ownership map

| Path | Ownership | Load when |
|---|---|---|
| `.ai/rules/` | Shared execution and evidence policy | Task touches scope, ownership, research or repository invariants |
| `.ai/workflows/` | Shared work procedures | Starting work or performing the named workflow |
| `.ai/templates/` | Reusable task/research templates | Creating those records |
| `tools/harness/core/` | Portable shell tools | Running snapshots, checks, adapters or packaging |
| `tools/harness/utilities/` | Optional maintenance tools | Task requires the named validation |
| `tools/harness/adapters/` | Example adapter configuration | Integrating or validating adapter contracts |
| `tools/harness/integration/` | Submodule integration contract and examples | Adding/updating the Harness in a target repository |
| `.github/` | CI implementation for this Harness repository | Changing or debugging this repository's CI |

## Consumer package

A generated work-context ZIP has two ownership roots: `target/` and `harness/`. Always read its generated `INDEX.md` and `manifest.json` first; they are revision-specific and take precedence over this static index for that package.