#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="$(cd -- "$SCRIPT_DIR/../../.." && pwd -P)"
BASELINE_VERSION='1.4.0'
BASELINE_COMMIT='14637c9871b1c8b66a225bf6ea73c335c7ad9b32'

fail() { printf '[version-publish] ERROR: %s\n' "$*" >&2; exit 2; }
log() { printf '[version-publish] %s\n' "$*"; }
usage() { printf 'Usage: %s [--root DIR] [--baseline-version VERSION] [--baseline-commit SHA]\n' "${0##*/}"; }

while (($#)); do
  case "$1" in
    --root) (($# >= 2)) || fail '--root requires a value'; ROOT="$2"; shift 2 ;;
    --baseline-version) (($# >= 2)) || fail '--baseline-version requires a value'; BASELINE_VERSION="$2"; shift 2 ;;
    --baseline-commit) (($# >= 2)) || fail '--baseline-commit requires a value'; BASELINE_COMMIT="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
done

ROOT="$(cd -- "$ROOT" && pwd -P)" || fail "repository root is unavailable: $ROOT"
git -C "$ROOT" rev-parse --show-toplevel >/dev/null 2>&1 || fail "not a Git repository: $ROOT"
[[ "$BASELINE_COMMIT" =~ ^[0-9a-f]{40}$ ]] || fail 'baseline commit must be a full commit SHA'
[[ "$BASELINE_VERSION" =~ ^1\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || fail "invalid baseline version '$BASELINE_VERSION'; expected 1.M.D"
git -C "$ROOT" cat-file -e "$BASELINE_COMMIT^{commit}" 2>/dev/null || fail "baseline commit is unavailable: $BASELINE_COMMIT"
[[ -z "$(git -C "$ROOT" status --porcelain --untracked-files=all)" ]] || fail 'working tree must be clean before publishing'
git -C "$ROOT" remote get-url origin >/dev/null 2>&1 || fail 'origin remote is required'
command -v jq >/dev/null 2>&1 || fail 'jq is required to inspect merge events and count merged PRs'
command -v gh >/dev/null 2>&1 || fail 'GitHub CLI is required to count merged PRs'
[[ -n "${GITHUB_REPOSITORY:-}" ]] || fail 'GITHUB_REPOSITORY is required'
[[ -n "${GH_TOKEN:-${GITHUB_TOKEN:-}}" ]] || fail 'GH_TOKEN or GITHUB_TOKEN is required'
[[ -n "${GITHUB_EVENT_PATH:-}" && -f "$GITHUB_EVENT_PATH" ]] || fail 'GITHUB_EVENT_PATH must identify the GitHub event payload'

event_name="${GITHUB_EVENT_NAME:-pull_request}"
case "$event_name" in
  pull_request)
    merged="$(jq -r '.pull_request.merged // false' "$GITHUB_EVENT_PATH")"
    if [[ "$merged" != true ]]; then
      log 'event is not a merged pull request; no version change'
      exit 0
    fi
    target_branch="$(jq -r '.pull_request.base.ref // empty' "$GITHUB_EVENT_PATH")"
    source_branch="$(jq -r '.pull_request.head.ref // empty' "$GITHUB_EVENT_PATH")"
    pr_number="$(jq -r '.pull_request.number // empty' "$GITHUB_EVENT_PATH")"
    merged_at="$(jq -r '.pull_request.merged_at // empty' "$GITHUB_EVENT_PATH")"
    ;;
  push)
    target_branch="${GITHUB_REF_NAME:-${GITHUB_REF#refs/heads/}}"
    [[ "$target_branch" == main || "$target_branch" == dev ]] || { log "push target '$target_branch' is outside Harness version scope"; exit 0; }
    log "resolve merged PR for pushed commit ${GITHUB_SHA:-missing} on $target_branch"
    push_prs="$(GH_TOKEN="${GH_TOKEN:-${GITHUB_TOKEN:-}}" gh api --paginate "repos/$GITHUB_REPOSITORY/pulls?state=closed&base=$target_branch&per_page=100")" || fail "GitHub API query failed for base=$target_branch"
    push_pr="$(jq -s --arg sha "${GITHUB_SHA:-}" '[.[][] | select(.merged_at != null and .merge_commit_sha == $sha)] | last // empty' <<< "$push_prs")"
    [[ -n "$push_pr" ]] || { log 'pushed commit is not the merge commit of a merged PR; no version change'; exit 0; }
    source_branch="$(jq -r '.head.ref // empty' <<< "$push_pr")"
    pr_number="$(jq -r '.number // empty' <<< "$push_pr")"
    merged_at="$(jq -r '.merged_at // empty' <<< "$push_pr")"
    ;;
  *)
    log "unsupported event '$event_name'; no version change"
    exit 0
    ;;
esac

[[ "$target_branch" == main || "$target_branch" == dev ]] || { log "merge target '$target_branch' is outside Harness version scope"; exit 0; }
[[ -n "$merged_at" ]] || fail 'merged pull request has no merged_at timestamp'
merge_epoch="$(date -u -d "$merged_at" +%s)" || fail "cannot parse merge timestamp: $merged_at"

log "merged PR #$pr_number: $source_branch -> $target_branch at $merged_at"
log "refresh target branch $target_branch"
git -C "$ROOT" fetch --quiet --tags origin "+refs/heads/$target_branch:refs/remotes/origin/$target_branch" || fail "cannot fetch origin/$target_branch"
git -C "$ROOT" checkout --quiet -B "$target_branch" "origin/$target_branch" || fail "cannot select origin/$target_branch"
head_sha="$(git -C "$ROOT" rev-parse HEAD)"
git -C "$ROOT" merge-base --is-ancestor "$BASELINE_COMMIT" "$head_sha" || fail 'baseline commit is not an ancestor of the target branch'
baseline_epoch="$(git -C "$ROOT" show -s --format=%ct "$BASELINE_COMMIT")"

count_merged_prs() {
  local branch="$1" payload count
  printf '[version-publish] count merged PRs into %s since the version baseline and before this merge\n' "$branch" >&2
  payload="$(GH_TOKEN="${GH_TOKEN:-${GITHUB_TOKEN:-}}" gh api --paginate "repos/$GITHUB_REPOSITORY/pulls?state=closed&base=$branch&per_page=100")" || fail "GitHub API query failed for base=$branch"
  count="$(jq -s --argjson baseline "$baseline_epoch" --argjson cutoff "$merge_epoch" \
    '[.[][] | select(.merged_at != null) | (.merged_at | fromdateiso8601) as $merged | select($merged > $baseline and $merged <= $cutoff)] | length' <<< "$payload")" \
    || fail "cannot count merged PRs into $branch"
  [[ "$count" =~ ^[0-9]+$ ]] || fail "invalid merged PR count for $branch: $count"
  printf '%s' "$count"
}

main_merges="$(count_merged_prs main)"
dev_merges="$(count_merged_prs dev)"
IFS='.' read -r major baseline_main baseline_dev <<< "$BASELINE_VERSION"
main_count=$((baseline_main + main_merges))
dev_count=$((baseline_dev + dev_merges))
next_version="$major.$main_count.$dev_count"
current_version="$(tr -d '\r\n' < "$ROOT/VERSION")"
[[ "$current_version" =~ ^1\.(0|[1-9][0-9]*)(\.(0|[1-9][0-9]*))?$ ]] || fail "invalid current VERSION '$current_version'; expected 1.MINOR or 1.MAIN.DEV"
log "computed VERSION=$next_version (main merges=$main_count, dev merges=$dev_count)"

version_is_greater() {
  local left="$1" right="$2" la lb lc ra rb rc
  IFS='.' read -r la lb lc <<< "$left"
  IFS='.' read -r ra rb rc <<< "$right"
  lc="${lc:-0}"; rc="${rc:-0}"
  ((la > ra || (la == ra && lb > rb) || (la == ra && lb == rb && lc > rc)))
}

if version_is_greater "$current_version" "$next_version"; then
  log "stale merge event; branch already records newer VERSION=$current_version"
  exit 0
fi

if [[ "$current_version" != "$next_version" ]]; then
  log "advance VERSION: $current_version -> $next_version"
  printf '%s\n' "$next_version" > "$ROOT/VERSION"
  git -C "$ROOT" add VERSION
  git -C "$ROOT" -c user.name='github-actions[bot]' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
    commit -m "[Harness versioning] Track merged changes: $next_version" || fail 'cannot commit automatic VERSION update'
  head_sha="$(git -C "$ROOT" rev-parse HEAD)"
  git -C "$ROOT" push origin "HEAD:refs/heads/$target_branch" || fail "cannot push VERSION update to $target_branch; refresh and rerun the merge workflow"
else
  head_sha="$(git -C "$ROOT" rev-parse HEAD)"
  log "VERSION already matches $next_version; no commit needed"
fi

if [[ "$target_branch" == dev ]]; then
  log "PASS: updated dev tracking version $next_version; no release tag is published from dev"
  exit 0
fi

remote_tag_target() {
  git -C "$ROOT" ls-remote origin "refs/tags/$next_version^{}" | awk 'NR == 1 { print $1 }'
}

if git -C "$ROOT" show-ref --verify --quiet "refs/tags/$next_version"; then
  local_tag_sha="$(git -C "$ROOT" rev-parse --verify "refs/tags/$next_version^{commit}")"
  remote_sha="$(remote_tag_target)"
  [[ "$local_tag_sha" == "$head_sha" ]] || fail "immutable tag $next_version points to $local_tag_sha, expected $head_sha"
  [[ "$remote_sha" == "$head_sha" ]] || fail "remote immutable tag $next_version resolves to '${remote_sha:-missing}', expected $head_sha"
  log "tag $next_version already points to $head_sha"
else
  log "publish main release tag $next_version -> $head_sha"
  git -C "$ROOT" -c user.name='github-actions[bot]' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
    tag -a "$next_version" "$head_sha" -m "Harness $next_version" || fail "cannot create tag $next_version"
  if ! git -C "$ROOT" push origin "refs/tags/$next_version"; then
    git -C "$ROOT" fetch --quiet --tags origin || fail "tag push failed and remote tags cannot be refreshed"
    local_tag_sha="$(git -C "$ROOT" rev-parse --verify "refs/tags/$next_version^{commit}" 2>/dev/null || true)"
    remote_sha="$(remote_tag_target)"
    [[ "$local_tag_sha" == "$head_sha" && "$remote_sha" == "$head_sha" ]] || fail "tag $next_version push failed; local=$local_tag_sha remote=${remote_sha:-missing} expected=$head_sha"
    log "tag $next_version was published concurrently at the expected commit"
  fi
fi
log "PASS: published Harness $next_version at $head_sha"
