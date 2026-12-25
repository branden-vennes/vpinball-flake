#!/usr/bin/env bash

set -euo pipefail

FLAKE_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$FLAKE_ROOT"

die() { echo "error: $*" >&2; exit 2; }

command -v nix >/dev/null || die "nix not found"
command -v git >/dev/null || die "git not found"
command -v jq >/dev/null || die "jq not found"

BASE_REF="${1:-origin/main}"

resolve_commit() {
  local ref="$1"
  git rev-parse --verify --quiet "refs/remotes/origin/${ref}^{commit}" 2>/dev/null \
    || git rev-parse --verify --quiet "${ref}^{commit}" 2>/dev/null \
    || die "cannot resolve base ref '${ref}'"
}

SYSTEM="x86_64-linux"
ATTRS=(packages devShells)

head_sha="$(git rev-parse HEAD)"
base_tip="$(resolve_commit "$BASE_REF")"
merge_base="$(git merge-base "$head_sha" "$base_tip")" \
  || die "no common ancestor between HEAD and '${BASE_REF}'"

tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT
mkdir -p "$tmpdir/base" "$tmpdir/head"

eval_derivations() {
  local sha="$1" dest="$2" attr
  local flake_ref="git+file://${FLAKE_ROOT}?rev=${sha}"
  for attr in "${ATTRS[@]}"; do
    nix eval --extra-experimental-features "nix-command flakes" --json \
      "${flake_ref}#${attr}.${SYSTEM}" \
      --apply 'set: builtins.mapAttrs (_: v: if builtins.isAttrs v && (v.type or null) == "derivation" then v.drvPath else null) set' \
      > "$dest/${attr}.json" \
      || die "failed to evaluate ${attr}.${SYSTEM} at ${sha}"
    jq -r --arg attr "$attr" \
      'to_entries | sort_by(.key)[] | "\($attr).\(.key)=\(.value)"' \
      "$dest/${attr}.json" > "$dest/${attr}.txt"
  done
}

eval_derivations "$merge_base" "$tmpdir/base"
eval_derivations "$head_sha" "$tmpdir/head"

echo "=== check-linux-derivations.sh ==="
echo "base: ${merge_base} (merge-base with ${BASE_REF})"
echo "head: ${head_sha}"
echo

status=0
for attr in "${ATTRS[@]}"; do
  if diff -u --label "base ${attr}" --label "head ${attr}" \
      "$tmpdir/base/${attr}.txt" "$tmpdir/head/${attr}.txt" > "$tmpdir/${attr}.diff"; then
    count="$(wc -l < "$tmpdir/head/${attr}.txt" | tr -d ' ')"
    echo "${attr}.${SYSTEM}: unchanged (${count} derivations)"
  else
    echo "${attr}.${SYSTEM}: CHANGED" >&2
    cat "$tmpdir/${attr}.diff" >&2
    status=1
  fi
done

if [ "$status" -ne 0 ]; then
  echo >&2
  echo "FAIL: ${SYSTEM} derivation paths changed; Linux outputs must not change." >&2
  exit 1
fi

echo
echo "OK: ${SYSTEM} derivation paths are unchanged."
