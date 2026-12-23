# The upstream vpinball Platform that a build targets, named as upstream names
# it (linux-x64, macos-arm64), and the facts packages derive from it.
{ stdenv, supportedSystems }:
let
  isDarwin = stdenv.hostPlatform.isDarwin;
in
rec {
  # Values for the PLATFORM and ARCH CMake options that upstream's libraries take.
  os = if isDarwin then "macos" else "linux";
  arch = if isDarwin then "arm64" else "x64";

  # The name of upstream's platform directory, e.g. platforms/macos-arm64.
  name = "${os}-${arch}";

  isLinux = !isDarwin;

  # File suffix of a shared library on the Platform.
  libSuffix = if isDarwin then "dylib" else "so";

  # Shell glob matching a shared library and its versioned names. The version
  # goes before the suffix on macOS (libfoo.1.dylib) and after it on Linux
  # (libfoo.so.1).
  sharedLibGlob =
    libName:
    if isDarwin then "${libName}*.${libSuffix}" else "${libName}.${libSuffix}*";

  # Systems vpinball and its dependency tree declare support for: the ones the
  # flake exposes. Darwin is listed so that its outputs evaluate and can be
  # attempted in CI; a package is only known to build there once its port lands.
  metaPlatforms = supportedSystems;
}
