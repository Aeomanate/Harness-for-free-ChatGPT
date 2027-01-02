# Local tool discovery and capability verification

## Original request

"Create a pull request in Harness. Describe this finding and any other local tools."

## Severity

Additive

## Priority

P2 - Improves reliable use of the current execution environment; higher-priority active work retains precedence.

## Context and constraints

- The available local environment can contain useful tools that are absent from the agent's initial assumptions or prior summaries.
- Discover relevant executables, runtimes, libraries and browser binaries before reporting a capability as unavailable.
- Record executable path and version, then perform a minimal runtime check when the capability materially affects the task.
- Distinguish installed command-line tools, importable libraries, browser binaries, hosted-CI capabilities and unverified candidates.
- Keep environment-specific observations in task artefacts. Shared workflow documentation describes the discovery procedure and must not promise a fixed tool inventory.
- Keep discovery task-scoped and concise. Do not dump the complete PATH or unrelated package inventory.
- Use shell-first inspection. Do not install packages or download browser binaries without explicit approval.
- This task changes Harness-owned reusable workflow documentation only; consumer repositories remain out of scope.

## Acceptance criteria

- The canonical session workflow requires relevant local capability discovery before declaring a needed tool unavailable.
- The procedure covers executable lookup, version reporting and a minimal runtime/smoke test where useful.
- Browser checks distinguish Playwright availability from browser-binary availability and verify the actual executable used.
- Reports distinguish locally verified tools from CI-only, unverified or unavailable capabilities.
- A task artefact records the observed local tool inventory and exact verification evidence for this session.
- Documentation links, content policy and applicable Harness checks pass.

## Subtasks

- [x] Capture local tool inventory task | Record the original request, constraints, acceptance criteria and ordered plan.
- [x] Define local capability discovery | Add the canonical session procedure for locating and verifying relevant local tools.
- [x] Document verified local tool inventory | Record paths, versions and smoke-test evidence in a task artefact.
- [x] Validate discovery procedure | Fast CI passed content policy, workflow definitions, adapter checks and repetition review; the browser smoke test passed.
- [x] Preserve snapshot-first recovery guidance | Consolidate one canonical capability section and point Harness/consumer recovery to exact-head CI snapshots before Git Data API fallback.
- [x] Review PR scope and handoff | Confirmed current-dev refresh, single canonical capability/bootstrap sections, exact-head snapshot and owner readiness; full candidate CI remains the final merge gate.

## Pull-request allocation

- Harness PR #220 merged into dev (merge commit bbc7d3af88398565f330b6d660e32884739d706d).
