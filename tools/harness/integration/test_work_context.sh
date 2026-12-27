#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd -P)"
BUILDER="$REPO_ROOT/tools/harness/core/create_work_context.sh"
for tool in git tar zip unzip jq sha256sum; do command -v "$tool" >/dev/null 2>&1 || { printf 'missing test prerequisite: %s\n' "$tool" >&2; exit 2; }; done

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export GIT_CONFIG_GLOBAL="$TMP/gitconfig"
git config --global init.defaultBranch main
git config --global user.name "Harness Test"
git config --global user.email "harness-test@example.invalid"

mkdir -p "$TMP/harness-seed/tools/harness/core" "$TMP/harness-seed/tools/harness/utilities" "$TMP/harness-seed/tools/harness/integration" "$TMP/harness-seed/.ai/standards" "$TMP/harness-seed/.ai/workflows"
cp "$BUILDER" "$TMP/harness-seed/tools/harness/core/create_work_context.sh"
cp "$REPO_ROOT/tools/harness/core/build_snapshot.sh" "$TMP/harness-seed/tools/harness/core/build_snapshot.sh"
cp "$REPO_ROOT/tools/harness/core/check_syntax.sh" "$TMP/harness-seed/tools/harness/core/check_syntax.sh"
cp "$REPO_ROOT/tools/harness/core/run-adapter-checks.sh" "$TMP/harness-seed/tools/harness/core/run-adapter-checks.sh"
cp "$REPO_ROOT/tools/harness/core/check_markdown_links.sh" "$TMP/harness-seed/tools/harness/core/check_markdown_links.sh"
cp "$REPO_ROOT/tools/harness/utilities/check_commit_message.sh" "$TMP/harness-seed/tools/harness/utilities/check_commit_message.sh"
cp "$REPO_ROOT/tools/harness/integration/README.md" "$TMP/harness-seed/tools/harness/integration/README.md"
printf '# Harness index\n' > "$TMP/harness-seed/INDEX.md"
printf '# Harness instructions\n' > "$TMP/harness-seed/AGENTS.md"
printf '# Harness standards index\n' > "$TMP/harness-seed/.ai/standards/README.md"
printf '# Harness workflows index\n' > "$TMP/harness-seed/.ai/workflows/README.md"
printf 'Harness main v1\n' > "$TMP/harness-seed/README.md"
printf '1.4\n' > "$TMP/harness-seed/VERSION"
git -C "$TMP/harness-seed" init -q -b main
mkdir -p "$TMP/nested-seed"
printf 'Nested repository fixture\n' > "$TMP/nested-seed/README.md"
git -C "$TMP/nested-seed" init -q -b main
git -C "$TMP/nested-seed" add README.md
git -C "$TMP/nested-seed" commit -qm "Nested fixture"
git init -q --bare "$TMP/nested-origin.git"
git -C "$TMP/nested-seed" remote add origin "$TMP/nested-origin.git"
git -C "$TMP/nested-seed" push -q -u origin main
NESTED_SHA="$(git -C "$TMP/nested-seed" rev-parse HEAD)"
git -c protocol.file.allow=always -C "$TMP/harness-seed" submodule add -q "$TMP/nested-origin.git" vendor/nested
git -C "$TMP/harness-seed" add .
git -C "$TMP/harness-seed" commit -qm "Harness fixture v1"
git init -q --bare "$TMP/harness-origin.git"
git -C "$TMP/harness-seed" remote add origin "$TMP/harness-origin.git"
git -C "$TMP/harness-seed" push -q -u origin main
PINNED_SHA="$(git -C "$TMP/harness-seed" rev-parse HEAD)"

mkdir -p "$TMP/target"
git -C "$TMP/target" init -q -b main
git -C "$TMP/target" remote add origin "https://fixture:secret@example.invalid/acme/target.git"
printf 'Target fixture\n' > "$TMP/target/README.md"
printf 'Target-specific instructions\n' > "$TMP/target/AGENTS.md"
printf '# Target repository index\n\nRead the target instructions. Shared instructions: [Harness index](.harness/INDEX.md).\n' > "$TMP/target/INDEX.md"
mkdir -p "$TMP/target/.ai/standards" "$TMP/target/.ai/workflows" "$TMP/target/src"
printf '# Target standards\n' > "$TMP/target/.ai/standards/README.md"
printf '# Target workflows\n' > "$TMP/target/.ai/workflows/README.md"
printf 'Nested source instructions\n' > "$TMP/target/src/AGENTS.md"
mkdir -p "$TMP/target/.ai/tasks/01-target-consumer" "$TMP/target/docs/sub dir" "$TMP/target/.github/harness"
cat > "$TMP/target/.ai/tasks/01-target-consumer/README.md" <<'TASK'
# Target consumer task

## Original request

Exercise shared tools from a target repository.

## Subtasks

- [ ] Validate consumer workspace | Resolve tools from the target root.
TASK
cat > "$TMP/target/docs/index.md" <<'DOC'
[Other](other.md#other-section)
DOC
cat > "$TMP/target/docs/other.md" <<'DOC'
# Other Section
DOC
printf 'A path containing spaces.\n' > "$TMP/target/docs/sub dir/guide note.md"
jq -cn '{schema_version:1,adapter:"target-consumer",fast:[{name:"target workspace",required_paths:["README.md"],command:["pwd","-P"]}],full:[],pr:[],snapshot_report:[]}' > "$TMP/target/.github/harness/ci.json"
git -C "$TMP/target" add README.md INDEX.md AGENTS.md .ai src docs .github
git -C "$TMP/target" commit -qm "Create target fixture"
git -c protocol.file.allow=always -C "$TMP/target" submodule add -q "$TMP/harness-origin.git" .harness
git -C "$TMP/target" add .gitmodules .harness
git -C "$TMP/target" commit -qm "Add Harness submodule"

GITHUB_WORKSPACE="$TMP/target" HARNESS_WORKSPACE_ROOT="$TMP/target" bash "$TMP/target/.harness/tools/harness/core/check_syntax.sh" >/dev/null
printf 'PASS: Harness syntax scan stays anchored to its submodule when GITHUB_WORKSPACE is the target root\n'

output="$(HARNESS_WORKSPACE_ROOT="$TMP/target" bash "$TMP/target/.harness/tools/harness/core/run-adapter-checks.sh" fast .github/harness/ci.json)"
grep -Fq "$TMP/target" <<< "$output" || { echo 'adapter runner ignored target workspace root' >&2; exit 1; }
HARNESS_WORKSPACE_ROOT="$TMP/target" bash "$TMP/target/.harness/tools/harness/core/check_markdown_links.sh" docs/index.md >/dev/null
HARNESS_WORKSPACE_ROOT="$TMP/target" bash "$TMP/target/.harness/tools/harness/utilities/check_commit_message.sh" --subject '[Target consumer task] Validate consumer workspace: Check root resolution from submodule commands' >/dev/null
TARGET_SHA="$(git -C "$TMP/target" rev-parse HEAD)"

printf 'Harness main v2\n' > "$TMP/harness-seed/README.md"
git -C "$TMP/harness-seed" add README.md
git -C "$TMP/harness-seed" commit -qm "Advance Harness main"
git -C "$TMP/harness-seed" push -q origin main
LATEST_SHA="$(git -C "$TMP/harness-seed" rev-parse HEAD)"
HARNESS_WORKSPACE_ROOT="$TMP/target" bash "$TMP/target/.harness/tools/harness/core/create_work_context.sh" --harness-dir .harness --output "$TMP/work-context-default-main.zip"
unzip -p "$TMP/work-context-default-main.zip" manifest.json > "$TMP/default-main-manifest.json"
jq -e --arg latest "$LATEST_SHA" --arg pinned "$PINNED_SHA" '.harness.branch=="main" and .harness.commit==$latest and .harness.pinned_commit==$pinned' "$TMP/default-main-manifest.json" >/dev/null
unzip -p "$TMP/work-context-default-main.zip" INDEX.md | grep -Fq 'Snapshot of Harness `main` at `'"$LATEST_SHA"'`'
git -C "$TMP/target/.harness" fetch -q origin main
FETCHED_V2_SHA="$(git -C "$TMP/target/.harness" rev-parse FETCH_HEAD)"
[[ "$FETCHED_V2_SHA" == "$LATEST_SHA" ]] || { echo "Harness v2 fetch SHA mismatch" >&2; exit 1; }
ln -s README.md "$TMP/harness-seed/README-link.md"
git -C "$TMP/harness-seed" add README-link.md
git -C "$TMP/harness-seed" commit -qm "Add tracked symlink fixture"
git -C "$TMP/harness-seed" push -q origin main
SYMLINK_SHA="$(git -C "$TMP/harness-seed" rev-parse HEAD)"
git -C "$TMP/harness-seed" checkout -q -b dev "$LATEST_SHA"
printf 'Harness dev v1\n' > "$TMP/harness-seed/README.md"
git -C "$TMP/harness-seed" add README.md
git -C "$TMP/harness-seed" commit -qm "Advance Harness dev"
git -C "$TMP/harness-seed" push -q -u origin dev
DEV_SHA="$(git -C "$TMP/harness-seed" rev-parse HEAD)"
git -C "$TMP/harness-seed" checkout -q main
git -C "$TMP/target/.harness" fetch -q origin main
[[ "$(git -C "$TMP/target/.harness" rev-parse FETCH_HEAD)" == "$SYMLINK_SHA" ]] || { echo "Harness symlink fixture fetch SHA mismatch" >&2; exit 1; }
git -C "$TMP/target/.harness" fetch -q origin dev
[[ "$(git -C "$TMP/target/.harness" rev-parse FETCH_HEAD)" == "$DEV_SHA" ]] || { echo "Harness dev fixture fetch SHA mismatch" >&2; exit 1; }

HARNESS_WORKSPACE_ROOT="$TMP/target" GITHUB_REPOSITORY="acme/target" GITHUB_REF_NAME="main" \
  bash "$TMP/target/.harness/tools/harness/core/build_snapshot.sh"
jq -e --arg pinned "$PINNED_SHA" 'any(.submodules[]; .path==".harness" and .commit==$pinned) and all(.files[]; .path != ".harness")' "$TMP/target/snapshot/snapshot.json" >/dev/null
! tar -tzf "$TMP/target/snapshot/source.tar.gz" | grep -q '^\.harness/'
mv "$TMP/target/snapshot" "$TMP/snapshot-original"
mkdir -p "$TMP/snapshot-outside"
ln -s "$TMP/snapshot-outside" "$TMP/target/snapshot"
if HARNESS_WORKSPACE_ROOT="$TMP/target" GITHUB_REPOSITORY="acme/target" GITHUB_REF_NAME="main" bash "$TMP/target/.harness/tools/harness/core/build_snapshot.sh" >/dev/null 2>&1; then echo "snapshot builder accepted a symlink output root" >&2; exit 1; fi
[[ -z "$(find "$TMP/snapshot-outside" -mindepth 1 -print -quit)" ]] || { echo "snapshot builder wrote through an output symlink" >&2; exit 1; }
rm "$TMP/target/snapshot"
mv "$TMP/snapshot-original" "$TMP/target/snapshot"
ln -s "$TMP/outside-files.jsonl" "$TMP/target/snapshot/files.jsonl"
if HARNESS_WORKSPACE_ROOT="$TMP/target" GITHUB_REPOSITORY="acme/target" GITHUB_REF_NAME="main" bash "$TMP/target/.harness/tools/harness/core/build_snapshot.sh" >/dev/null 2>&1; then echo "snapshot builder accepted a symlink output file" >&2; exit 1; fi
[[ ! -e "$TMP/outside-files.jsonl" ]] || { echo "snapshot builder followed an output-file symlink" >&2; exit 1; }
rm "$TMP/target/snapshot/files.jsonl"
printf 'untracked submodule content\n' > "$TMP/target/.harness/untracked.txt"

[[ "$(git -C "$TMP/target/.harness" rev-parse HEAD)" == "$PINNED_SHA" ]] || { echo 'submodule did not retain expected pinned revision' >&2; exit 1; }
if HARNESS_WORKSPACE_ROOT="$TMP/target" bash "$TMP/target/.harness/tools/harness/core/create_work_context.sh" --harness-dir .harness --harness-ref main --harness-commit "$SYMLINK_SHA" --output "$TMP/symlink-context.zip" >/dev/null 2>&1; then echo "work-context builder accepted a tracked symlink" >&2; exit 1; fi
[[ ! -e "$TMP/symlink-context.zip" ]] || { echo "work-context builder published a partial symlink package" >&2; exit 1; }
if HARNESS_WORKSPACE_ROOT="$TMP/target" bash "$TMP/target/.harness/tools/harness/core/create_work_context.sh" --harness-dir .harness --harness-ref main --harness-commit "$LATEST_SHA" --output "$TMP/target/context.zip" >/dev/null 2>&1; then echo "work-context builder allowed output inside target tree" >&2; exit 1; fi
[[ ! -e "$TMP/target/context.zip" ]] || { echo "work-context builder created target-tree output" >&2; exit 1; }
HARNESS_WORKSPACE_ROOT="$TMP/target" bash "$TMP/target/.harness/tools/harness/core/create_work_context.sh" --harness-dir .harness --harness-ref dev --harness-commit "$DEV_SHA" --output "$TMP/work-context-dev.zip"
unzip -p "$TMP/work-context-dev.zip" manifest.json > "$TMP/dev-manifest.json"
jq -e --arg dev "$DEV_SHA" --arg pinned "$PINNED_SHA" '.harness.branch=="dev" and .harness.commit==$dev and .harness.pinned_commit==$pinned' "$TMP/dev-manifest.json" >/dev/null
unzip -p "$TMP/work-context-dev.zip" INDEX.md | grep -Fq 'Snapshot of Harness `dev` at `'"$DEV_SHA"'`'
unzip -p "$TMP/work-context-dev.zip" harness/README.md | grep -qx 'Harness dev v1'

HARNESS_WORKSPACE_ROOT="$TMP/target" bash "$TMP/target/.harness/tools/harness/core/create_work_context.sh" --harness-dir .harness --harness-commit "$LATEST_SHA" --output "$TMP/work-context-exact.zip"
unzip -p "$TMP/work-context-exact.zip" manifest.json > "$TMP/exact-manifest.json"
jq -e --arg latest "$LATEST_SHA" '.harness.branch==null and .harness.commit==$latest' "$TMP/exact-manifest.json" >/dev/null
unzip -p "$TMP/work-context-exact.zip" INDEX.md | grep -Fq 'Exact selected Harness commit `'"$LATEST_SHA"'`; source ref not supplied.'

if HARNESS_WORKSPACE_ROOT="$TMP/target" bash "$TMP/target/.harness/tools/harness/core/create_work_context.sh" --harness-dir .harness --harness-ref invalid --harness-commit "$LATEST_SHA" --output "$TMP/work-context-invalid-ref.zip" >/dev/null 2>&1; then
  echo 'builder accepted an unsupported Harness ref' >&2; exit 1
fi

HARNESS_WORKSPACE_ROOT="$TMP/target" bash "$TMP/target/.harness/tools/harness/core/create_work_context.sh" --harness-dir .harness --harness-ref main --harness-commit "$LATEST_SHA" --output "$TMP/work-context.zip"

unzip -tq "$TMP/work-context.zip"
unzip -p "$TMP/work-context.zip" manifest.json > "$TMP/manifest.json"
! grep -q 'secret' "$TMP/manifest.json"
jq -e --arg target "$TARGET_SHA" --arg latest "$LATEST_SHA" --arg pinned "$PINNED_SHA" --arg nested "$NESTED_SHA" '.target.commit==$target and .target.repository=="https://example.invalid/acme/target.git" and any(.target.submodules[]; .path==".harness" and .commit==$pinned) and .harness.branch=="main" and .harness.commit==$latest and .harness.pinned_commit==$pinned and any(.harness.submodules[]; .path=="vendor/nested" and .commit==$nested) and .file_count>0' "$TMP/manifest.json" >/dev/null
unzip -p "$TMP/work-context.zip" target/README.md | grep -qx 'Target fixture'
unzip -p "$TMP/work-context.zip" target/AGENTS.md | grep -qx 'Target-specific instructions'
unzip -p "$TMP/work-context.zip" 'target/docs/sub dir/guide note.md' | grep -qx 'A path containing spaces.'
unzip -p "$TMP/work-context.zip" harness/README.md | grep -qx 'Harness main v2'
unzip -p "$TMP/work-context.zip" harness/VERSION | grep -qx '1.4'
unzip -p "$TMP/work-context.zip" harness/tools/harness/integration/README.md | grep -q 'Instruction authority and conflict resolution'
unzip -p "$TMP/work-context.zip" INDEX.md | grep -q 'Ownership'
unzip -p "$TMP/work-context.zip" INDEX.md | grep -q 'harness/tools/harness/integration/README.md'
unzip -p "$TMP/work-context.zip" INDEX.md | grep -q 'Instruction authority'
unzip -p "$TMP/work-context.zip" INDEX.md | grep -q 'does not restate or override those rules'
unzip -p "$TMP/work-context.zip" target/.ai/standards/README.md | grep -qx '# Target standards'
unzip -p "$TMP/work-context.zip" target/.ai/workflows/README.md | grep -qx '# Target workflows'
unzip -p "$TMP/work-context.zip" INDEX.md | grep -q 'nested `AGENTS.md`'
unzip -p "$TMP/work-context.zip" INDEX.md | grep -Fq 'Always inspect root and nested `AGENTS.md`, `CLAUDE.md`, editor/agent and tool-specific instruction files in the target'
unzip -p "$TMP/work-context.zip" INDEX.md | grep -Fq 'both root `INDEX.md` files'
unzip -p "$TMP/work-context.zip" INDEX.md | grep -Fq 'both root `AGENTS.md` entrypoints (when present) as one paired preflight'
unzip -p "$TMP/work-context.zip" INDEX.md | grep -Fq 'Only after both mandatory instruction sets and the integration guide are loaded'
unzip -p "$TMP/work-context.zip" INDEX.md | grep -Fq 'load each before acting in its documented scope'
unzip -p "$TMP/work-context.zip" INDEX.md | grep -Fq 'mandatory for every consumer work-context task'
INDEX_TEXT="$(unzip -p "$TMP/work-context.zip" INDEX.md)"
PAIR_LINE="$(grep -nF 'both root `INDEX.md` files' <<< "$INDEX_TEXT" | head -n1 | cut -d: -f1)"
HARNESS_SET_LINE="$(grep -nF 'Follow the complete Harness root-index order' <<< "$INDEX_TEXT" | head -n1 | cut -d: -f1)"
GUIDE_LINE="$(grep -nF 'Read the canonical Harness consumer [integration guide]' <<< "$INDEX_TEXT" | head -n1 | cut -d: -f1)"
TARGET_SET_LINE="$(grep -nF 'Follow the target `INDEX.md` mandatory reading order' <<< "$INDEX_TEXT" | head -n1 | cut -d: -f1)"
TASK_LINE="$(grep -nF 'Only after both mandatory instruction sets and the integration guide are loaded' <<< "$INDEX_TEXT" | head -n1 | cut -d: -f1)"
[[ -n "$PAIR_LINE" && -n "$HARNESS_SET_LINE" && -n "$GUIDE_LINE" && -n "$TARGET_SET_LINE" && -n "$TASK_LINE" ]] || { echo 'generated index omits a required instruction-loading stage' >&2; exit 1; }
(( PAIR_LINE < HARNESS_SET_LINE && HARNESS_SET_LINE < GUIDE_LINE && GUIDE_LINE < TARGET_SET_LINE && TARGET_SET_LINE < TASK_LINE )) || { echo 'generated index reading order does not load both instruction sets and the integration contract before task work' >&2; exit 1; }
unzip -p "$TMP/work-context.zip" target/INDEX.md | grep -qx '# Target repository index'
unzip -p "$TMP/work-context.zip" target/INDEX.md | grep -Fq '.harness/INDEX.md'
unzip -p "$TMP/work-context.zip" harness/INDEX.md | grep -qx '# Harness index'
unzip -p "$TMP/work-context.zip" INDEX.md | grep -Fq 'target `.harness/...` links refer to the sibling `harness/...` root'
unzip -p "$TMP/work-context.zip" target/src/AGENTS.md | grep -qx 'Nested source instructions'
! unzip -Z1 "$TMP/work-context.zip" | grep -q '^target/\.harness/'
! unzip -Z1 "$TMP/work-context.zip" | grep -q '^harness/vendor/nested/'
[[ "$(git -C "$TMP/target/.harness" rev-parse HEAD)" == "$PINNED_SHA" ]] || { echo 'builder changed submodule checkout' >&2; exit 1; }

ORIGINAL_ARCHIVE_SHA="$(sha256sum "$TMP/work-context.zip" | awk '{print $1}')"
if bash "$TMP/target/.harness/tools/harness/core/create_work_context.sh" --target-dir "$TMP/target" --harness-dir .harness --output "$TMP/work-context.zip" >/dev/null 2>&1; then
  echo 'builder overwrote an existing output' >&2; exit 1
fi
[[ "$(sha256sum "$TMP/work-context.zip" | awk '{print $1}')" == "$ORIGINAL_ARCHIVE_SHA" ]] || { echo 'existing output changed after rejected overwrite' >&2; exit 1; }
printf 'protected output\n' > "$TMP/protected.zip"
ln -s "$TMP/protected.zip" "$TMP/symlink.zip"
if bash "$TMP/target/.harness/tools/harness/core/create_work_context.sh" --target-dir "$TMP/target" --harness-dir .harness --output "$TMP/symlink.zip" >/dev/null 2>&1; then
  echo 'builder accepted a symlink output' >&2; exit 1
fi
[[ -L "$TMP/symlink.zip" ]] || { echo 'builder replaced the output symlink' >&2; exit 1; }
grep -qx 'protected output' "$TMP/protected.zip"
git -C "$TMP/target" rm -q INDEX.md
git -C "$TMP/target" commit -qm "Remove target index for fallback fixture"
git -C "$TMP/target" remote set-url origin "ssh://target-user:target-secret@example.invalid/acme/target.git"
git -C "$TMP/target/.harness" remote set-url origin "ssh://harness-user:harness-secret@example.invalid/Aeomanate/Harness-for-free-ChatGPT.git"
HARNESS_WORKSPACE_ROOT="$TMP/target" bash "$TMP/target/.harness/tools/harness/core/create_work_context.sh" --harness-dir .harness --harness-ref main --harness-commit "$LATEST_SHA" --output "$TMP/work-context-no-index.zip"
unzip -p "$TMP/work-context-no-index.zip" manifest.json > "$TMP/ssh-manifest.json"
jq -e '.target.repository=="ssh://example.invalid/acme/target.git" and .harness.repository=="ssh://example.invalid/Aeomanate/Harness-for-free-ChatGPT.git"' "$TMP/ssh-manifest.json" >/dev/null
! grep -Eq 'target-user|harness-user|target-secret|harness-secret' "$TMP/ssh-manifest.json"
unzip -tq "$TMP/work-context-no-index.zip"
! unzip -Z1 "$TMP/work-context-no-index.zip" | grep -qx 'target/INDEX.md'
unzip -p "$TMP/work-context-no-index.zip" INDEX.md | grep -Fq 'If target `INDEX.md` is absent, read every file under target `.ai/standards/` and `.ai/workflows/`.'
unzip -p "$TMP/work-context-no-index.zip" target/.ai/standards/README.md | grep -qx '# Target standards'
unzip -p "$TMP/work-context-no-index.zip" target/.ai/workflows/README.md | grep -qx '# Target workflows'
git -C "$TMP/target" remote set-url origin "git+ssh://target-user:target-secret@example.invalid/acme/target.git"
git -C "$TMP/target/.harness" remote set-url origin "git+ssh://harness-user:harness-secret@example.invalid/Aeomanate/Harness-for-free-ChatGPT.git"
HARNESS_WORKSPACE_ROOT="$TMP/target" bash "$TMP/target/.harness/tools/harness/core/create_work_context.sh" --harness-dir .harness --harness-ref main --harness-commit "$LATEST_SHA" --output "$TMP/work-context-git-ssh.zip"
unzip -p "$TMP/work-context-git-ssh.zip" manifest.json > "$TMP/git-ssh-manifest.json"
jq -e '.target.repository=="git+ssh://example.invalid/acme/target.git" and .harness.repository=="git+ssh://example.invalid/Aeomanate/Harness-for-free-ChatGPT.git"' "$TMP/git-ssh-manifest.json" >/dev/null
! grep -Eq 'target-user|harness-user|target-secret|harness-secret' "$TMP/git-ssh-manifest.json"
unzip -tq "$TMP/work-context-git-ssh.zip"
git -C "$TMP/target" remote set-url origin "target-user@example.invalid:acme/target.git"
git -C "$TMP/target/.harness" remote set-url origin "harness-user@example.invalid:Aeomanate/Harness-for-free-ChatGPT.git"
HARNESS_WORKSPACE_ROOT="$TMP/target" bash "$TMP/target/.harness/tools/harness/core/create_work_context.sh" --harness-dir .harness --harness-ref main --harness-commit "$LATEST_SHA" --output "$TMP/work-context-scp.zip"
unzip -p "$TMP/work-context-scp.zip" manifest.json > "$TMP/scp-manifest.json"
jq -e '.target.repository=="example.invalid:acme/target.git" and .harness.repository=="example.invalid:Aeomanate/Harness-for-free-ChatGPT.git"' "$TMP/scp-manifest.json" >/dev/null
! grep -Eq 'target-user|harness-user|target-secret|harness-secret' "$TMP/scp-manifest.json"
unzip -tq "$TMP/work-context-scp.zip"
git -C "$TMP/target" remote set-url origin "https://example.invalid/acme/target.git"
git -C "$TMP/target/.harness" remote set-url origin "https://example.invalid/Aeomanate/Harness-for-free-ChatGPT.git"
HARNESS_WORKSPACE_ROOT="$TMP/target" bash "$TMP/target/.harness/tools/harness/core/create_work_context.sh" --harness-dir .harness --harness-ref main --harness-commit "$LATEST_SHA" --output "$TMP/work-context-clean.zip"
unzip -p "$TMP/work-context-clean.zip" manifest.json > "$TMP/clean-manifest.json"
jq -e '.target.repository=="https://example.invalid/acme/target.git" and .harness.repository=="https://example.invalid/Aeomanate/Harness-for-free-ChatGPT.git"' "$TMP/clean-manifest.json" >/dev/null
unzip -tq "$TMP/work-context-clean.zip"
printf '[work-context-test] PASS target-without-index fallback=verified; URI and SCP credential redaction=verified\n'
printf '[work-context-test] PASS target=%s harness_main=%s harness_dev=%s harness_pin=%s output-safety=verified\n' "$TARGET_SHA" "$LATEST_SHA" "$DEV_SHA" "$PINNED_SHA"
