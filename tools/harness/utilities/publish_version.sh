#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="$(cd -- "$SCRIPT_DIR/../../.." && pwd -P)"
HARNESS_SCRIPT_ROOT="$ROOT"
BASELINE_SHA="14637c9871b1c8b66a225bf6ea73c335c7ad9b32"
INITIAL_RELEASE_SHA="ec2e45c3e3d47a7f6ab2ceb0f7f62d61d68ad222"
TARGET_BRANCH="${GITHUB_REF:-}"
TARGET_BRANCH="${TARGET_BRANCH#refs/heads/}"
EVENT_SHA="${GITHUB_SHA:-}"
GITHUB_REPOSITORY="${GITHUB_REPOSITORY:-}"
GH_TOKEN="${GH_TOKEN:-${GITHUB_TOKEN:-}}"
fail() { printf '[version-publish] ERROR: %s\n' "$*" >&2; exit 2; }
log() { printf '[version-publish] %s\n' "$*"; }
usage() { printf 'Usage: %s [--root DIR] [--branch main|dev] [--event-sha SHA] [--baseline-sha SHA] [--initial-release-sha SHA]\n' "${0##*/}"; }
while (($#)); do
  case "$1" in
    --root) (($# >= 2)) || fail '--root requires a value'; ROOT="$2"; shift 2 ;;
    --branch) (($# >= 2)) || fail '--branch requires a value'; TARGET_BRANCH="$2"; shift 2 ;;
    --event-sha) (($# >= 2)) || fail '--event-sha requires a value'; EVENT_SHA="$2"; shift 2 ;;
    --baseline-sha) (($# >= 2)) || fail '--baseline-sha requires a value'; BASELINE_SHA="$2"; shift 2 ;;
    --initial-release-sha) (($# >= 2)) || fail '--initial-release-sha requires a value'; INITIAL_RELEASE_SHA="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
done
ROOT="$(cd -- "$ROOT" && pwd -P)" || fail "repository root is unavailable: $ROOT"
git -C "$ROOT" rev-parse --show-toplevel >/dev/null 2>&1 || fail "not a Git repository: $ROOT"
[[ "$TARGET_BRANCH" == main || "$TARGET_BRANCH" == dev ]] || fail "unsupported release branch: $TARGET_BRANCH"
[[ "$BASELINE_SHA" =~ ^[0-9a-f]{40}$ ]] || fail 'baseline SHA must be a full commit SHA'
[[ "$INITIAL_RELEASE_SHA" =~ ^[0-9a-f]{40}$ ]] || fail 'initial release SHA must be a full commit SHA'
[[ -n "$GITHUB_REPOSITORY" ]] || fail 'GITHUB_REPOSITORY is required for GitHub Releases'
[[ -n "$GH_TOKEN" ]] || fail 'GH_TOKEN or GITHUB_TOKEN is required for GitHub Releases'
git -C "$ROOT" remote get-url origin >/dev/null 2>&1 || fail 'origin remote is required'
[[ -z "$(git -C "$ROOT" status --porcelain --untracked-files=all)" ]] || fail 'working tree must be clean before publishing'
parse_version() {
  local value="$1"
  if [[ "$value" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
    printf '%s %s 0' "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}"
  elif [[ "$value" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
    printf '%s %s %s' "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}"
  else
    fail "invalid baseline VERSION '$value'; expected MAJOR.MINOR or MAJOR.MINOR.PATCH"
  fi
}
baseline_raw="$(git -C "$ROOT" show "$BASELINE_SHA:VERSION" 2>/dev/null | tr -d '\r\n')" || fail "VERSION is missing at baseline $BASELINE_SHA"
read -r BASELINE_MAJOR BASELINE_MINOR BASELINE_PATCH <<< "$(parse_version "$baseline_raw")"
[[ "$BASELINE_MAJOR" == 1 ]] || fail "baseline major version must remain 1 until major version 2 is explicitly adopted"
BASELINE_VERSION="$BASELINE_MAJOR.$BASELINE_MINOR.$BASELINE_PATCH"
log "fetch main/dev histories and immutable tags; baseline=$BASELINE_VERSION"
git -C "$ROOT" fetch --quiet --tags origin "+refs/heads/main:refs/remotes/origin/main" "+refs/heads/dev:refs/remotes/origin/dev" || fail 'cannot fetch origin/main, origin/dev and tags'
REMOTE_MAIN="$(git -C "$ROOT" rev-parse refs/remotes/origin/main)"
REMOTE_DEV="$(git -C "$ROOT" rev-parse refs/remotes/origin/dev)"
git -C "$ROOT" cat-file -e "$BASELINE_SHA^{commit}" 2>/dev/null || fail "baseline commit is unavailable: $BASELINE_SHA"
git -C "$ROOT" merge-base --is-ancestor "$BASELINE_SHA" "$REMOTE_MAIN" || fail 'version baseline is not an ancestor of origin/main'
git -C "$ROOT" merge-base --is-ancestor "$BASELINE_SHA" "$REMOTE_DEV" || fail 'version baseline is not an ancestor of origin/dev'
TARGET_HEAD="$REMOTE_MAIN"
[[ "$TARGET_BRANCH" != dev ]] || TARGET_HEAD="$REMOTE_DEV"
[[ -n "$EVENT_SHA" ]] || EVENT_SHA="$TARGET_HEAD"
git -C "$ROOT" cat-file -e "$EVENT_SHA^{commit}" 2>/dev/null || fail "event commit is unavailable: $EVENT_SHA"
git -C "$ROOT" merge-base --is-ancestor "$EVENT_SHA" "$TARGET_HEAD" || fail "event commit $EVENT_SHA is not contained in origin/$TARGET_BRANCH"
if [[ "$TARGET_BRANCH" == dev ]]; then
  git -C "$ROOT" merge-base --is-ancestor "$REMOTE_MAIN" "$REMOTE_DEV" || fail 'merge the current main branch back into dev before accepting another development merge'
fi
remote_tag_target() {
  local version="$1" target
  target="$(git -C "$ROOT" ls-remote origin "refs/tags/$version^{}" | awk 'NR == 1 { print $1 }')"
  if [[ -z "$target" ]]; then target="$(git -C "$ROOT" ls-remote origin "refs/tags/$version" | awk 'NR == 1 { print $1 }')"; fi
  printf '%s' "$target"
}
verify_initial_tag() {
  local target
  target="$(remote_tag_target 1.0)"
  [[ "$target" == "$INITIAL_RELEASE_SHA" ]] || fail "historical tag 1.0 resolves to '${target:-missing}', expected $INITIAL_RELEASE_SHA"
  log "verified historical tag 1.0 -> $target"
}
verify_initial_tag
ensure_tag() {
  local version="$1" target_sha="$2" existing_sha remote_sha
  if git -C "$ROOT" show-ref --verify --quiet "refs/tags/$version"; then
    existing_sha="$(git -C "$ROOT" rev-parse --verify "refs/tags/$version^{commit}")"
    [[ "$existing_sha" == "$target_sha" ]] || fail "immutable tag $version points to $existing_sha, expected $target_sha"
  else
    log "create immutable tag $version -> $target_sha"
    git -C "$ROOT" -c user.name='github-actions[bot]' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' tag -a "$version" "$target_sha" -m "Harness $version" || fail "cannot create local tag $version"
  fi
  remote_sha="$(remote_tag_target "$version")"
  if [[ -z "$remote_sha" ]]; then
    if ! git -C "$ROOT" push --quiet origin "refs/tags/$version"; then
      git -C "$ROOT" fetch --quiet --tags origin || fail "tag push failed and remote tags cannot be refreshed: $version"
      remote_sha="$(remote_tag_target "$version")"
      [[ "$remote_sha" == "$target_sha" ]] || fail "tag push failed; remote $version resolves to '${remote_sha:-missing}'"
    else remote_sha="$target_sha"; fi
  fi
  [[ "$remote_sha" == "$target_sha" ]] || fail "remote immutable tag $version points to $remote_sha, expected $target_sha"
  log "verified immutable tag $version -> $target_sha"
}
prepare_release_notes() {
  local version="$1" prerelease="$2" channel="$3" source="$4" previous_source="${5:-}" release_data
  if release_data="$(gh release view "$version" --repo "$GITHUB_REPOSITORY" --json tagName,isPrerelease --template '{{.tagName}} {{.isPrerelease}}' 2>/dev/null)"; then
    [[ "$release_data" == "$version $prerelease" ]] || fail "GitHub Release $version has unexpected metadata: $release_data"
    printf '[version-publish] existing GitHub Release %s found; its notes will remain unchanged\n' "$version" >&2
    return
  fi
  case "$channel" in
    dev) build_dev_notes "$source" ;;
    stable) build_stable_notes "$source" false "$previous_source" ;;
    *) fail "unsupported release-note channel: $channel" ;;
  esac
}

ensure_release() {
  local version="$1" prerelease="$2" notes="$3" release_data
  if release_data="$(gh release view "$version" --repo "$GITHUB_REPOSITORY" --json tagName,isPrerelease --template '{{.tagName}} {{.isPrerelease}}' 2>/dev/null)"; then
    [[ "$release_data" == "$version $prerelease" ]] || fail "GitHub Release $version has unexpected metadata: $release_data"
    log "verified existing GitHub Release $version; preserved its release notes"
    return
  fi
  [[ -n "$notes" ]] || fail "release $version has no prepared summary"
  local args=(release create "$version" --repo "$GITHUB_REPOSITORY" --verify-tag --title "$version" --notes "$notes")
  [[ "$prerelease" != true ]] || args+=(--prerelease)
  gh "${args[@]}" >/dev/null || fail "cannot create GitHub Release $version (prerelease=$prerelease)"
  log "created GitHub Release $version with merged-PR summaries (prerelease=$prerelease)"
}
mapfile -t MAIN_MERGES < <(git -C "$ROOT" rev-list --first-parent --merges --reverse "$BASELINE_SHA..$REMOTE_MAIN")
mapfile -t DEV_MERGES < <(git -C "$ROOT" rev-list --first-parent --merges --reverse "$BASELINE_SHA..$REMOTE_DEV")
RELEASE_PR_DATA="$(mktemp "${TMPDIR:-/tmp}/harness-release-prs.XXXXXX")"
RELEASE_MERGE_LIST="$(mktemp "${TMPDIR:-/tmp}/harness-release-merges.XXXXXX")"
RELEASE_PROMOTION_DATA="$(mktemp "${TMPDIR:-/tmp}/harness-release-promotions.XXXXXX")"
RELEASE_PR_DATA_LOADED=false
RELEASE_PROMOTION_DATA_LOADED=false
trap 'rm -f -- "$RELEASE_PR_DATA" "$RELEASE_MERGE_LIST" "$RELEASE_PROMOTION_DATA"' EXIT
load_release_pr_data() {
  [[ "$RELEASE_PR_DATA_LOADED" == true ]] && return
  printf '[version-publish] load merged-to-dev PR metadata for new release summaries\n' >&2
  gh pr list --repo "$GITHUB_REPOSITORY" --state merged --base dev --limit 1000 --json number,title,body,url,author,mergeCommit,mergedAt,baseRefName > "$RELEASE_PR_DATA" || fail 'cannot load merged-to-dev PR metadata'
  node -e "const fs=require('node:fs');const value=JSON.parse(fs.readFileSync(process.argv[1],'utf8'));if(!Array.isArray(value))process.exit(2);" "$RELEASE_PR_DATA" || fail 'merged-to-dev PR metadata is not a JSON array'
  RELEASE_PR_DATA_LOADED=true
}
load_release_promotion_data() {
  [[ "$RELEASE_PROMOTION_DATA_LOADED" == true ]] && return
  printf '[version-publish] load merged dev-promotion tables for authoritative release rows\n' >&2
  gh pr list --repo "$GITHUB_REPOSITORY" --state merged --base main --limit 1000 --json number,body,baseRefName,headRefName,mergedAt,mergeCommit > "$RELEASE_PROMOTION_DATA" || fail 'cannot load merged dev-promotion table metadata'
  node -e "const fs=require('node:fs');const value=JSON.parse(fs.readFileSync(process.argv[1],'utf8'));if(!Array.isArray(value))process.exit(2);" "$RELEASE_PROMOTION_DATA" || fail 'merged dev-promotion metadata is not a JSON array'
  RELEASE_PROMOTION_DATA_LOADED=true
}
build_dev_notes() {
  local merge_sha="$1"
  load_release_pr_data
  load_release_promotion_data
  node "$HARNESS_SCRIPT_ROOT/.github/scripts/build-release-notes.js" --mode dev --merge-sha "$merge_sha" --prs-file "$RELEASE_PR_DATA" --promotions-file "$RELEASE_PROMOTION_DATA" || fail "cannot build development release notes for merge $merge_sha"
}
empty_stable_release_notes() {
  cat <<'NOTES'
<!-- harness-release-notes:v4;source=table -->
## Changes included in this stable release

No new development PRs were promoted since the preceding stable release.

| PR | Severity | Problem | Change | Author |
|---|---|---|---|---|
NOTES
}
build_stable_notes() {
  local source_sha="$1" allow_legacy="${2:-false}" previous_source_sha="${3:-}" merge_sha second_parent candidate candidate_source has_any_dev_merges=false
  local -a in_window=() retained=()
  load_release_pr_data
  load_release_promotion_data
  for merge_sha in "${DEV_MERGES[@]}"; do
    second_parent="$(git -C "$ROOT" rev-parse "$merge_sha^2")"
    git -C "$ROOT" merge-base --is-ancestor "$second_parent" "$source_sha" || continue
    has_any_dev_merges=true
    if [[ -n "$previous_source_sha" ]] && git -C "$ROOT" merge-base --is-ancestor "$second_parent" "$previous_source_sha"; then
      continue
    fi
    if [[ "${MAIN_FIRST_PARENT[$second_parent]:-}" == 1 ]]; then
      retained=()
      for candidate in "${in_window[@]}"; do
        candidate_source="$(git -C "$ROOT" rev-parse "$candidate^2")"
        if ! git -C "$ROOT" merge-base --is-ancestor "$candidate_source" "$second_parent"; then
          retained+=("$candidate")
        fi
      done
      in_window=("${retained[@]}")
      printf '[version-publish] main-to-dev synchronization %s removed only PR sources already reachable from main; retained %s outstanding dev PR(s)\n' "$merge_sha" "${#in_window[@]}" >&2
      continue
    fi
    in_window+=("$merge_sha")
  done
  : > "$RELEASE_MERGE_LIST"
  if (( ${#in_window[@]} > 0 )); then printf '%s\n' "${in_window[@]}" > "$RELEASE_MERGE_LIST"; fi
  if [[ ! -s "$RELEASE_MERGE_LIST" ]]; then
    if [[ "$allow_legacy" == true ]]; then
      if [[ "$has_any_dev_merges" == true ]]; then
        printf '[version-publish] historical stable release source %s contains only previously released development PRs; generating an empty batch table\n' "$source_sha" >&2
        empty_stable_release_notes
      else
        printf '[version-publish] historical stable release source %s has no merged development PRs; leaving its description unchanged\n' "$source_sha" >&2
      fi
      return 0
    fi
    fail "stable release source $source_sha contains no new development PRs since the preceding stable source"
  fi
  local note_args=(--mode stable --merge-shas-file "$RELEASE_MERGE_LIST" --prs-file "$RELEASE_PR_DATA" --promotions-file "$RELEASE_PROMOTION_DATA")
  [[ "$allow_legacy" != true ]] || note_args+=(--allow-legacy true)
  node "$HARNESS_SCRIPT_ROOT/.github/scripts/build-release-notes.js" "${note_args[@]}" || fail "cannot build stable release notes for source $source_sha"
}

declare -A MAIN_MERGE_SET=() MAIN_FIRST_PARENT=() MAIN_COUNT_AT=()
for sha in "${MAIN_MERGES[@]}"; do MAIN_MERGE_SET["$sha"]=1; done
main_merge_count=0
MAIN_FIRST_PARENT["$BASELINE_SHA"]=1
MAIN_COUNT_AT["$BASELINE_SHA"]=0
while IFS= read -r sha; do
  [[ -n "$sha" ]] || continue
  if [[ "${MAIN_MERGE_SET[$sha]:-}" == 1 ]]; then ((main_merge_count += 1)); fi
  MAIN_FIRST_PARENT["$sha"]=1
  MAIN_COUNT_AT["$sha"]="$main_merge_count"
done < <(git -C "$ROOT" rev-list --first-parent --reverse "$BASELINE_SHA..$REMOTE_MAIN")
declare -A DEV_MERGE_SET=()
for dev_merge_sha in "${DEV_MERGES[@]}"; do DEV_MERGE_SET["$dev_merge_sha"]=1; done
declare -A EXISTING_DEV_TAG_FOR_SHA=()
while IFS= read -r existing_dev_tag; do
  [[ -n "$existing_dev_tag" ]] || continue
  existing_dev_sha="$(git -C "$ROOT" rev-parse --verify "$existing_dev_tag^{commit}")" || fail "cannot resolve existing dev tag $existing_dev_tag"
  if [[ -n "${EXISTING_DEV_TAG_FOR_SHA[$existing_dev_sha]:-}" ]]; then
    fail "multiple immutable development tags point to merge $existing_dev_sha: ${EXISTING_DEV_TAG_FOR_SHA[$existing_dev_sha]} and $existing_dev_tag"
  fi
  EXISTING_DEV_TAG_FOR_SHA["$existing_dev_sha"]="$existing_dev_tag"
done < <(git -C "$ROOT" tag --list '1.*.*-dev')
is_dev_promotion_merge() {
  local merge_sha="$1"
  node -e 'const fs=require("node:fs");const rows=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));const sha=process.argv[2];const matches=rows.filter(row=>row.mergeCommit&&row.mergeCommit.oid===sha&&row.baseRefName==="main");const valid=matches.some(row=>row.headRefName==="dev"||new RegExp("^release/harness-[0-9]+[.][0-9]+[.][0-9]+-stable-promotion$").test(row.headRefName||""));process.exit(valid?0:1);' "$RELEASE_PROMOTION_DATA" "$merge_sha"
}
publish_main_releases() {
  local merge_sha second_parent count version release_notes previous_source_sha status
  (("${#MAIN_MERGES[@]}" > 0)) || { log 'main has no release merge after baseline'; return; }
  ensure_tag "$BASELINE_VERSION" "$BASELINE_SHA"
  load_release_promotion_data
  previous_source_sha="$(git -C "$ROOT" rev-parse "$BASELINE_SHA^2" 2>/dev/null || printf '%s' "$BASELINE_SHA")"
  for merge_sha in "${MAIN_MERGES[@]}"; do
    second_parent="$(git -C "$ROOT" rev-parse "$merge_sha^2")"
    count="${MAIN_COUNT_AT[$merge_sha]}"
    version="$BASELINE_MAJOR.$((BASELINE_MINOR + count)).0"
    if is_dev_promotion_merge "$merge_sha"; then
      git -C "$ROOT" merge-base --is-ancestor "$second_parent" "$REMOTE_DEV" || fail "dev promotion $merge_sha has an unintegrated source (second parent $second_parent is not reachable from dev)"
      release_notes="$(prepare_release_notes "$version" false stable "$second_parent" "$previous_source_sha")"
      ensure_tag "$version" "$merge_sha"
      ensure_release "$version" false "$release_notes"
    else
      status=$?
      (( status == 1 )) || fail "multiple main PR records map to merge $merge_sha"
      log "skip stable publication for main merge $merge_sha: it is not a dev-to-main promotion"
    fi
    previous_source_sha="$second_parent"
  done
}
publish_development_prereleases() {
  local merge_sha second_parent candidate candidate_source existing_version existing_sha legacy_version legacy_owner_sha current_main_merges=0 development_count=0 legacy_development_count=0 version release_notes
  local -a unpromoted_dev_merges=() retained=()
  for merge_sha in "${DEV_MERGES[@]}"; do
    second_parent="$(git -C "$ROOT" rev-parse "$merge_sha^2")"
    if [[ "${MAIN_FIRST_PARENT[$second_parent]:-}" == 1 ]]; then
      current_main_merges="${MAIN_COUNT_AT[$second_parent]}"
      retained=()
      for candidate in "${unpromoted_dev_merges[@]}"; do
        candidate_source="$(git -C "$ROOT" rev-parse "$candidate^2")"
        if ! git -C "$ROOT" merge-base --is-ancestor "$candidate_source" "$second_parent"; then
          retained+=("$candidate")
        fi
      done
      unpromoted_dev_merges=("${retained[@]}")
      development_count="${#unpromoted_dev_merges[@]}"
      legacy_development_count=0
      log "main-to-dev synchronization merge $merge_sha updates M=$((BASELINE_MINOR + current_main_merges)) and retains D=$development_count unpromoted dev PR(s)"
      continue
    fi
    unpromoted_dev_merges+=("$merge_sha")
    development_count="${#unpromoted_dev_merges[@]}"
    ((legacy_development_count += 1))
    legacy_version="$BASELINE_MAJOR.$((BASELINE_MINOR + current_main_merges)).$legacy_development_count-dev"
    existing_version="${EXISTING_DEV_TAG_FOR_SHA[$merge_sha]:-}"
    if [[ -n "$existing_version" ]]; then
      version="$existing_version"
      log "preserve immutable development tag $version for its existing merge"
    else
      if git -C "$ROOT" show-ref --verify --quiet "refs/tags/$legacy_version"; then
        legacy_owner_sha="$(git -C "$ROOT" rev-parse --verify "$legacy_version^{commit}")" || fail "cannot resolve legacy immutable tag $legacy_version"
        if [[ "$legacy_owner_sha" != "$merge_sha" && ( "${DEV_MERGE_SET[$legacy_owner_sha]:-}" != 1 || "${EXISTING_DEV_TAG_FOR_SHA[$legacy_owner_sha]:-}" != "$legacy_version" ) ]]; then
          fail "legacy immutable tag $legacy_version was moved: it points to $legacy_owner_sha, expected $merge_sha"
        fi
      fi
      version="$BASELINE_MAJOR.$((BASELINE_MINOR + current_main_merges)).$development_count-dev"
      while git -C "$ROOT" show-ref --verify --quiet "refs/tags/$version"; do
        existing_sha="$(git -C "$ROOT" rev-parse --verify "$version^{commit}")" || fail "cannot resolve colliding immutable tag $version"
        [[ "$existing_sha" == "$merge_sha" ]] && break
        if [[ "${DEV_MERGE_SET[$existing_sha]:-}" != 1 || "${EXISTING_DEV_TAG_FOR_SHA[$existing_sha]:-}" != "$version" ]]; then
          fail "immutable tag $version was moved: it points to $existing_sha, expected $merge_sha"
        fi
        ((development_count += 1))
        version="$BASELINE_MAJOR.$((BASELINE_MINOR + current_main_merges)).$development_count-dev"
        log "version name was already assigned to another dev merge; advanced D to $development_count"
      done
    fi
    release_notes="$(prepare_release_notes "$version" true dev "$merge_sha")"
    ensure_tag "$version" "$merge_sha"
    EXISTING_DEV_TAG_FOR_SHA["$merge_sha"]="$version"
    ensure_release "$version" true "$release_notes"
  done
}
backfill_existing_release_notes() {
  [[ "$GITHUB_REPOSITORY" == "Aeomanate/Harness-for-free-ChatGPT" ]] || {
    log 'historical release backfill skipped outside the canonical Harness repository'
    return
  }
  load_release_pr_data
  load_release_promotion_data
  local release_list ordered_release_list version prerelease tag_sha source_sha current_body generated_notes previous_source_sha
  release_list="$(mktemp "${TMPDIR:-/tmp}/harness-release-list.XXXXXX")"
  ordered_release_list="$(mktemp "${TMPDIR:-/tmp}/harness-release-list-ordered.XXXXXX")"
  gh release list --repo "$GITHUB_REPOSITORY" --limit 1000 --json tagName,isPrerelease > "$release_list" || fail 'cannot enumerate existing GitHub Releases for historical backfill'
  node -e 'const fs=require("node:fs");const rows=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));const version=r=>r.tagName.match(/^(\d+)\.(\d+)\.(\d+)(-dev)?$/);rows.sort((a,b)=>{const x=version(a),y=version(b);if(!x||!y)return a.tagName.localeCompare(b.tagName);for(let i=1;i<=3;i++){const d=Number(x[i])-Number(y[i]);if(d)return d;}return Number(!!x[4])-Number(!!y[4]);});for(const row of rows)console.log(row.tagName+"|"+row.isPrerelease);' "$release_list" > "$ordered_release_list"
  previous_source_sha="$(git -C "$ROOT" rev-parse "$BASELINE_SHA^2" 2>/dev/null || printf '%s' "$BASELINE_SHA")"
  while IFS='|' read -r version prerelease; do
    [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-dev)?$ ]] || continue
    current_body="$(gh release view "$version" --repo "$GITHUB_REPOSITORY" --json body --jq '.body' 2>/dev/null)" || fail "cannot read existing release body: $version"
    tag_sha="$(git -C "$ROOT" rev-parse --verify "refs/tags/$version^{commit}" 2>/dev/null)" || fail "release $version has no locally fetched immutable tag"
    if [[ "$prerelease" == true ]]; then
      generated_notes="$(build_dev_notes "$tag_sha")"
    else
      if git -C "$ROOT" merge-base --is-ancestor "$tag_sha" "$BASELINE_SHA"; then
        if [[ "$tag_sha" == "$BASELINE_SHA" ]]; then
          previous_source_sha="$(git -C "$ROOT" rev-parse "$tag_sha^2" 2>/dev/null || printf '%s' "$tag_sha")"
        fi
        continue
      fi
      source_sha="$(git -C "$ROOT" rev-parse "$tag_sha^2" 2>/dev/null)" || fail "stable release $version does not point to a promotion merge"
      generated_notes="$(build_stable_notes "$source_sha" true "$previous_source_sha")"
      previous_source_sha="$source_sha"
    fi
    if [[ -z "$generated_notes" ]]; then
      log "historical release $version skipped: no new development PRs exist in its source window; existing description preserved"
      continue
    fi
    if [[ "$current_body" != "$generated_notes" ]]; then
      gh release edit "$version" --repo "$GITHUB_REPOSITORY" --notes "$generated_notes" >/dev/null || fail "cannot backfill release description: $version"
      log "backfilled $version with PR, severity, problem, change and author rows"
    else
      log "historical release $version already matches its generated description"
    fi
  done < "$ordered_release_list"
  rm -f -- "$release_list" "$ordered_release_list"
}


if [[ "$TARGET_BRANCH" == main ]]; then
  if (("${#MAIN_MERGES[@]}" > 0)); then
    load_release_promotion_data
    latest_main_merge="${MAIN_MERGES[${#MAIN_MERGES[@]}-1]}"
    latest_release_source="$(git -C "$ROOT" rev-parse "$latest_main_merge^2")"
    if is_dev_promotion_merge "$latest_main_merge"; then
      if ! git -C "$ROOT" merge-base --is-ancestor "$REMOTE_MAIN" "$REMOTE_DEV"; then
        git -C "$ROOT" merge-base --is-ancestor "$latest_release_source" "$REMOTE_DEV" || fail 'dev does not contain the latest dev-promotion source; synchronize main before publishing'
        git -C "$ROOT" diff --quiet "$latest_release_source" "$REMOTE_DEV" || fail 'dev has content changes beyond the latest dev-promotion source; promote or reconcile them before publishing'
      fi
    else
      promotion_status=$?
      (( promotion_status == 1 )) || fail "multiple main PR records map to merge $latest_main_merge"
      log "latest main merge $latest_main_merge is not a dev promotion; stable-source synchronization check skipped"
    fi
  fi
  publish_main_releases
  publish_development_prereleases
else
  log "publish development channel from origin/dev at $REMOTE_DEV"
  publish_development_prereleases
fi
backfill_existing_release_notes
[[ -z "$(git -C "$ROOT" status --porcelain --untracked-files=all)" ]] || fail 'publisher unexpectedly modified the working tree'
log "PASS: $TARGET_BRANCH release metadata published; protected branch refs were not modified"
