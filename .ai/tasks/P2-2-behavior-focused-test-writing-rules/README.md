# Behavior-focused test-writing rules

## Original request

Add a Harness repository rule prohibiting tests that only check whether a literal string or formula is present in a particular file. Tests must verify behavior, branches and combinations instead of the presence of constants. Preserve repository-wide text-analysis tests, such as checks that remove clichés or AI-style wording, because they evaluate text behavior across the repository.

## Severity

Additive

## Priority

P2 — Improves the signal and reliability of tests without blocking current release work.

## Context and constraints

- Keep the rule in the canonical shared standards owner.
- Do not require new test frameworks, static analyzers or supporting tooling.
- Formula presence remains a specification/review responsibility; do not turn it into a brittle literal-presence test.
- Preserve repository-wide text-quality tests that analyze or transform text across the repository, including cliché and AI-style wording checks.
- Tests may assert exact output when that output is the observable behavior under test; the prohibition targets source-file presence assertions masquerading as behavior tests.

## Acceptance criteria

- The Harness standard explicitly prohibits tests whose only purpose is asserting that a specific literal string, formula, identifier, constant or snippet occurs in a particular source/document file.
- The standard directs tests toward observable behavior, decision branches, boundary cases and meaningful combinations.
- Repository-wide text-analysis tests remain explicitly allowed when they verify text-quality behavior across the repository.
- The wording does not require extra test infrastructure or weaken legitimate behavior assertions.

## Subtasks

- [x] Capture user request | Record the original request, constraints and acceptance criteria.
- [x] Define behavior-focused test policy | Add the canonical test-writing rule and explicit text-analysis exception.
- [x] Validate standards navigation | Check the updated standard and all affected links.
- [x] Review and hand off PR | Inspect the complete diff and report validation evidence.

## Pull-request allocation

- PR #135 — merged to `dev`; canonical policy in `.ai/standards/repository-standards.md`.


## Verification and handoff (2026-12-28)

- PR #135 added the behavior-focused test policy to the canonical repository standards and merged to `dev` on 2026-12-26.
- The standard prohibits tests whose only purpose is checking literal/formula presence in an individual source or document file; it directs tests to observable behavior, branches, boundaries and meaningful combinations. Repository-wide text-analysis tests and exact observable-output assertions remain allowed.
- Navigation verified: root `INDEX.md` links to `.ai/standards/README.md`; that index links to `repository-standards.md`.
- PR #135 exact-head CI run #51957492360 and Harness version validation run #51957492375 both completed successfully.
- No additional implementation or test infrastructure is required; this task is complete.
