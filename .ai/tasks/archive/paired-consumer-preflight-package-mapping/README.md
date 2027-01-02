# Paired consumer preflight package mapping

## Original request

Follow-up finding from the Job Finding consumer integration: use the exact-head CI work-context package and complete the mandatory paired target + Harness preflight. The current runner does not resolve the target's `.harness/...` instruction paths to the sibling `harness/` package root.

## Severity

Fixes

## Priority

P1 - The mandatory consumer preflight cannot complete against the generated work-context package, blocking reliable continuation even when CI has supplied the exact paired source snapshot.

## Context and constraints

- Harness owns the reusable preflight runner, receipt tooling and generated work-context package format.
- The consumer owns its root index, README, agent instructions, target-specific standards/workflows and ignore rules.
- A generated consumer work-context package stores the target snapshot under `target/` and the selected Harness snapshot under sibling `harness/`; `target/.harness/` is intentionally excluded to avoid duplicating the submodule.
- The generated package index explicitly says target `.harness/...` links resolve against the sibling `harness/` root.
- The current `run_preflight.py` parses target index links, then resolves every path against the target root. It does not map `.harness/...` paths to the paired root, so a package-mode preflight fails on a required Harness source.
- The current consumer target index also uses plain path references instead of Markdown links. The target repository will normalize its index in its own consumer PR; this Harness task must test the canonical linked form and the paired-root mapping.
- The current Harness `dev` tree has no root `.gitignore`, despite the session workflow requiring `/snapshot/`, `__pycache__/` and `*.py[cod]` to be ignored. Restore the documented Harness-owned rules here. Consumer repositories must add the corresponding `/snapshot/` rule in their own `.gitignore`.
- Keep receipts revision-bound and preserve the existing manifest-backed snapshot mode. Do not initialize a synthetic Git repository or duplicate the Harness snapshot under the target root.
- PR #228 delivered the independent stable-release consumer pin policy and merged into dev on 2027-01-02. This paired-preflight task retains its own outcome and ownership.
- Do not modify consumer repositories from this Harness PR.

## Acceptance criteria

- In paired consumer package mode, target `.harness/INDEX.md` and other `.harness/...` links resolve to the exact paired Harness root.
- The runner emits and records mapped Harness sources under the target preflight invocation without copying the Harness tree into `target/`.
- Both target and Harness receipts bind to the exact revisions recorded by the installed snapshot manifests.
- Missing paired roots, missing mapped sources and unsafe paths fail closed with actionable diagnostics.
- The regression suite covers paired-root alias mapping, exact source receipts, missing-source behavior and snapshot-mode operation.
- The Harness root `.gitignore` exists and ignores `/snapshot/`, `__pycache__/` and `*.py[cod]`.
- The runner, receipt tests, documentation validation, fast adapter checks and exact-head Harness CI pass.

## Subtasks

- [x] Capture paired preflight failure and plan | Record the exact package-mode failure, ownership boundaries and acceptance criteria before implementation.
- [x] Implement paired-root path mapping | Resolve target `.harness/...` links through the paired Harness root without duplicating files.
- [x] Add package-mapping regression coverage | Verify mapped sources, receipts, unsafe paths and missing paired sources.
- [x] Restore Harness preflight ignore rules | Add and test the documented root `.gitignore` entries.
- [x] Run exact-head snapshot preflight | Verified the exact-head CI package and manifest-backed Harness preflight; all 19 required sources opened and the receipt completed.
- [x] Validate and review the PR | Completed the overlap review, fixed the executable-mode and PR-body findings, and passed full exact-head PR validation.
- [x] Merge and record the outcome | PR #230 merged into dev (merge commit 7404c047160a8d4adb0f62ada144bc9fc78568a3).

## Pull-request allocation

- Harness PR #230: merged into dev (merge commit 7404c047160a8d4adb0f62ada144bc9fc78568a3).

## Validation evidence

- Exact-head CI run #3847 completed successfully, including full repository validation and PR body format validation.
- The final exact-head source snapshot contains 155 manifest-listed files; all 155 were verified against Git blob hashes and sizes.
- Manifest-backed preflight on the exact branch revision completed with 19/19 required sources opened and a complete receipt.
- The expanded `test_run_preflight.sh` suite passed in CI, including paired-root mapping, missing-root/source rejection, unsafe-path rejection and paired snapshot receipts.
- `test_preflight_receipt.sh` passed locally; Harness freshness and required validation checks passed.
