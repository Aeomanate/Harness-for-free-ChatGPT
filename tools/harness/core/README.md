# Portable Harness core

Repository-neutral shell tools consumed through the Harness submodule. Do not copy or fork this directory into a target repository; keep consumer-specific commands and policy in the target-owned CI overlay.

- [`fetch_repo_snapshot.sh`](fetch_repo_snapshot.sh) - last-resort Git Data API snapshot recovery when an exact-head Actions snapshot cannot be obtained; follow the ordering and completeness checks in the [session workflow](../../../.ai/workflows/WORKFLOW.md#start-in-the-harness-repository-itself).
- [`build_snapshot.sh`](build_snapshot.sh) - package the lightweight source snapshot by default; optional `--repo-clone` creates a separate archive of a standalone full Git working tree with history and refs.
- [`install_snapshot.sh`](install_snapshot.sh) - safely install a source snapshot archive after manifest, path, size and blob-hash verification. Full repo-clone archives are extracted directly and do not use this installer.
- [`run-adapter-checks.sh`](run-adapter-checks.sh) - execute adapter `fast`, `full` and `pr` command groups; includes contract self-tests.
- [`check_syntax.sh`](check_syntax.sh) - validate shell syntax under `tools/harness/`.
- [`check_markdown_links.sh`](check_markdown_links.sh) - validate local Markdown links/images, reference labels, GitHub-style heading fragments and explicit HTML IDs/names.
- [`consumer-pin-policy.json`](consumer-pin-policy.json) - permanent marker shipped with the first stable release containing stable consumer-pin enforcement; preserve it in later releases.

The CI uploads `repo-snapshot-<sha>` and `repo-clone-<sha>` as separate artifacts for eligible exact-head runs. Retrieve the source snapshot for routine work; download the full repository archive only when Git history or refs are required. The archive contains a directly usable `.git` directory.

The ChatGPT-session-only bulk patch applier is deliberately outside this portable core. See [session patch delivery](../session/README.md); consuming repositories must not depend on it.

## Adapter contract

A version-1 adapter config contains a non-empty adapter identifier and optional `fast`, `full` and `pr` arrays. Each check has a name, a non-empty command argument array, optional `required_paths` and optional `working_directory`.

Missing prerequisites skip only that check and are reported. A command failure fails the run. Working directories are isolated in subshells.

Run the contract fixtures:

~~~bash
bash tools/harness/core/run-adapter-checks.sh --self-test
~~~

## Consumer integration

Consume the Harness as a Git submodule. Snapshot archives exclude submodule contents; direct gitlink paths and pinned commits remain in the manifest. The installer preflights member types and file/directory collisions before extraction, then verifies archive members and file contents against the manifest. Root-sensitive tools honor `HARNESS_WORKSPACE_ROOT` so commands invoked through a target repository submodule operate on the target tree. The Markdown link checker and commit-message checker also accept explicit `--root` overrides. The portable core does not require Node or Python. The adapter runner requires Bash, Git, jq and realpath; snapshot/context operations additionally use tar, zip/unzip, base64, sha256sum and standard text utilities.

## Local push validation

Run once before pushing:

~~~bash
bash .github/scripts/pre-push-check.sh
~~~

The command checks the outgoing commit range against task records, validates workflow definitions when workflow files changed, then runs the complete fast adapter group and changed-file repetition review. It requires a clean Git worktree and an available upstream ref (or `origin/HEAD` for a new branch). A failed or unavailable required check blocks the push.
