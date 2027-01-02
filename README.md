# Reusable Work Harness

Harness gives AI agents a shared framework for software and documentation work: standards, workflows, portable tools, validation and CI integration. Consumer repositories add Harness as a Git submodule, usually at `.harness/`, while retaining ownership of project code and domain instructions.

> **To get started, tell your AI agent: “Integrate the Harness.”**

The agent inspects the repository, proposes an integration that fits its workflow, gets owner decisions, implements the approved plan and validates the result.

## Consumer integration journey

1. **Inspect:** branches, PRs, releases, CI, protections and existing AI instructions.
2. **Map:** shared practices, project rules, local workflows, tool instructions and conflicts.
3. **Propose:** branch/PR approach, instruction layout, CI scope and optional automation.
4. **Approve:** confirm the proposed workflow and owner-controlled settings.
5. **Integrate:** add the submodule, connect both instruction entrypoints and configure selected CI components.
6. **Validate and hand over:** check instruction loading, links, scripts, CI and work-context output; report evidence and remaining owner actions.

The [consumer integration guide](tools/harness/integration/README.md) owns the detailed procedure and decision gate.

## Decisions and ownership

- **Development workflow:** the agent recommends branch responsibilities, PR routing and release flow from repository evidence. You approve changes.
- **CI scope:** adopt the reusable Harness baseline and choose project checks in [the target overlay](tools/harness/integration/README.md#add-the-target-overlay).
- **Governance:** branch protection, required checks, merge permissions and cleanup settings remain owner-controlled.
- **Optional automation:** choose the closed-PR branch cleanup workflow when useful.
- **Harness revision:** consumer CI checks the `.harness` gitlink and every reusable-workflow caller against one exact active baseline. Existing pre-policy consumers continue using the workflow behavior at their pinned revision. Stable-release enforcement activates with the first published stable release containing the policy marker; new integrations wait for that release, and reviewed migrations update the gitlink and all callers to its exact commit together.

Harness owns shared standards, workflows, tools, baseline adapter, reusable CI and the integration contract. Consumers own application code, domain requirements, project workflows, project checks, release policy and repository governance. Both instruction sets load together for generated work-context tasks.

## Capabilities and repository map

| Entry point | What it provides |
|---|---|
| [`INDEX.md`](INDEX.md) · [`AGENTS.md`](AGENTS.md) | Mandatory reading order and root agent entrypoint |
| [`.ai/standards/`](.ai/standards/README.md) · [`.ai/workflows/`](.ai/workflows/README.md) | Shared policy and operating procedures |
| [`.ai/tasks/`](.ai/tasks/) | Harness development task records |
| [`tools/harness/core/`](tools/harness/core/README.md) | Snapshots, validation, adapter execution and work-context packaging |
| [`tools/harness/adapters/standard/`](tools/harness/adapters/standard/README.md) | Harness baseline validation |
| [`tools/harness/integration/`](tools/harness/integration/README.md) | Consumer setup, instruction composition and CI guide |
| [`tools/harness/session/`](tools/harness/session/README.md) | Session patch-tool documentation |
| [`.github/workflows/consumer-ci.yml`](.github/workflows/consumer-ci.yml) | Reusable consumer CI implementation |

## Branch routing and cleanup

Harness implementation PRs target `dev`. Stable promotion moves the exact current `dev` head to `main` through an explicit release PR; a `main`-to-`dev` synchronization follows before the next feature integration. The active `MainProtect` ruleset requires the `validate` check on both retained branches. See the [PR uniqueness and consolidation review](.ai/workflows/PR_REVIEW.md#pr-uniqueness-and-consolidation) and the [redundant branch cleanup procedure](.ai/workflows/WORKFLOW.md#redundant-branch-cleanup).

## Harness development and releases

Harness uses `main ← dev ← feature/*`: feature PRs target `dev`, each accepted development merge publishes a pre-release, and a separate promotion moves reviewed `dev` to stable `main`. Stable promotion is an explicit release decision; `main` is synchronized back into `dev` before the next feature integration.

Consumers choose their own branch, PR, CI and release models. See the [Harness release flow](#harness-development-and-releases) for versioning and publication details.
