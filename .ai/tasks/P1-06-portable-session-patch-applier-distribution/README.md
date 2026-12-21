# Portable session patch-applier distribution

## Original request

Reconstruction from the user's request: make the session patch applier available as a portable agent-workflow tool, not merely as a script stored inside the Harness repository.

## Task number

06

## Severity

Additive

## Priority

P1 — High-value portable tooling; unrelated-consumer runtime acceptance remains outstanding.

## Context and constraints

- Dependency satisfied: PR #1 and PR #2 are merged.
- The tool must work against the Harness repository, consumer projects and arbitrary Git repositories.
- Do not require Harness to be installed, integrated or referenced by the target repository.
- Do not require consumer CI integration or changes to the target repository merely to use the applier.
- Preserve multi-branch and multi-PR application; operation must not depend on the currently checked-out branch.
- Keep the tool's distribution separate from Harness runtime/consumer-CI integration.
- Inspect the existing implementation and its contracts before choosing packaging or distribution mechanics; do not duplicate the applier or add compatibility layers without demonstrated need.

## Acceptance criteria

- A user can obtain and run the applier without first installing or integrating Harness in the target repository.
- The same canonical implementation works across Harness and unrelated Git repositories.
- Multi-branch/multi-PR patch application is tested and does not depend on the current branch.
- No consumer CI workflow, target-side installation or Harness runtime dependency is introduced.
- Documentation and tests demonstrate the complete agent-assisted workflow from obtaining the tool through validation.

## Subtasks

- [x] Record follow-up task | Capture scope, dependency and acceptance criteria.
- [ ] Audit the existing applier | Identify its true runtime dependencies, repository assumptions, inputs, outputs and safety guarantees.
- [ ] Define portable delivery | Choose a distribution mechanism usable from an agent-assisted ChatGPT online session and independent of the target repository.
- [ ] Separate tool from target | Ensure invocation does not require copying Harness files into the target or installing Harness there.
- [ ] Preserve multi-branch behavior | Verify patch batches can target multiple branches/PRs without relying on the caller's current branch.
- [ ] Preserve safety guarantees | Retain preflight validation, ordered application, failure handling and non-destructive Git state behavior.
- [ ] Document agent workflow | Specify how an agent obtains, configures, invokes and validates the tool with only the patch bundle/configuration inputs intended by the workflow.
- [ ] Validate independent use | Exercise the delivered tool against Harness and at least one unrelated consumer repository without Harness CI integration.
- [ ] Record maintenance ownership | Define where the canonical implementation lives and how updates reach users of the portable tool.

## Pull-request allocation

- Separate follow-on pull request; do not mix implementation into PR #1 or PR #2.
