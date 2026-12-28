# Reusable Work Harness

Harness gives AI agents a shared framework for software and documentation work: repository standards, repeatable workflows, portable tools, validation and CI integration. Consumer repositories add Harness as a Git submodule, usually at `.harness/`, and retain ownership of their project code and domain instructions.

> **Want to integrate Harness?** Tell your AI agent: **“Integrate the Harness.”**

The agent inspects the repository, proposes an integration that fits its workflow, gets the required owner decisions, implements the approved plan and validates the result.

## The consumer journey

1. **Inspect:** branches, PR history, releases, CI, protections and existing AI instructions.
2. **Map:** shared practices, project rules, local workflows, tool-specific instructions and conflicts.
3. **Propose:** branch/PR approach, instruction layout, CI scope, optional automation and required changes.
4. **Confirm:** approve the proposed workflow and owner-controlled settings.
5. **Integrate:** add the submodule, connect both instruction entrypoints and configure selected CI components.
6. **Validate:** instruction loading, links, scripts, CI behavior and the generated work-context package.
7. **Hand over:** receive the change summary, validation evidence, remaining owner actions and usage guidance.

The [consumer integration guide](tools/harness/integration/README.md) owns the detailed procedure and decision gate.

## Decisions and ownership

- **Branch and release model:** the agent recommends an approach based on repository evidence. You approve changes to branch responsibilities, PR routing and release flow.
- **CI scope:** adopt the reusable Harness baseline and select project-specific checks in [the target overlay](tools/harness/integration/README.md#add-the-target-overlay).
- **Repository governance:** branch protection, required checks, merge permissions and cleanup settings remain owner-controlled.
- **Optional automation:** select the closed-PR branch cleanup workflow when it fits the repository.
- **Harness revision:** reusable consumer CI requires the `.harness` gitlink and every Harness workflow caller to use the same exact current Harness `dev` commit. Pin updates are explicit, reviewed changes; CI reports stale pins.

Harness owns shared standards, workflows, tools, the baseline adapter, reusable CI and the integration contract. Consumers own application code, domain requirements, project workflows, project checks, release policy and repository governance. Consumer and Harness instruction sets load together for generated work-context tasks.

## Capabilities

| Capability | Includes |
|---|---|
| Agent guidance | Shared standards, session workflow, evidence, task ownership and PR review |
| Delivery workflow | Task capture, commit traceability, PR uniqueness, review and handoff |
| Repository tools | Snapshots, validation, adapter execution, Markdown checks and work-context packaging |
| Consumer CI | Reusable checks, freshness validation, work-context evidence and optional target checks |
| Maintenance | Optional closed-PR branch cleanup |

Start with the [repository index](INDEX.md) for mandatory reading and the canonical ownership map.

## Repository map

| Location | Purpose |
|---|---|
| [`INDEX.md`](INDEX.md) · [`AGENTS.md`](AGENTS.md) | Mandatory reading order and root agent entrypoint |
| [`.ai/standards/`](.ai/standards/README.md) · [`.ai/workflows/`](.ai/workflows/README.md) | Shared policy and procedures |
| [`.ai/tasks/`](.ai/tasks/) | Harness development task records |
| [`tools/harness/core/`](tools/harness/core/README.md) | Portable tools and work-context packaging |
| [`tools/harness/adapters/standard/`](tools/harness/adapters/standard/README.md) | Harness baseline validation |
| [`tools/harness/integration/`](tools/harness/integration/README.md) | Consumer integration guide |
| [`tools/harness/session/`](tools/harness/session/README.md) | Session patch-tool documentation |
| [`.github/workflows/consumer-ci.yml`](.github/workflows/consumer-ci.yml) | Reusable consumer CI implementation |

## Harness development and releases

Harness uses `main ← dev ← feature/*`: feature PRs target `dev`, each accepted development merge publishes a pre-release, and a separate promotion moves reviewed `dev` to stable `main`. Stable promotion is an explicit release decision; `main` is synchronized back into `dev` before the next feature integration.

This lifecycle governs Harness development. Consumers choose their own branch, PR, CI and release models. See the [Harness release flow](INDEX.md#harness-release-flow) for versioning and publication details.
