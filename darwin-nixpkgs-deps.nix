# Dependencies sourced from nixpkgs on Darwin (ADR 0001). Linux keeps the
# SHA-pinned derivations in pkgs/.
#
# Rules, in ADR order:
#   1. Pin equals the locked nixpkgs version: use the nixpkgs package.
#   2. Pin differs: take the nixpkgs recipe and override its source to the
#      pinned commit.
#   3. No nixpkgs equivalent: keep the handwritten recipe in pkgs/ (forks and
#      vpinball-specific builds: cargs, sockpp and the graphics stack
#      freeimage/bgfx/bgfx-shaderc). flake.nix's darwinGraphics adds the
#      graphics trio to the Darwin deps-build check; cargs and sockpp are not
#      covered there yet.
#
# Entries are unmodified nixpkgs packages unless noted. Each deviation is
# recorded here and on the ticket that introduced it. Everything here is
# built in release mode.
{ pkgs, inputs }:
let
  inherit (pkgs) lib;

  # --- Rule 1: exact matches ---

  # libogg and libopus are built shared-only by their nixpkgs recipes on
  # Darwin, but upstream's macOS build and vpinball link the static
  # archives. Keep nixpkgs' source and derivation, override the build to static.
  # libogg's doc output would be empty and is dropped.

  liboggStatic = pkgs.libogg.overrideAttrs (_: prev: {
    # Drop the doc output since it would be empty (we're not installing docs)
    outputs = [
      "out"
      "dev"
    ];
    # Build static instead of shared, drop docs and tests, enable PIC
    cmakeFlags = [
      "-DBUILD_SHARED_LIBS=OFF"
      "-DCMAKE_POSITION_INDEPENDENT_CODE=ON"
      "-DINSTALL_DOCS=OFF"
      "-DBUILD_TESTING=OFF"
    ];
  });

  libopusStatic = pkgs.libopus.overrideAttrs (_: prev: {
    # Build static instead of shared (meson's default_library flag)
    mesonFlags = prev.mesonFlags ++ [ "-Ddefault_library=static" ];
  });

  # --- Rule 2: nixpkgs derivations with a pinned source version---

  # SDL3 3.4.22 (nixpkgs 3.4.20)
  # upstream does not enable X11 or EGL
  sdl3PinnedSource = (pkgs.sdl3.override { x11Support = false; }).overrideAttrs (_: prev: {
    version = "3.4.22";
    src = inputs.sdl3;
    outputs = [
      "lib"
      "dev"
      "out"
    ];
    cmakeFlags =
      let
        # SDL_TESTS, SDL_INSTALL_TESTS and SDL_OPENGLES are also disabled in the upstream build for macos
        kept = lib.filter (
          flag:
          !(lib.any (prefix: lib.hasPrefix prefix flag) [
            "-DSDL_TESTS"
            "-DSDL_INSTALL_TESTS"
            "-DSDL_OPENGLES"
          ])
        ) prev.cmakeFlags;
      in
      kept
      ++ [
        "-DSDL_TESTS:BOOL=FALSE"
        "-DSDL_INSTALL_TESTS:BOOL=FALSE"
        "-DSDL_OPENGLES:BOOL=FALSE"
      ];
    # The nixpkgs version of sdl3 runs tests in the `postInstall` script.  The upstream vpinball build skips the tests
    # (as noted above), therefore we will also want to skip the tests here since we never build them.
    postInstall = "";
    # 3.4.22's platform_testGetPowerInfo fails and testautomation-no-simd times out on Macos
    doCheck = false;
    # Removing the changelog because nixpkgs derives the changelog URL from `src.tag`,
    # This pinned store path does not have access to `src.tag`.
    meta = builtins.removeAttrs prev.meta [ "changelog" ];
  });

  # Opusfile 0.12 patch commit (nixpkgs 0.12)
  opusfilePinnedSource = pkgs.opusfile.overrideAttrs (_: prev: {
    version = "0.12-unstable-2026-03-28";
    src = inputs.opusfile;

    # This project uses autotools for building and the pinned git archive has no ./configure,
    # so we will use autoreconf.
    nativeBuildInputs = prev.nativeBuildInputs ++ [ pkgs.autoreconfHook ];

    # Only keep the include-multistream patch; the CVE-2022-47021 fix is already in the pinned snapshot
    patches =
      let
        kept = lib.filter (p: lib.hasSuffix "include-multistream.patch" (toString p)) prev.patches;
      in
      assert lib.length kept == 1;
      kept;

    # Static only, with HTTP/doc/examples off like the Linux derivation and the upstream's macOS build
    configureFlags = prev.configureFlags ++ [
      "--disable-shared"
      "--enable-static"
      "--disable-http"
      "--disable-doc"
    ];
    dontDisableStatic = true;
  });

  # Libspatialaudio 0.4.1 (nixpkgs 0.3.)
  libspatialaudioPinnedSource = pkgs.libspatialaudio.overrideAttrs (_: prev: {
    version = "0.4.1";
    src = inputs.libspatialaudio;
    # The nixpks derivation made some cmake configurations that aren't necessary with CMake 3.23.
    postPatch = "";
    # Static like the Linux derivation and upstream's macOS build.  The single `out` output keeps the
    # archive, the include directory, and the spatialaudio headers together. CMAKE_INSTALL_LIBDIR=lib fixes the
    # doubled path in the pc file.  The nixpkgs' cmake hook passes an absolute libdir.
    cmakeFlags = (prev.cmakeFlags or [ ]) ++ [
      "-DBUILD_SHARED_LIBS=OFF"
      "-DBUILD_TESTING=OFF"
      "-DCMAKE_POSITION_INDEPENDENT_CODE=ON"
      "-DCMAKE_INSTALL_LIBDIR=lib"
    ];
  });

  # Libserialport 0.1.2 (nixpkgs 0.1.2)
  libserialportPinnedSource = pkgs.libserialport.overrideAttrs (_: prev: {
    src = inputs.libserialport;

    # The pinned git archive has no ./configure, so we need to run autoreconf.
    nativeBuildInputs = prev.nativeBuildInputs ++ [ pkgs.autoreconfHook ];
  });

  libserialportDofPinnedSource = libserialportPinnedSource.overrideAttrs (_: prev: {
    # Use libdof's own pin; today identical to libzedmd's, but a future divergence
    # follows inputs.libserialportDof rather than silently using libzedmd's commit
    src = inputs.libserialportDof;
  });

  # Libusb 1.0.29
  # docs have been skipped because they are unused in this build
  libusbDofPinnedSource = (pkgs.libusb1.override { withDocs = false; }).overrideAttrs (_: prev: {
    version = "1.0.29";
    src = inputs.libusbDof;
  });
in
{
  # --- Rule 1 ---
  # zlib 1.4
  zlib = pkgs.zlib;
  # libogg 1.3.6
  libogg = liboggStatic;
  # libopus 1.6.1
  libopus = libopusStatic;
  # libmysofa 1.3.5
  libmysofa = pkgs.libmysofa;
  # OpenXR-SDK-Source 1.1.65
  openxr = pkgs.openxr-loader;
  # SDL_image 3.4.10 and SDL_ttf 3.2.2 are exact matches, but nixpkgs builds
  # them against nixpkgs SDL3 3.4.20; point them at the pinned SDL3 so the
  # closure carries one SDL3. Recorded in ADR 0001.
  sdl3-image = pkgs.sdl3-image.override { sdl3 = sdl3PinnedSource; };
  sdl3-ttf = pkgs.sdl3-ttf.override { sdl3 = sdl3PinnedSource; };
  # libusb 1.0.30 (libdmdutil's pin)
  libusb = pkgs.libusb1;
  # hidapi 0.15.0
  hidapi = pkgs.hidapi;

  # --- Rule 2 ---
  sdl3 = sdl3PinnedSource;
  opusfile = opusfilePinnedSource;
  libspatialaudio = libspatialaudioPinnedSource;
  libserialport = libserialportPinnedSource;
  libserialportDof = libserialportDofPinnedSource;
  libusbDof = libusbDofPinnedSource;
}
