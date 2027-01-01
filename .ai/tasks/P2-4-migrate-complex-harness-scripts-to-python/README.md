# Migrate complex Harness script logic to Python

## Original request

Reconstruction from the user's prior backlog decision:

> Move complex logic in Harness shell scripts into Python scripts. Keep Bash as thin entrypoint and glue wrappers. Start with the session patch applier, then review CI, snapshot and documentation utilities.

## Severity

Substantial

## Priority

P2 - The previously stated scheduling dependency is satisfied. This is an important maintainability and portability improvement; current P0/P1 owner actions retain precedence.

## Context and constraints

- The user explicitly deferred this work until Harness PR #1 and PR #2 were merged. Both are merged; the scheduling condition is satisfied.
- Python 3.10+ standard library is the implementation baseline. Check the interpreter and version before relying on it; do not install dependencies silently.
- Bash remains the stable entrypoint for shell-oriented callers. Keep wrappers small and focused on argument forwarding, environment setup and process execution.
- Preserve public CLI arguments, exit codes, stdout/stderr behavior, meaningful diagnostics and concise operation logging.
- Preserve the session patch applier's atomic publication, recovery data, resume-state behavior and regression coverage.
- Keep the tool portable when invoked from a consuming repository and independent of Harness CI integration.
- Start with the session patch applier. Then review CI, snapshot and documentation utilities for complex logic that benefits from Python.
- Migrate only logic that benefits from structured parsing, non-trivial transformations, algorithms or tests. Keep straightforward shell orchestration in Bash.
- Split independently reviewable script domains into focused implementation PRs. Keep this parent task as the shared migration plan and allocate each PR to its relevant subtask.
- The existing P1-0 portable session patch-applier distribution task retains its stable-channel publication and independent-consumer acceptance scope.

## Acceptance criteria

- The session patch applier's complex logic is owned by a tested Python module, with its Bash entrypoint preserving the established invocation contract.
- CLI arguments, exit codes, output streams, error diagnostics, atomic publication and recovery behavior remain covered by behavior-focused regression tests.
- The implementation uses Python 3.10+ standard-library modules and performs an explicit interpreter check.
- CI, snapshot and documentation utilities receive a candidate-by-candidate review. Each migration decision records the relevant complexity, benefits, costs and behavior contract.
- Any additional migration is delivered through a focused PR with exact task ownership and independent validation.
- Consumer invocation works through the documented Harness paths without requiring consumer-specific CI integration.
- Harness fast checks and the relevant full checks pass for each implementation PR.

## Dependencies

- Harness PR #1: merged.
- Harness PR #2: merged.
- P1-0 portable session patch-applier distribution: related task; its stable-channel and independent-consumer acceptance remain separately tracked.

## Ordered subtasks

- [x] Capture deferred migration request | Restore the previously agreed backlog item and scheduling condition.
- [ ] Inventory script candidates and contracts | Inspect patch applier, CI, snapshot and documentation utilities.
- [ ] Define Python module and wrapper boundaries | Preserve public invocation and execution contracts.
- [ ] Migrate session patch applier | Move complex logic into Python and retain a thin Bash entrypoint.
- [ ] Add patch-applier regression coverage | Verify CLI, failures, atomic publication and recovery behavior.
- [ ] Review CI utilities | Identify justified Python migrations and separate PR boundaries.
- [ ] Review snapshot utilities | Identify justified Python migrations and separate PR boundaries.
- [ ] Review documentation utilities | Identify justified Python migrations and separate PR boundaries.
- [ ] Validate portability and Harness checks | Verify consumer invocation, fast checks and relevant full checks.
- [ ] Allocate independent migration PRs | Keep each implementation domain separately reviewable.

## Pull-request allocation

- Backlog capture: PR #218. This PR records the deferred task only; implementation remains pending.
- Implementation PRs: pending candidate inventory and scope decomposition.
