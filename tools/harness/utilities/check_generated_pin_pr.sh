#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$PWD"
RANGE=""
HARNESS_DIR=".harness"
EXPECTED_HARNESS_SHA=""
SELF_TEST=0
fail(){ printf '[generated-pin-pr] ERROR: %s\n' "$*" >&2; exit 2; }
log(){ printf '[generated-pin-pr] %s\n' "$*"; }
while (($#)); do
  case "$1" in
    --root) (($# >= 2)) || fail '--root requires a path'; ROOT="$2"; shift 2 ;;
    --range) (($# >= 2)) || fail '--range requires BASE..HEAD'; RANGE="$2"; shift 2 ;;
    --harness-dir) (($# >= 2)) || fail '--harness-dir requires a path'; HARNESS_DIR="$2"; shift 2 ;;
    --expected-harness-sha) (($# >= 2)) || fail '--expected-harness-sha requires a full commit SHA'; EXPECTED_HARNESS_SHA="$2"; shift 2 ;;
    --self-test) SELF_TEST=1; shift ;;
    *) fail "unknown argument: $1" ;;
  esac
done
self_test(){
  local tmp repo harness base old_harness_sha harness_sha wrong_harness_sha head bad_head
  tmp="$(mktemp -d)"
  trap 'rm -rf -- "$tmp"' RETURN
  repo="$tmp/consumer"; harness="$tmp/harness"
  git init -q --initial-branch=main "$repo"
  git init -q --initial-branch=main "$harness"
  for path in "$repo" "$harness"; do
    git -C "$path" config user.name 'Generated Pin Test'
    git -C "$path" config user.email 'generated-pin@example.invalid'
  done
  printf 'submodule target\n' > "$harness/file"
  git -C "$harness" add file
  git -C "$harness" commit -qm 'Harness baseline'
  old_harness_sha="$(git -C "$harness" rev-parse HEAD)"
  printf 'stable revision\\n' >> "$harness/file"
  git -C "$harness" commit -qam 'Harness stable revision'
  harness_sha="$(git -C "$harness" rev-parse HEAD)"
  mkdir -p "$repo/.github/workflows"
  printf 'name: CI\non:\n  workflow_dispatch:\npermissions:\n  contents: write\n  pull-requests: write\n  checks: write\n  issues: write\n  actions: write\njobs:\n  harness:\n    uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/consumer-ci.yml@main\n  harness-secondary:\n    uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/consumer-ci.yml@main\n' > "$repo/.github/workflows/ci.yml"
  printf 'name: Secondary\njobs:\n  harness:\n    uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/merge-deleter-reusable.yml@main\n' > "$repo/.github/workflows/secondary.yml"
  git -C "$repo" update-index --add --cacheinfo "160000,$old_harness_sha,.harness"
  git -C "$repo" add .github/workflows/ci.yml .github/workflows/secondary.yml
  git -C "$repo" commit -qm 'consumer baseline'
  base="$(git -C "$repo" rev-parse HEAD)"
  git -C "$repo" update-index --cacheinfo "160000,$harness_sha,.harness"
  sed 's/consumer-ci.yml@main/consumer-ci.yml@stable/' "$repo/.github/workflows/ci.yml" > "$repo/.github/workflows/ci.updated.yml"
  mv "$repo/.github/workflows/ci.updated.yml" "$repo/.github/workflows/ci.yml"
  git -C "$repo" add .github/workflows/ci.yml
  sed 's/merge-deleter-reusable.yml@main/merge-deleter-reusable.yml@stable/' "$repo/.github/workflows/secondary.yml" > "$repo/.github/workflows/secondary.updated.yml"
  mv "$repo/.github/workflows/secondary.updated.yml" "$repo/.github/workflows/secondary.yml"
  git -C "$repo" add .github/workflows/secondary.yml
  git -C "$repo" commit -qm '[Harness pin update] Advance shared Harness to latest stable release'
  head="$(git -C "$repo" rev-parse HEAD)"
  bash "$0" --root "$repo" --range "$base..$head" --harness-dir .harness --expected-harness-sha "$harness_sha"
  log 'self-test: valid gitlink and stable caller update passes'

  git -C "$repo" checkout -qb invalid "$base"
  git -C "$repo" update-index --add --cacheinfo "160000,$harness_sha,.harness"
  sed 's/consumer-ci.yml@main/consumer-ci.yml@stable/' "$repo/.github/workflows/ci.yml" > "$repo/.github/workflows/ci.updated.yml"
  mv "$repo/.github/workflows/ci.updated.yml" "$repo/.github/workflows/ci.yml"
  sed 's/merge-deleter-reusable.yml@main/merge-deleter-reusable.yml@stable/' "$repo/.github/workflows/secondary.yml" > "$repo/.github/workflows/secondary.updated.yml"
  mv "$repo/.github/workflows/secondary.updated.yml" "$repo/.github/workflows/secondary.yml"
  git -C "$repo" add .github/workflows/secondary.yml
  printf 'unexpected\n' > "$repo/app.txt"
  git -C "$repo" add .github/workflows/ci.yml .github/workflows/secondary.yml app.txt
  git -C "$repo" commit -qm 'invalid generated pin'
  bad_head="$(git -C "$repo" rev-parse HEAD)"
  if bash "$0" --root "$repo" --range "$base..$bad_head" --harness-dir .harness --expected-harness-sha "$harness_sha"; then fail 'generated pin with an application file passed'; fi
  log 'self-test: unrelated generated application change blocks'
  printf 'wrong stable\n' >> "$harness/file"
  git -C "$harness" commit -qam 'wrong Harness revision'
  wrong_harness_sha="$(git -C "$harness" rev-parse HEAD)"
  git -C "$repo" checkout -qb wrong-pin "$base"
  git -C "$repo" update-index --add --cacheinfo "160000,$wrong_harness_sha,.harness"
  sed 's/consumer-ci.yml@main/consumer-ci.yml@stable/' "$repo/.github/workflows/ci.yml" > "$repo/.github/workflows/ci.updated.yml"
  mv "$repo/.github/workflows/ci.updated.yml" "$repo/.github/workflows/ci.yml"
  sed 's/merge-deleter-reusable.yml@main/merge-deleter-reusable.yml@stable/' "$repo/.github/workflows/secondary.yml" > "$repo/.github/workflows/secondary.updated.yml"
  mv "$repo/.github/workflows/secondary.updated.yml" "$repo/.github/workflows/secondary.yml"
  git -C "$repo" add .github/workflows/secondary.yml
  git -C "$repo" add .github/workflows/ci.yml .github/workflows/secondary.yml
  git -C "$repo" commit -qm 'wrong generated Harness pin'
  bad_head="$(git -C "$repo" rev-parse HEAD)"
  if bash "$0" --root "$repo" --range "$base..$bad_head" --harness-dir .harness --expected-harness-sha "$harness_sha"; then fail 'generated pin with a non-stable Harness SHA passed'; fi
  log 'self-test: incorrect stable gitlink blocks'
  git -C "$repo" checkout -qb incomplete-callers "$base"
  git -C "$repo" update-index --add --cacheinfo "160000,$harness_sha,.harness"
  sed 's/consumer-ci.yml@main/consumer-ci.yml@stable/' "$repo/.github/workflows/ci.yml" > "$repo/.github/workflows/ci.updated.yml"
  mv "$repo/.github/workflows/ci.updated.yml" "$repo/.github/workflows/ci.yml"
  git -C "$repo" add .github/workflows/ci.yml
  git -C "$repo" commit -qm 'incomplete caller migration'
  bad_head="$(git -C "$repo" rev-parse HEAD)"
  if bash "$0" --root "$repo" --range "$base..$bad_head" --harness-dir .harness --expected-harness-sha "$harness_sha"; then fail 'generated pin PR with a remaining old caller passed'; fi
  log 'self-test: incomplete caller migration blocks'
  log 'PASS'
}
if ((SELF_TEST)); then self_test; exit 0; fi

[[ "$RANGE" == *..* ]] || fail 'range must be BASE..HEAD'
[[ "$EXPECTED_HARNESS_SHA" =~ ^[0-9a-f]{40}$ ]] || fail '--expected-harness-sha must be a full lowercase commit SHA'
BASE="$(cut -d. -f1 <<< "$RANGE")"
HEAD="$(cut -d. -f3 <<< "$RANGE")"
[[ "$BASE" =~ ^[0-9a-f]{40}$ && "$HEAD" =~ ^[0-9a-f]{40}$ ]] || fail 'range must contain full commit SHAs'
[[ -n "$HARNESS_DIR" && "$HARNESS_DIR" != /* && "$HARNESS_DIR" != *..* ]] || fail 'unsafe Harness path'
commit_count="$(git -C "$ROOT" rev-list --count "$RANGE")"
[[ "$commit_count" == 1 ]] || fail 'generated pin PR must contain exactly one commit'
paths="$(git -C "$ROOT" diff --name-only "$RANGE")"
path_count="$(grep -c . <<< "$paths" || true)"
((path_count >= 2)) || fail 'generated pin PR must update the gitlink and stable caller reference'
gitlink_found=0
caller_count=0
while IFS= read -r path; do
  [[ -n "$path" ]] || continue
  if [[ "$path" == "$HARNESS_DIR" ]]; then
    raw="$(git -C "$ROOT" diff --raw "$RANGE" -- "$HARNESS_DIR")"
    grep -Eq '^:160000 160000 ' <<< "$raw" || fail 'Harness path is not a submodule gitlink update'
    gitlink_found=1
    actual_sha="$(git -C "$ROOT" ls-tree "$HEAD" -- "$HARNESS_DIR" | awk '$1 == "160000" && $2 == "commit" {print $3}')"
    [[ "$actual_sha" == "$EXPECTED_HARNESS_SHA" ]] || fail "generated Harness gitlink does not match current stable revision: ${actual_sha:-missing} != $EXPECTED_HARNESS_SHA"
  elif [[ "$path" == .github/workflows/*.yml || "$path" == .github/workflows/*.yaml ]]; then
    diff="$(git -C "$ROOT" diff --unified=0 "$RANGE" -- "$path")"
    changed_lines="$(grep -E '^[+-]' <<< "$diff" | grep -Ev '^(---|\+\+\+)')"
    removed_lines="$(grep '^-' <<< "$changed_lines" || true)"
    added_lines="$(grep '^\+' <<< "$changed_lines" || true)"
    old_count="$(grep -Ec '^-.*uses: Aeomanate/Harness-for-free-ChatGPT/\.github/workflows/(consumer-ci|merge-deleter-reusable)\.yml@[^[:space:]#]+' <<< "$removed_lines" || true)"
    new_count="$(grep -Ec '^\+.*uses: Aeomanate/Harness-for-free-ChatGPT/\.github/workflows/(consumer-ci|merge-deleter-reusable)\.yml@stable([[:space:]]|$)' <<< "$added_lines" || true)"
    [[ "$old_count" -gt 0 && "$old_count" == "$new_count" ]] || fail "caller must replace every prior Harness workflow ref with @stable: $path"
    if grep -Ev '^-.*uses: Aeomanate/Harness-for-free-ChatGPT/\.github/workflows/(consumer-ci|merge-deleter-reusable)\.yml@[^[:space:]#]+' <<< "$removed_lines" | grep -q .; then
      fail "caller contains unrelated removed lines: $path"
    fi
    if grep -Ev '^\+.*uses: Aeomanate/Harness-for-free-ChatGPT/\.github/workflows/(consumer-ci|merge-deleter-reusable)\.yml@stable([[:space:]]|$)' <<< "$added_lines" | grep -q .; then
      fail "caller contains unrelated added lines: $path"
    fi
    caller_count=$((caller_count + 1))
  else
    fail "unexpected generated pin PR path: $path"
  fi
done <<< "$paths"
((gitlink_found == 1 && caller_count > 0)) || fail 'generated pin PR is missing its gitlink or stable caller update'
remaining_callers="$(git -C "$ROOT" grep -nE 'uses: Aeomanate/Harness-for-free-ChatGPT/[.]github/workflows/(consumer-ci|merge-deleter-reusable)[.]yml@[^[:space:]#]+' "$HEAD" -- .github/workflows | grep -vE '@stable([[:space:]]|$)' || true)"
[[ -z "$remaining_callers" ]] || fail "generated pin PR leaves non-stable Harness workflow references: $remaining_callers"
log "PASS: one generated commit changes only the Harness gitlink and $caller_count stable caller workflow file(s)"

