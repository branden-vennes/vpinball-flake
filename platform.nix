# The upstream vpinball Platform that a build targets, named as upstream names
# it (linux-x64, macos-arm64), and the facts packages derive from it.
{ lib, stdenv, supportedSystems }:
let
  hostIsDarwin = stdenv.hostPlatform.isDarwin;
in
rec {
  # Values for the PLATFORM and ARCH CMake options that upstream's libraries take.
  os = if hostIsDarwin then "macos" else "linux";
  arch = if hostIsDarwin then "arm64" else "x64";

  # The name of upstream's platform directory, e.g. platforms/macos-arm64.
  name = "${os}-${arch}";

  isDarwin = hostIsDarwin;
  isLinux = !hostIsDarwin;

  # File suffix of a shared library on the Platform.
  libSuffix = if hostIsDarwin then "dylib" else "so";

  # Shell glob matching a shared library and its versioned names. The version
  # goes before the suffix on macOS (libfoo.1.dylib) and after it on Linux
  # (libfoo.so.1).
  sharedLibGlob =
    libName:
    if hostIsDarwin then "${libName}*.${libSuffix}" else "${libName}.${libSuffix}*";

  # CMake flags pinning the target architecture and macOS deployment target,
  # exactly as upstream's macos-arm64 scripts pass them. The vpinball-style
  # libraries (freeimage, pinmame, libdof, ...) set the architecture inside
  # their own CMake from PLATFORM/ARCH, so they do not take this list;
  # freeimage and pinmame additionally set the deployment target there.
  # Empty on Linux.
  cmakeOsxFlags = lib.optionals hostIsDarwin [
    "-DCMAKE_OSX_ARCHITECTURES=${arch}"
    "-DCMAKE_OSX_DEPLOYMENT_TARGET=14.0"
  ];

  # Systems vpinball and its dependency tree declare support for: the ones the
  # flake exposes. Darwin is listed so that its outputs evaluate and can be
  # attempted in CI; a package is only known to build there once its port lands.
  metaPlatforms = supportedSystems;
}
