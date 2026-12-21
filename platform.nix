# The upstream vpinball Platform that a Nix host builds for, named as
# upstream names it (e.g. linux-x64, macos-arm64).
{ lib, stdenv }:
let
  isDarwin = stdenv.hostPlatform.isDarwin;
in
rec {
  os = if isDarwin then "macos" else "linux";
  arch = if isDarwin then "arm64" else "x64";
  name = "${os}-${arch}";
  libSuffix = if isDarwin then "dylib" else "so";

  # Shell glob matching a shared library and its versioned names, which
  # put the version after the suffix on Linux and before it on macOS.
  sharedLibGlob = libName: if isDarwin then "${libName}*.${libSuffix}" else "${libName}.${libSuffix}*";

  # meta.platforms for vpinball and its dependency tree. Darwin is listed so
  # that the tree evaluates and CI can attempt it; it does not build there yet.
  metaPlatforms = lib.platforms.linux ++ [ "aarch64-darwin" ];
}
