#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${GITHUB_WORKSPACE:-$PWD}"
SHA="${GITHUB_SHA:-}"
REMOTE="${STABLE_TAG_REMOTE:-origin}"
TAG=stable

fail(){ printf '[stable-channel] ERROR: %s\n' "$*" >&2; exit 2; }
log(){ printf '[stable-channel] %s\n' "$*"; }

[[ -d "$ROOT/.git" || -f "$ROOT/.git" ]] || fail "not a Git worktree: $ROOT"
[[ "$SHA" =~ ^[0-9a-f]{40}$ ]] || fail "GITHUB_SHA must be a full commit SHA: $SHA"
git -C "$ROOT" cat-file -e "$SHA^{commit}" 2>/dev/null || fail "release commit is unavailable: $SHA"
remote_stable="$(git -C "$ROOT" ls-remote "$REMOTE" refs/tags/stable | awk 'NR==1 {print $1}')"
if [[ -n "$remote_stable" ]]; then
  git -C "$ROOT" fetch --quiet --no-tags "$REMOTE" "+refs/tags/stable:refs/tags/stable" || fail "cannot refresh mutable stable channel tag from $REMOTE"
fi

mapfile -t stable_tags < <(git -C "$ROOT" tag --points-at "$SHA" --list '1.*.0' | grep -E '^1\.[0-9]+\.0$' || true)
(("${#stable_tags[@]}" > 0)) || { log "no stable release tag points at $SHA; channel pointer unchanged"; exit 0; }
for tag in "${stable_tags[@]}"; do
  is_prerelease="$(gh release view "$tag" --repo "$GITHUB_REPOSITORY" --json isPrerelease --jq '.isPrerelease')" || fail "GitHub Release $tag is unavailable"
  [[ "$is_prerelease" == false ]] || fail "release $tag is unexpectedly a prerelease"
  log "verified stable GitHub Release $tag -> $SHA"
done

current="$(git -C "$ROOT" rev-parse -q --verify "refs/tags/$TAG^{commit}" || true)"
if [[ "$current" == "$SHA" ]]; then
  log "PASS: stable channel already points at $SHA"
  exit 0
fi
if [[ -n "$current" ]]; then
  git -C "$ROOT" merge-base --is-ancestor "$current" "$SHA" || fail "stable channel cannot move backwards or across divergent history: $current -> $SHA"
  log "advance stable channel $current -> $SHA"
else
  log "create stable channel tag -> $SHA"
fi
git -C "$ROOT" tag -f "$TAG" "$SHA"
git -C "$ROOT" push --force "$REMOTE" "refs/tags/$TAG"
resolved="$(git -C "$ROOT" ls-remote "$REMOTE" "refs/tags/$TAG" | awk 'NR==1 {print $1}')"
[[ "$resolved" == "$SHA" ]] || fail "remote stable tag resolves to ${resolved:-missing}, expected $SHA"
log "PASS: stable channel now resolves to $SHA"
