#!/usr/bin/env bash
# update_bgfx_cmake — re-pin the bgfx-cmake flake input to the version
# that vpinball's upstream build declares.
#
# bgfx-cmake is the one dependency that can't be fetched purely in
# upstream-sources.nix: the live bkaradzic/bgfx.cmake git tree contains
# only the CMake scripts (no bx/bimg/bgfx), so the actual libraries exist
# solely inside the assembled GitHub release tarball. That tarball is
# pinned as a flake input, keyed off vpinball's BGFX_CMAKE_VERSION.
#
# This script reads the version vpinball wants (exported as
# `bgfxCmakeVersion` by upstream-sources.nix), rewrites the pinned release
# URL in the bgfx-cmake input block of flake.nix, and runs
# `nix flake update bgfx-cmake` to refresh the lock.
#
# Exit 0 on success, 2 on tool/network failure.

set -eu

FLAKE_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$FLAKE_ROOT"

die() { echo "error: $*" >&2; exit 2; }

command -v nix >/dev/null || die "nix not found"

# Resolve the version vpinball's config.sh declares. upstream-sources.nix
# already exposes this as `bgfxCmakeVersion` (parsed from config.sh), so
# we read it straight out of the evaluated sources rather than re-parsing.
WANTED="$(nix eval --raw --impure --expr \
  "(builtins.getFlake (toString ./.)).legacyPackages.x86_64-linux.sources.bgfxCmakeVersion" \
)" || die "failed to resolve BGFX_CMAKE_VERSION from vpinball config"
[ -n "$WANTED" ] || die "empty BGFX_CMAKE_VERSION"

echo "vpinball declares bgfx.cmake version: ${WANTED}"

# Read the version currently pinned in flake.nix so we can skip the work
# (and the lock churn) when they already match.
PINNED="$(grep -oE 'bgfx\.cmake/releases/download/v[^/]+/bgfx\.cmake\.v[^/]+\.tar\.gz' flake.nix \
  | head -n1 | sed -E 's#.*/v([0-9][^/]*)/bgfx\.cmake\.v.*#\1#')"

if [ "$WANTED" = "$PINNED" ]; then
  echo "flake.nix already pinned to ${PINNED}; nothing to do."
  exit 0
fi

echo "re-pinning bgfx-cmake: ${PINNED:-<none>} -> ${WANTED}"

# Rewrite the release URL inside the bgfx-cmake input block. The URL has
# the version in two places (the /v<ver>/ path segment and the filename),
# so both are replaced from a single template.
NEW_URL="https://github.com/bkaradzic/bgfx.cmake/releases/download/v${WANTED}/bgfx.cmake.v${WANTED}.tar.gz"

grep -qE '^[[:space:]]*bgfx-cmake[[:space:]]*=[[:space:]]*\{' flake.nix \
  || die "bgfx-cmake input block not found in flake.nix"

tmp="$(mktemp)"
awk -v newurl="$NEW_URL" '
  !inblk && /^[[:space:]]*bgfx-cmake[[:space:]]*=[[:space:]]*\{/ { inblk = 1 }
  inblk {
    if ($0 ~ /^[[:space:]]*url[[:space:]]*=/) {
      # Preserve the leading indentation of the existing url line.
      line = $0
      sub(/url[[:space:]]*=.*/, "", line)
      printf "%surl = \"%s\";\n", line, newurl
      next
    }
    if ($0 ~ /^[[:space:]]*\};/) { inblk = 0 }
    print
    next
  }
  { print }
' flake.nix > "$tmp"
mv "$tmp" flake.nix

# Refresh the lock so the new tarball's hash is recorded. --override-input
# would also work, but a targeted `nix flake update` keeps flake.nix as the
# single source of truth for the pinned URL.
nix flake update bgfx-cmake

echo "✅ bgfx-cmake pinned to ${WANTED}"