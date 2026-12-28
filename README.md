# Reusable Work Harness

Harness gives AI agents a shared operating framework for software and documentation work: repository standards, repeatable workflows, portable tools, validation and CI integration. A consumer repository adds Harness as a Git submodule, usually at `.harness/`, and keeps its project-specific instructions and code in its own repository.

> **Want to integrate Harness?** Tell your AI agent: **“Integrate the Harness.”**

The agent will inspect the repository, propose an integration that fits its workflow, ask for owner decisions where needed, implement the approved plan and validate the result.

## The consumer journey

1. **Inspect the repository.** Review its branches, PR history, release process, CI, protections and existing AI instructions.
2. **Map instruction ownership.** Identify shared practices, project rules, local workflows, tool-specific instructions and existing conflicts.
3. **Propose an integration.** Present the branch/PR approach, instruction layout, CI scope, optional automation and required changes.
4. **Confirm decisions.** You approve the proposed workflow and any owner-controlled settings, such as branch protection, merge permissions and automatic branch cleanup.
5. **Integrate Harness.** Add the submodule, connect the consumer and Harness instruction entrypoints, and configure the selected CI and optional components.
6. **Validate the setup.** Check instruction loading, links, scripts, CI behavior and the generated work-context package.
7. **Hand over.** Receive a concise change summary, validation evidence, remaining owner actions and instructions for day-to-day use.

The [consumer integration guide](tools/harness/integration/README.md) owns the detailed procedure, decision gate and validation contract.

## Decisions and operating boundaries

- **Branch and release model:** the agent uses repository evidence to recommend an approach that fits the existing development process. You approve any changes to branch responsibilities, PR routing or release flow.
- **CI scope:** choose the reusable Harness baseline and any project-specific checks in [`.github/harness/ci.json`](tools/harness/integration/README.md#add-the-target-overlay).
- **Repository governance:** branch protection, required checks, merge permissions and branch cleanup settings remain owner-controlled.
- **Optional automation:** select the closed-PR branch cleanup workflow when it fits the repository's governance model.
- **Harness revision:** when using reusable consumer CI, the `.harness` gitlink and every Harness workflow caller use the same exact current Harness `dev` commit. Pin updates are explicit, reviewed changes; CI reports stale pins.

Consumers own application code, domain requirements, project workflows, project checks, release policy and repository governance. Harness owns reusable standards, workflows, tools, the baseline adapter, reusable CI and the integration contract. Consumer and Harness instruction sets are loaded together for every generated work-context task.

## What Harness provides

| Capability | What it covers |
|---|---|
| Shared agent guidance | Repository standards, session workflow, evidence, task ownership and PR review |
| Task and delivery workflow | Task capture, commit traceability, PR uniqueness, review and handoff |
| Portable repository tools | Snapshots, validation, adapter execution, Markdown checks and work-context packaging |
| Consumer CI | Reusable baseline checks, freshness validation, work-context evidence and optional target checks |
| Optional maintenance | Closed-PR branch cleanup through a separately configured reusable workflow |

Start with the [repository index](INDEX.md) for mandatory reading and the canonical ownership map.

## Repository map

| Location | Purpose |
|---|---|
| [`INDEX.md`](INDEX.md) | Mandatory reading order and component ownership |
| [`AGENTS.md`](AGENTS.md) | Root agent entrypoint |
| [`.ai/standards/`](.ai/standards/README.md) | Shared repository-wide standards |
| [`.ai/workflows/`](.ai/workflows/README.md) | Shared operating and delivery procedures |
| [`.ai/tasks/`](.ai/tasks/) | Harness development task records |
| [`tools/harness/core/`](tools/harness/core/README.md) | Portable tools, validation and work-context packaging |
| [`tools/harness/adapters/standard/`](tools/harness/adapters/standard/README.md) | Harness baseline validation configuration |
| [`tools/harness/integration/`](tools/harness/integration/README.md) | Canonical consumer integration guide |
| [`tools/harness/session/`](tools/harness/session/README.md) | Session patch-tool documentation |
| [`.github/workflows/`](.github/workflows/) | Harness CI and reusable consumer workflows |

## Harness development and releases

Harness itself uses `main ← dev ← feature/*`: feature PRs target `dev`, each accepted development merge publishes a development pre-release, and a separate promotion moves the reviewed `dev` state to stable `main`. Stable promotion remains an explicit release decision; `main` is synchronized back into `dev` before the next feature integration.

This lifecycle governs development of Harness. Consumer repositories choose their own branch, PR, CI and release models. See the [Harness release flow](INDEX.md#harness-release-flow) for versioning and publication details.
