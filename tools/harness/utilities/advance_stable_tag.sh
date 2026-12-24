#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${GITHUB_WORKSPACE:-$PWD}"
SHA="${GITHUB_SHA:-}"
REMOTE="${STABLE_TAG_REMOTE:-origin}"
TAG=stable

fail(){ printf '[stable-channel] ERROR: %s\n' "$*" >&2; exit 2; }
log(){ printf '[stable-channel] %s\n' "$*"; }
self_test(){
  local tmp repo remote fakebin first second no_release prerelease orphan remote_sha
  tmp="$(mktemp -d)"
  trap 'rm -rf -- "$tmp"' RETURN
  repo="$tmp/repo"; remote="$tmp/remote.git"; fakebin="$tmp/bin"
  mkdir -p "$fakebin"
  git init -q --bare "$remote"
  git init -q --initial-branch=main "$repo"
  git -C "$repo" config user.name 'Stable Channel Test'
  git -C "$repo" config user.email 'stable-channel@example.invalid'
  git -C "$repo" remote add origin "$remote"
  cat > "$fakebin/gh" <<'GH'
#!/usr/bin/env bash
if [[ "$1" == release && "$2" == view ]]; then
  printf '%s\n' "\${GH_PRERELEASE:-false}"
else
  exit 1
fi
GH
  chmod +x "$fakebin/gh"
  printf 'first\n' > "$repo/file"
  git -C "$repo" add file
  git -C "$repo" commit -qm 'first stable release'
  first="$(git -C "$repo" rev-parse HEAD)"
  git -C "$repo" tag 1.1.0 "$first"
  git -C "$repo" tag stable "$first"
  git -C "$repo" push -q -u origin main --tags
  printf 'second\n' >> "$repo/file"
  git -C "$repo" commit -qam 'second stable release'
  second="$(git -C "$repo" rev-parse HEAD)"
  git -C "$repo" tag 1.2.0 "$second"
  git -C "$repo" push -q origin main --tags
  env PATH="$fakebin:$PATH" GITHUB_WORKSPACE="$repo" GITHUB_SHA="$second" GITHUB_REPOSITORY='Aeomanate/Harness-for-free-ChatGPT' STABLE_TAG_REMOTE=origin bash "$0"
  remote_sha="$(git -C "$repo" ls-remote origin refs/tags/stable | awk 'NR==1 {print $1}')"
  [[ "$remote_sha" == "$second" ]] || fail 'stable tag did not advance to the next immutable release'
  log 'self-test: stable channel advances after a stable release'

  printf 'no release tag\n' >> "$repo/file"
  git -C "$repo" commit -qam 'unreleased development change'
  no_release="$(git -C "$repo" rev-parse HEAD)"
  env PATH="$fakebin:$PATH" GITHUB_WORKSPACE="$repo" GITHUB_SHA="$no_release" GITHUB_REPOSITORY='Aeomanate/Harness-for-free-ChatGPT' STABLE_TAG_REMOTE=origin bash "$0"
  remote_sha="$(git -C "$repo" ls-remote origin refs/tags/stable | awk 'NR==1 {print $1}')"
  [[ "$remote_sha" == "$second" ]] || fail 'stable tag moved without a stable release'
  log 'self-test: untagged changes do not move stable'

  printf 'prerelease\n' >> "$repo/file"
  git -C "$repo" commit -qam 'prerelease candidate'
  prerelease="$(git -C "$repo" rev-parse HEAD)"
  git -C "$repo" tag 1.3.0 "$prerelease"
  git -C "$repo" push -q origin main --tags
  if env PATH="$fakebin:$PATH" GH_PRERELEASE=true GITHUB_WORKSPACE="$repo" GITHUB_SHA="$prerelease" GITHUB_REPOSITORY='Aeomanate/Harness-for-free-ChatGPT' STABLE_TAG_REMOTE=origin bash "$0"; then
    fail 'prerelease was accepted for stable channel'
  fi
  log 'self-test: prerelease cannot move stable'

  git -C "$repo" checkout -q --orphan orphan
  git -C "$repo" rm -rf -q .
  printf 'divergent\n' > "$repo/file"
  git -C "$repo" add file
  git -C "$repo" commit -qm 'divergent release history'
  orphan="$(git -C "$repo" rev-parse HEAD)"
  git -C "$repo" tag 1.4.0 "$orphan"
  if env PATH="$fakebin:$PATH" GITHUB_WORKSPACE="$repo" GITHUB_SHA="$orphan" GITHUB_REPOSITORY='Aeomanate/Harness-for-free-ChatGPT' STABLE_TAG_REMOTE=origin bash "$0"; then
    fail 'divergent release history moved stable'
  fi
  remote_sha="$(git -C "$repo" ls-remote origin refs/tags/stable | awk 'NR==1 {print $1}')"
  [[ "$remote_sha" == "$second" ]] || fail 'stable tag changed after a rejected divergent release'
  log 'self-test: divergent history cannot move stable'
  log 'PASS'
}
if [[ "\${1:-}" == --self-test ]]; then self_test; exit 0; fi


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
