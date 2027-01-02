#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${TARGET_ROOT:-${GITHUB_WORKSPACE:-$PWD}}"
HARNESS_ROOT="${HARNESS_ROOT:-}"
TARGET_HEAD_SHA="${TARGET_HEAD_SHA:-}"
CURRENT_BASE_SHA="${CURRENT_BASE_SHA:-}"
HARNESS_TESTED_SHA="${HARNESS_TESTED_SHA:-}"
HARNESS_CURRENT_SHA="${HARNESS_CURRENT_SHA:-}"
SELF_TEST=0
SELF_REPOSITORY=0
SYNCHRONIZATION_PR=0
PATH_FROM=""
PATH_TO=""

fail(){ printf '[harness-freshness] ERROR: %s\n' "$*" >&2; exit 2; }
log(){ printf '[harness-freshness] %s\n' "$*"; }
usage(){
  cat <<'USAGE'
Usage:
  check_harness_freshness.sh --target-head SHA --current-base SHA
    --harness-root PATH --harness-tested SHA --harness-current SHA
    [--target-root PATH] [--synchronization-pr]
  check_harness_freshness.sh --self-test
  check_harness_freshness.sh --self-repository --target-head SHA --current-base SHA
USAGE
}
while (($#)); do
  case "$1" in
    --target-root) (($# >= 2)) || fail '--target-root requires a path'; ROOT="$2"; shift 2 ;;
    --target-head) (($# >= 2)) || fail '--target-head requires a SHA'; TARGET_HEAD_SHA="$2"; shift 2 ;;
    --current-base) (($# >= 2)) || fail '--current-base requires a SHA'; CURRENT_BASE_SHA="$2"; shift 2 ;;
    --harness-root) (($# >= 2)) || fail '--harness-root requires a path'; HARNESS_ROOT="$2"; shift 2 ;;
    --harness-tested) (($# >= 2)) || fail '--harness-tested requires a SHA'; HARNESS_TESTED_SHA="$2"; shift 2 ;;
    --harness-current) (($# >= 2)) || fail '--harness-current requires a SHA'; HARNESS_CURRENT_SHA="$2"; shift 2 ;;
    --self-test) SELF_TEST=1; shift ;;
    --self-repository) SELF_REPOSITORY=1; shift ;;
    --synchronization-pr) SYNCHRONIZATION_PR=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
done

is_sha(){ [[ "$1" =~ ^[0-9a-f]{40}$ ]]; }
is_target_harness_path(){
  case "$1" in
    .ai/tasks/*|.ai/artefacts/*)
      return 1 ;;
    .harness|.harness/*|.github/harness|.github/harness/*|.github/scripts/*|.github/instructions/*|.github/copilot-instructions.md|AGENTS.md|CLAUDE.md|GEMINI.md|INDEX.md|.ai/*|tools/harness|tools/harness/*)
      return 0 ;;
    */AGENTS.md|*/CLAUDE.md|*/GEMINI.md|*/.github/copilot-instructions.md)
      return 0 ;;
    .github/workflows/*)
      local readable=0
      for ref in "$PATH_FROM" "$PATH_TO"; do
        if git -C "$ROOT" show "$ref:$1" >/dev/null 2>&1; then
          readable=1
          if git -C "$ROOT" show "$ref:$1" 2>/dev/null | grep -Eq 'Aeomanate/Harness-for-free-ChatGPT/.github/workflows/(consumer-ci.yml|merge-deleter-reusable.yml)'; then return 0; fi
        fi
      done
      ((readable)) || return 0
      return 1 ;;
    .github/ISSUE_TEMPLATE/*|.github/PULL_REQUEST_TEMPLATE/*|.github/CODEOWNERS|.github/FUNDING.yml|.github/dependabot.yml)
      return 1 ;;
    .github/*)
      return 0 ;;
    *) return 1 ;;
  esac
}
is_harness_repo_path(){
  case "$1" in
    .ai/tasks/*|.ai/artefacts/*)
      return 1 ;;
    AGENTS.md|CLAUDE.md|GEMINI.md|INDEX.md|README.md|*/AGENTS.md|*/CLAUDE.md|*/GEMINI.md|.ai/*|.github/*|tools/harness|tools/harness/*)
      return 0 ;;
    *) return 1 ;;
  esac
}
changed_paths(){
  local repo="$1" from="$2" to="$3"
  git -C "$repo" diff --no-renames --name-only --diff-filter=ACDMRTUXB "$from" "$to"
}
check_gate(){
  local target_paths harness_paths path found=0 merge_base
  git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail "target root is not a Git repository: $ROOT"
  git -C "$HARNESS_ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail "Harness root is not a Git repository: $HARNESS_ROOT"
  is_sha "$TARGET_HEAD_SHA" && is_sha "$CURRENT_BASE_SHA" || fail 'target head and current base revisions must be full lowercase commit SHAs'
  is_sha "$HARNESS_TESTED_SHA" && is_sha "$HARNESS_CURRENT_SHA" || fail 'Harness revisions must be full lowercase commit SHAs'
  git -C "$ROOT" cat-file -e "$TARGET_HEAD_SHA^{commit}" 2>/dev/null || fail "tested target head is unavailable: $TARGET_HEAD_SHA"
  git -C "$ROOT" cat-file -e "$CURRENT_BASE_SHA^{commit}" 2>/dev/null || fail "current target base is unavailable: $CURRENT_BASE_SHA"
  git -C "$HARNESS_ROOT" cat-file -e "$HARNESS_TESTED_SHA^{commit}" 2>/dev/null || fail "tested Harness revision is unavailable: $HARNESS_TESTED_SHA"
  git -C "$HARNESS_ROOT" cat-file -e "$HARNESS_CURRENT_SHA^{commit}" 2>/dev/null || fail "current Harness revision is unavailable: $HARNESS_CURRENT_SHA"

  merge_base="$(git -C "$ROOT" merge-base "$TARGET_HEAD_SHA" "$CURRENT_BASE_SHA")" || fail 'cannot find the PR/base merge base; refresh the PR branch before validation'
  if [[ "$merge_base" != "$CURRENT_BASE_SHA" ]]; then
    if ((SYNCHRONIZATION_PR)); then
      log 'exact current synchronization PR: skip target-base Harness-path comparison only; selected Harness baseline comparison remains active'
    else
      PATH_FROM="$merge_base"; PATH_TO="$CURRENT_BASE_SHA"
      target_paths="$(changed_paths "$ROOT" "$merge_base" "$CURRENT_BASE_SHA")" || fail 'cannot compare PR/base revisions'
      while IFS= read -r path; do
        [[ -n "$path" ]] || continue
        if is_target_harness_path "$path"; then
          log "BLOCK: consumer Harness integration changed on target branch: $path"
          found=1
        fi
      done <<< "$target_paths"
    fi
  fi

  if [[ "$HARNESS_TESTED_SHA" != "$HARNESS_CURRENT_SHA" ]]; then
    log "BLOCK: tested Harness revision $HARNESS_TESTED_SHA differs from selected Harness baseline $HARNESS_CURRENT_SHA"
    found=1
  fi

  if ((found)); then
    printf '[harness-freshness] FAIL: update the PR branch to the selected Harness baseline and regenerate its work context\n' >&2
    return 1
  fi
  log 'PASS: no intervening Harness-owned changes; unrelated target changes do not stale this PR'
}


check_self_repository(){
  local merge_base path found=0 paths
  git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail "Harness repository root is not a Git repository: $ROOT"
  is_sha "$TARGET_HEAD_SHA" && is_sha "$CURRENT_BASE_SHA" || fail 'Harness PR head and current dev revisions must be full lowercase commit SHAs'
  git -C "$ROOT" cat-file -e "$TARGET_HEAD_SHA^{commit}" 2>/dev/null || fail "Harness PR head is unavailable: $TARGET_HEAD_SHA"
  git -C "$ROOT" cat-file -e "$CURRENT_BASE_SHA^{commit}" 2>/dev/null || fail "Current Harness dev revision is unavailable: $CURRENT_BASE_SHA"
  merge_base="$(git -C "$ROOT" merge-base "$TARGET_HEAD_SHA" "$CURRENT_BASE_SHA")" || fail 'cannot find the Harness PR/dev merge base; refresh the PR branch'
  if [[ "$merge_base" != "$CURRENT_BASE_SHA" ]]; then
    paths="$(changed_paths "$ROOT" "$merge_base" "$CURRENT_BASE_SHA")" || fail 'cannot compare Harness PR/dev revisions'
    while IFS= read -r path; do
      [[ -n "$path" ]] || continue
      if is_harness_repo_path "$path"; then
        log "BLOCK: Harness-owned content changed on dev after this PR diverged: $path"
        found=1
      fi
    done <<< "$paths"
  fi
  if ((found)); then
    printf '[harness-freshness] FAIL: update this PR branch with current dev and reread changed Harness instructions before continuing\n' >&2
    return 1
  fi
  log 'PASS: no intervening Harness-owned dev changes; unrelated development changes do not stale this PR'
}

self_test(){
  local tmp target harness base target_harness
  tmp="$(mktemp -d)"
  trap 'rm -rf -- "$tmp"' RETURN
  target="$tmp/target"; harness="$tmp/harness"
  git init -q --initial-branch=dev "$target"
  git init -q --initial-branch=dev "$harness"
  for repo in "$target" "$harness"; do
    git -C "$repo" config user.name 'Harness Freshness Test'
    git -C "$repo" config user.email 'harness-freshness@example.invalid'
  done
  mkdir -p "$target/app" "$target/.ai/workflows" "$target/.github/workflows" "$harness/tools/harness"
  mkdir -p "$target/.ai/tasks" "$harness/.ai/tasks"
  printf 'one\n' > "$target/app/code.txt"
  printf 'rule one\n' > "$target/.ai/workflows/WORKFLOW.md"
  printf 'task one\n' > "$target/.ai/tasks/task.md"
  printf 'name: App CI\n' > "$target/.github/workflows/app-ci.yml"
  printf 'tool one\n' > "$harness/tools/harness/tool.sh"
  printf 'agent rules one\n' > "$harness/AGENTS.md"
  printf 'Claude instructions one\n' > "$harness/CLAUDE.md"
  printf 'Gemini instructions one\n' > "$harness/GEMINI.md"
  printf 'index rules one\n' > "$harness/INDEX.md"
  printf 'overview one\n' > "$harness/README.md"
  printf 'task one\n' > "$harness/.ai/tasks/task.md"
  git -C "$target" add .; git -C "$target" commit -qm 'target baseline'
  git -C "$harness" add .; git -C "$harness" commit -qm 'Harness baseline'
  base="$(git -C "$target" rev-parse HEAD)"
  target_harness="$(git -C "$harness" rev-parse HEAD)"
  ROOT="$harness"; TARGET_HEAD_SHA="$target_harness"; CURRENT_BASE_SHA="$target_harness"
  mkdir -p "$harness/app"
  printf 'unrelated dev change\n' > "$harness/app/code.txt"
  git -C "$harness" add .; git -C "$harness" commit -qm 'unrelated Harness dev change'
  CURRENT_BASE_SHA="$(git -C "$harness" rev-parse HEAD)"
  check_self_repository
  log 'self-test: unrelated Harness dev change passes'
  check_gate_with "$target" "$base" "$base" "$harness" "$target_harness" "$target_harness"
  log 'self-test: unrelated Harness dev-only advance passes when the selected stable baseline is unchanged'
  git -C "$harness" checkout -q -b main "$target_harness"
  printf 'stable release content\n' > "$harness/stable-release.txt"
  git -C "$harness" add stable-release.txt
  git -C "$harness" commit -qm 'publish stable Harness release'
  stable_release_sha="$(git -C "$harness" rev-parse HEAD)"
  git -C "$harness" checkout -q dev
  legacy_dev_sha="$(git -C "$harness" rev-parse HEAD)"
  if check_gate_with "$target" "$base" "$base" "$harness" "$target_harness" "$legacy_dev_sha"; then fail 'legacy dev baseline advance passed consumer freshness gate'; fi
  log 'self-test: pre-policy legacy dev baseline advance blocks consumer freshness'
  if check_gate_with "$target" "$base" "$base" "$harness" "$target_harness" "$stable_release_sha"; then fail 'stable release advance passed consumer freshness gate'; fi
  log 'self-test: stable baseline advance blocks consumer freshness'
  printf 'task two\n' >> "$harness/.ai/tasks/task.md"
  git -C "$harness" commit -qam 'Harness task history change'
  CURRENT_BASE_SHA="$(git -C "$harness" rev-parse HEAD)"
  check_self_repository
  log 'self-test: Harness task history change passes'
  mkdir -p "$harness/docs/agent"
  printf 'nested agent rules\n' > "$harness/docs/agent/AGENTS.md"
  git -C "$harness" add docs/agent/AGENTS.md
  git -C "$harness" commit -qm 'nested Harness agent entrypoint change'
  CURRENT_BASE_SHA="$(git -C "$harness" rev-parse HEAD)"
  if check_self_repository; then fail 'nested Harness agent entrypoint change passed'; fi
  log 'self-test: nested Harness agent entrypoint blocks'
  git -C "$harness" rm -q docs/agent/AGENTS.md
  git -C "$harness" commit -qm 'restore nested agent fixture'
  CURRENT_BASE_SHA="$(git -C "$harness" rev-parse HEAD)"
  check_self_repository
  for root_file in AGENTS.md CLAUDE.md GEMINI.md INDEX.md README.md; do
    printf 'updated root entrypoint\n' >> "$harness/$root_file"
    git -C "$harness" add "$root_file"
    git -C "$harness" commit -qm "Harness root entrypoint change: $root_file"
    CURRENT_BASE_SHA="$(git -C "$harness" rev-parse HEAD)"
    if check_self_repository; then fail "Harness root entrypoint change passed: $root_file"; fi
    log "self-test: Harness root entrypoint blocks: $root_file"
    git -C "$harness" checkout "$target_harness" -- "$root_file"
    git -C "$harness" add "$root_file"
    git -C "$harness" commit -qm "restore baseline root entrypoint: $root_file"
    CURRENT_BASE_SHA="$(git -C "$harness" rev-parse HEAD)"
    check_self_repository
  done
  printf 'new Harness tool\n' >> "$harness/tools/harness/tool.sh"
  git -C "$harness" commit -qam 'Harness dev tool change'
  CURRENT_BASE_SHA="$(git -C "$harness" rev-parse HEAD)"
  if check_self_repository; then fail 'Harness dev tool change passed self-repository gate'; fi
  log 'self-test: Harness dev tool change blocks'
  mkdir -p "$harness/app"
  git -C "$harness" checkout "$target_harness" -- tools/harness/tool.sh
  git -C "$harness" mv tools/harness/tool.sh app/tool.sh
  git -C "$harness" commit -qm 'move Harness tool outside owned path'
  CURRENT_BASE_SHA="$(git -C "$harness" rev-parse HEAD)"
  if check_self_repository; then fail 'Harness tool rename passed self-repository gate'; fi
  log 'self-test: Harness tool rename blocks'
  ROOT="$target"
  printf 'two\n' >> "$target/app/code.txt"
  git -C "$target" commit -qam 'unrelated target change'
  check_gate_with "$target" "$base" "$(git -C "$target" rev-parse HEAD)" "$harness" "$target_harness" "$target_harness"
  log 'self-test: unrelated target change passes'
  printf 'task two\n' >> "$target/.ai/tasks/task.md"
  git -C "$target" commit -qam 'consumer task history change'
  check_gate_with "$target" "$base" "$(git -C "$target" rev-parse HEAD)" "$harness" "$target_harness" "$target_harness"
  log 'self-test: consumer task history change passes'
  printf 'name: Updated App CI\n' > "$target/.github/workflows/app-ci.yml"
  git -C "$target" commit -qam 'unrelated workflow change'
  check_gate_with "$target" "$base" "$(git -C "$target" rev-parse HEAD)" "$harness" "$target_harness" "$target_harness"
  log 'self-test: unrelated consumer workflow change passes'
  printf 'uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/consumer-ci.yml@0000000000000000000000000000000000000000\n' >> "$target/.github/workflows/app-ci.yml"
  git -C "$target" commit -qam 'consumer Harness caller change'
  if check_gate_with "$target" "$base" "$(git -C "$target" rev-parse HEAD)" "$harness" "$target_harness" "$target_harness"; then fail 'consumer Harness caller change passed'; fi
  log 'self-test: consumer Harness caller change blocks'
  git -C "$target" checkout "$base" -- .github/workflows/app-ci.yml
  git -C "$target" add .github/workflows/app-ci.yml
  git -C "$target" commit -qm 'restore consumer caller fixture'
  printf 'uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/merge-deleter-reusable.yml@0000000000000000000000000000000000000000\n' > "$target/.github/workflows/merge-deleter.yml"
  git -C "$target" add .github/workflows/merge-deleter.yml
  git -C "$target" commit -qm 'consumer merge-deleter caller change'
  if check_gate_with "$target" "$base" "$(git -C "$target" rev-parse HEAD)" "$harness" "$target_harness" "$target_harness"; then fail 'consumer merge-deleter caller change passed'; fi
  log 'self-test: consumer merge-deleter caller change blocks'
  git -C "$target" rm -q .github/workflows/merge-deleter.yml
  git -C "$target" commit -qm 'restore merge-deleter caller fixture'
  printf 'new rule\n' >> "$target/.ai/workflows/WORKFLOW.md"
  git -C "$target" commit -qam 'consumer Harness rule change'
  if check_gate_with "$target" "$base" "$(git -C "$target" rev-parse HEAD)" "$harness" "$target_harness" "$target_harness"; then fail 'consumer Harness rule change passed'; fi
  log 'self-test: consumer Harness rule change blocks'
  sync_base_sha="$(git -C "$target" rev-parse HEAD)"
  if check_gate_with "$target" "$base" "$sync_base_sha" "$harness" "$target_harness" "$target_harness" 1; then
    log 'self-test: exact sync PR skips target-base Harness diff'
  else
    fail 'exact current sync PR was blocked by target-base Harness changes'
  fi
  printf 'dev agent rule update\n' >> "$harness/AGENTS.md"
  git -C "$harness" commit -qam 'Harness dev instruction update'
  sync_harness_current="$(git -C "$harness" rev-parse HEAD)"
  if ! check_gate_with "$target" "$base" "$sync_base_sha" "$harness" "$target_harness" "$target_harness" 1; then
    fail 'exact sync PR was blocked by a dev-only Harness instruction update'
  fi
  log 'self-test: consumer sync PR ignores dev-only Harness changes'
  ROOT="$harness"; TARGET_HEAD_SHA="$target_harness"; CURRENT_BASE_SHA="$sync_harness_current"
  if check_self_repository; then fail 'Harness dev instruction update passed own PR freshness gate'; fi
  log 'self-test: Harness PR freshness still blocks dev instruction updates'
  git -C "$target" checkout "$base" -- .ai/workflows/WORKFLOW.md
  git -C "$target" mv .ai/workflows/WORKFLOW.md app/WORKFLOW.md
  git -C "$target" commit -qm 'move consumer rule outside owned path'
  if check_gate_with "$target" "$base" "$(git -C "$target" rev-parse HEAD)" "$harness" "$target_harness" "$target_harness"; then fail 'consumer Harness rule rename passed'; fi
  log 'self-test: consumer Harness rule rename blocks'
  check_gate_with "$target" "$base" "$base" "$harness" "$target_harness" "$target_harness"
  log 'self-test: consumer stable baseline ignores Harness dev-only tool changes'
  ROOT="$harness"; TARGET_HEAD_SHA="$target_harness"; CURRENT_BASE_SHA="$(git -C "$harness" rev-parse HEAD)"
  if check_self_repository; then fail 'Harness tool rename passed own PR freshness gate'; fi
  log 'self-test: Harness PR freshness blocks Harness tool changes'
  log 'PASS'
}
check_gate_with(){
  local saved_root="$ROOT" saved_harness="$HARNESS_ROOT" saved_tb="$TARGET_HEAD_SHA" saved_cb="$CURRENT_BASE_SHA" saved_ht="$HARNESS_TESTED_SHA" saved_hc="$HARNESS_CURRENT_SHA" saved_sync="$SYNCHRONIZATION_PR"
  ROOT="$1"; TARGET_HEAD_SHA="$2"; CURRENT_BASE_SHA="$3"; HARNESS_ROOT="$4"; HARNESS_TESTED_SHA="$5"; HARNESS_CURRENT_SHA="$6"; SYNCHRONIZATION_PR="${7:-0}"
  check_gate
  local status=$?
  ROOT="$saved_root"; HARNESS_ROOT="$saved_harness"; TARGET_HEAD_SHA="$saved_tb"; CURRENT_BASE_SHA="$saved_cb"; HARNESS_TESTED_SHA="$saved_ht"; HARNESS_CURRENT_SHA="$saved_hc"; SYNCHRONIZATION_PR="$saved_sync"
  return "$status"
}

if ((SELF_TEST)); then self_test; exit 0; fi
if ((SELF_REPOSITORY)); then check_self_repository; exit 0; fi
[[ -n "$HARNESS_ROOT" ]] || fail '--harness-root is required'
check_gate
