# Dependencies whose upstream pin matches the locked nixpkgs version exactly.
# On Darwin these come from nixpkgs instead of the SHA-pinned recipes in
# pkgs/; Linux keeps building the pinned recipes (ADR 0001).
#
# Entries are unmodified nixpkgs packages unless noted. Each deviation is
# recorded here and on the ticket that introduced it.
{ pkgs }:
let
  # libogg and libopus are built shared-only by their nixpkgs recipes on
  # Darwin, but upstream's macOS build and vpinball link the static
  # archives. Keep nixpkgs' source and recipe, override the build to static.
  # libogg's doc output would be empty and is dropped.
  liboggStatic = pkgs.libogg.overrideAttrs (_: prev: {
    outputs = [
      "out"
      "dev"
    ];
    cmakeFlags = [
      "-DBUILD_SHARED_LIBS=OFF"
      "-DCMAKE_POSITION_INDEPENDENT_CODE=ON"
      "-DINSTALL_DOCS=OFF"
      "-DBUILD_TESTING=OFF"
    ];
  });

  libopusStatic = pkgs.libopus.overrideAttrs (final: prev: {
    mesonFlags = prev.mesonFlags ++ [ "-Ddefault_library=static" ];
  });
in
{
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
  # SDL_image 3.4.10
  sdl3-image = pkgs.sdl3-image;
  # SDL_ttf 3.2.2
  sdl3-ttf = pkgs.sdl3-ttf;
  # libusb 1.0.30 (libdmdutil's pin)
  libusb = pkgs.libusb1;
  # hidapi 0.15.0
  hidapi = pkgs.hidapi;
}
