# Portable session patch-applier distribution

## Original request

Reconstruction from the user's request: make the session patch applier available as a portable agent-workflow tool, not merely as a script stored inside the Harness repository.

## Severity

Additive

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
- [x] Fix regression fixture invocation | Run the non-executable runner through Bash in every fixture path.
- [x] Audit the existing applier | Confirm its one-argument bundle contract, Git/archive dependencies, clean-checkout preflight and atomic multi-branch publication.
- [x] Declare runtime prerequisites | Document every external command requirement and fail before path handling when a dependency is missing.
- [x] Validate remote identity | Reject split or multi-URL remotes before preparing branches so atomic publication targets the fetched repository.
- [x] Test dependency preflight | Verify missing commands fail before bundle path resolution.
- [x] Define portable delivery | Publish a versioned raw-script entry point at an immutable stable release tag.
- [x] Confirm stable source | Verify the immutable 1.10.0 tag contains the canonical runner at the documented path.
- [x] Separate tool from target | Keep the standalone runner outside the target checkout; require no Harness submodule or CI integration.
- [x] Preserve multi-branch behavior | Keep ordered dependent branch series and atomic publication independent of the caller's branch.
- [x] Preserve safety guarantees | Retain clean-tree preflight, manifest validation, temporary worktrees, failure recovery and atomic push.
- [x] Document agent workflow | Document immutable source acquisition, external storage, one-argument invocation and validation.
- [ ] Publish guarded runner in stable channel | After approved integration and release promotion, update download links to the stable tag containing the complete preflight.
- [ ] Validate independent use | Exercise the delivered tool against Harness and at least one unrelated consumer repository without Harness CI integration.
- [x] Record maintenance ownership | Keep one canonical runner in Harness and version its distribution links by stable release tag.
- [x] Preserve migration state | Carry verified implementation progress and remaining acceptance into the renamed priority folder.

## Verification

- Latest exact-head fast CI [run 50671373510](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50671373510) passed PR gates, workflow validation, all 12 fast checks, repetition review, the patch-applier contract (including missing-dependency preflight) and exact-head snapshot upload; full validation was skipped by draft policy.
- The stable-tag source file exists at the documented 1.10.0 path.
- The existing regression fixture invokes the runner from its Harness location against a separate temporary Git repository, without adding Harness files to the target.
- The missing-dependency preflight fixture installs its cleanup trap before the first assertion and emits a real newline in its PASS diagnostic, including on early failure paths.
- The fixture covers ordered dependent branches, atomic failure, retry and preservation of the original checkout.
- Exact-head non-draft PR validation [run 50820093603](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50820093603) passed all PR gates, workflow validation, fast and full repository checks, repetition review, patch-applier contract, exact-head snapshot and full validation enforcement.
- The remote-identity regression rejects a split fetch/push URL before bundle-path handling; the same fixture still exercises dependent branches, failure atomicity, retry and preservation of the original checkout.

## Validation boundary

- The existing regression fixture exercises a separate temporary target repository without Harness installation and covers two dependent branches, failure atomicity and retry.
- A separately hosted unrelated consumer repository has not yet been exercised; do not claim that acceptance criterion as complete.

## Pull-request allocation

- PR #45 — standalone acquisition and invocation documentation; the external-consumer runtime check remains open.
