# Pull request review workflow

This workflow is portable across Harness and consuming repositories. It defines review procedure; the independently loadable [PR reviewer role](../roles/PR_REVIEWER.md) defines the reviewer's responsibilities and boundaries.

## Entry and scope

1. Read the repository's mandatory instructions, standards and workflows in their canonical order. In a consumer, read both the target and Harness sets as required by the target index.
2. Load the PR reviewer role. Load additional specialist roles only when the task needs them.
3. Resolve the PR, intended base, exact head and complete change range from repository state. Record the PR number, base/head refs and a stable link that identifies the exact reviewed revision (for example, an exact-head CI run or immutable revision permalink). Do not paste raw commit identifiers into narrative review text.
4. Read the original user request, task acceptance criteria, PR description, prior review reports and relevant canonical design/contract owners.
5. Inventory every changed path. Identify relevant callers, consumers, tests, workflows and documentation that may be affected.

Do not proceed as a complete review when the base/head, change range or mandatory reading set is unknown.

## Pass 1 — architecture inventory

For every changed file, report its responsibility, canonical owner, reason for placement, dependency direction and suitability for extension/reuse in unrelated repositories.

Classify placement as:

- Correctly placed and scoped.
- Misplaced but reusable.
- Harmful to extension or reuse.

Identify missing ownership, duplicated authority, unnecessary dependencies and consumer-specific assumptions. This pass does not establish implementation correctness, runtime behavior, security or test coverage.

## Pass 2 and later — implementation review

Inspect every changed file and the relevant surrounding code. Review:

- Contract and behavior against the original request and acceptance criteria.
- Input validation, error handling, partial failure, retries, cleanup and recovery.
- State, persistence, ordering, concurrency and idempotency where applicable.
- Security boundaries, credentials, permissions, untrusted input and evidence integrity.
- Portability, dependency direction, configuration, extension points and consumer overrides.
- Tests, workflow event triggers, check conditions, artifacts and actual hosted results.
- Documentation ownership, links, examples and consistency with implementation.

For reusable changes, inspect at least one real consumer or a clearly scoped consumer fixture. State the difference between a fixture result and real-consumer runtime evidence.

## Evidence and findings

Use the evidence classes in [Evidence standards](../standards/evidence-standards.md). Keep observed facts, source claims, inferences, test results and unknowns separate.

Report each confirmed defect with severity, location, reproduction/evidence, impact, required correction and validation. Record risks and suggestions separately. Do not promote a possible issue to a confirmed defect without evidence.

Verify automated claims against their real trigger and run. Distinguish static checks, local tests, Harness self-tests, consumer CI and runtime acceptance. A skipped check is not a pass.

## Correction and re-review

1. Hand confirmed findings to the implementation owner; the reviewer role remains read-only.
2. Re-resolve the PR's exact head after each correction. Never compare results from different heads as though they were the same review.
3. Recheck every finding against the changed implementation and inspect for regressions or new defects.
4. In the report, classify prior findings as resolved, unchanged, regressed or not rechecked. Add new findings and explain dismissed findings.
5. Repeat implementation review until no blocker or major finding remains and all required validation evidence is present.

## Final review conclusion

Report the exact PR head and base, CI run/mode, checks executed and skipped, remaining findings, unresolved risks and consumer-validation status.

Recommend one of:

- **Ready:** required behavior and validation are supported; no material finding remains.
- **Ready with minor findings:** no blocker or major finding remains; each minor item has an explicit disposition.
- **Not ready:** a blocker/major finding remains, required evidence is missing, or the change violates an applicable contract.

The review recommendation does not approve or merge the PR. The user retains PR readiness, approval and merge authority. Follow the repository's pre-merge validation gate; do not require redundant post-merge CI.
