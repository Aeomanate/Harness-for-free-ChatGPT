# Harness architecture

## Ownership boundaries

| Location | Owns | Must not contain |
|---|---|---|
| `.ai/rules/`, `.ai/workflows/` | Assistant policies and operating procedures | Executable scripts |
| `tools/harness/core/` | Repository-neutral snapshots, adapter runner and Markdown/shell utilities | Repository identity, domain checks, session delivery or CI-provider API code |
| `tools/harness/adapters/standard/` | Harness repository's own baseline checks | Consumer-specific checks or target configuration |
| Target repository CI overlay | Optional target-owned checks | Copies or modifications of Harness core |
| `tools/harness/utilities/` | Optional reusable maintenance utilities | Consumer-specific assumptions |
| `tools/harness/session/` | ChatGPT-session-only bulk patch delivery to a user's local checkout | Consumer runtime dependencies or reusable CI entry points |
| `.github/workflows/` | CI event wiring and job sequencing | Domain validation implementation |
| `.github/scripts/` | Provider-specific API helpers using the runner's authenticated toolkit | Portable core or consumer policy |

## Portable core

The core owns exact-head Git Data API snapshot ingestion and verification, CI snapshot packaging, safe snapshot installation, a versioned adapter command runner, local Markdown link validation and shell syntax checks.

The core uses shell utilities and has no Node, Python, CI-provider or repository-identity dependency. Authenticated API calls are supplied by the connected GitHub service or CI toolkit outside the core.

## Session delivery tools

`tools/harness/session/` is for the assistant's online-session handoff only. Its patch applier transfers large batches created in the ChatGPT local working container to a user's local checkout through one reviewed archive. It is not installed in consuming repositories and is not called by reusable consumer CI. See its [contract and usage](session/README.md).

## Adapter contract

A version-1 adapter config groups named command checks into `fast`, `full` and `pr` modes. The [core README](core/README.md) owns the command schema, path constraints and execution behavior.

The standard adapter at `tools/harness/adapters/standard/ci.json` is the Harness repository's baseline, not a consumer template. A target may add an overlay at `.github/harness/ci.json` in its own repository. The reusable consumer workflow runs the standard adapter and optional target overlay as separate sequential steps in one job. GitHub Actions continues after either step fails and a final step combines their outcomes into the job's required status.

The target overlay may invoke shared Harness utilities through the submodule path from the target root. Keep target-specific scripts and configuration outside the Harness submodule; do not copy shared utilities into the target.

## CI boundary

CI workflows call adapter entry points and snapshot tools. GitHub event context, permissions and API actions stay in workflow YAML and GitHub-maintained actions; they are not imported into the portable core.

Fast checks should be inexpensive. Full checks are deliberate repository-wide validation. The standard adapter's full group includes the Harness repetition inventory; consumer CI additionally scans the target repository on every non-draft PR event. The consumer workflow owns event routing and report production; the [session workflow](../../.ai/workflows/WORKFLOW.md#implementation-and-validation) owns assistant-side validation review and handoff. Snapshot creation is independent of full validation: an exact-head snapshot is an input artifact, not evidence that validation passed.

## Consumer CI lifecycle

The reusable workflow at `.github/workflows/consumer-ci.yml` owns target checkout, ephemeral Harness-main refresh, baseline/overlay sequencing, work-context artifact creation and failed-full draft restoration. GitHub Actions handles step conditions and failure aggregation inside one job; no custom composition runner or second restoration job is needed. The target gitlink remains a reproducible historical pin; each CI run resolves and records the latest Harness main independently. The work-context builder receives that exact tested SHA and verifies it in the package manifest.
