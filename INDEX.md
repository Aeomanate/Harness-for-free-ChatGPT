# Harness repository index

This is the static navigation map for the shared Harness repository. It describes ownership and reading order. A generated target work-context package has its own revision-specific `INDEX.md`; read that package index first because it inventories both repositories at exact revisions.

## Start here

| Order | File | Purpose |
|---:|---|---|
| 1 | [`README.md`](README.md) | Repository overview and entry point |
| 2 | [`AGENTS.md`](AGENTS.md) | Root-level assistant instructions |
| 3 | [`.ai/README.md`](.ai/README.md) | Operating-policy map |
| 4 | [`.ai/workflows/WORKFLOW.md`](.ai/workflows/WORKFLOW.md) | Session startup, staged PR review, execution and handoff |
| 5 | [`tools/harness/ARCHITECTURE.md`](tools/harness/ARCHITECTURE.md) | Component boundaries and adapter contract |
| 6 | [`tools/harness/integration/README.md`](tools/harness/integration/README.md) | Submodule consumption, target overlay and context packaging |
| 7 | [`.github/workflows/consumer-ci.yml`](.github/workflows/consumer-ci.yml) | Reusable target-repository CI lifecycle |

## Ownership map

| Path | Ownership | Load when |
|---|---|---|
| `.ai/rules/` | Shared execution and evidence policy | Task touches scope, ownership, research or repository invariants |
| `.ai/workflows/` | Shared work procedures | Starting work or performing the named workflow |
| `.ai/templates/` | Reusable task/research templates | Creating those records |
| `.ai/tasks/` | Active and archived work records | Selecting, continuing or closing a task |
| `tools/harness/core/` | Portable shell tools | Running snapshots, checks, adapters or packaging |
| `tools/harness/utilities/` | Optional maintenance tools | Task requires the named validation |
| [`tools/harness/adapters/standard/`](tools/harness/adapters/standard/README.md) | Standard adapter configuration and ownership | Changing or validating Harness CI |
| `tools/harness/integration/` | Submodule contract, target overlay example, package builder and CI example | Adding/updating the Harness in a target repository |
| [`tools/harness/session/`](tools/harness/session/README.md) | Session patch tool documentation and ownership | Using or changing the session patch tool |
| `.github/` | CI implementation for this Harness repository and reusable consumer CI | Changing or debugging CI |

## Consumer work-context package

A generated ZIP has two ownership roots: `target/` and `harness/`. Its generated `INDEX.md` and `manifest.json` are mandatory first reads; they are revision-specific and take precedence over this static index for that package.
