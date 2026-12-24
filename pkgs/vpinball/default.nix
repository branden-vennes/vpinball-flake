# TODO: will segfault if ~/.config/user-dirs.dirs is not fully formed with xdg-user-dirs-update
{
  stdenv,
  pkgs,
  lib,
  inputs,
  vpinPkgs,
  buildType ? "Release"
}:
let
  platform = vpinPkgs.upstreamPlatform;
  isLinux = platform.isLinux;

  # Lifted out of the derivation so the Darwin rpath flags below derive their
  # directories from the same list; the evaluated values are unchanged.
  buildInputs = (with pkgs; [
    # vpinball upstream is using a SHA that is pinned around v7
    # If the vpinball updates to v8 this should be updated.
    ffmpeg

    # System dependencies. The Linux-only ones are spliced in where they sit
    # rather than grouped, so the Linux list and its derivation are unchanged.
    libzip
  ] ++ lib.optionals isLinux [
    pipewire
  ] ++ [
    nasm
  ] ++ lib.optionals isLinux [
    libdrm
    libxi
    libgbm
    libGLU
    libGL
    egl-wayland
    libx11
    libxcursor
    libxscrnsaver
    libxrandr
    libxkbcommon
    libxtst
  ])
  # SHA-pinned custom dependencies (see vpinPkgs in flake.nix)
  ++ (with vpinPkgs; [
    freeimage
    bgfx
    bgfx-shaderc
    pinmame
    libdmdutil
    libwinevbs
    libaltsound
    libdof
    libpupdmd
    libserum
    hidapi
    libvni
    openxr
    zlib
    libogg
    libopus
    opusfile
    libmysofa
    libspatialaudio
    pinmame-data
    sdl3
    sdl3-ttf
    sdl3-image
  ]);

  # Darwin only: several dependencies (freeimage, libwinevbs, bgfx and the
  # plugin-linked pinball/DMD libraries) carry @rpath install names, and
  # upstream's CMake gives the bundle a single @executable_path/../Frameworks
  # rpath that only resolves inside a bundle layout. Embed the store library
  # directories as rpaths at link time so @rpath dependencies resolve from the
  # Nix store. These flags cannot travel as cmakeFlags list elements: Nix
  # exports list attributes as a space-joined string and the cmake hook
  # re-splits it, shredding space-containing values. They go through
  # cmakeFlagsArray in postPatch instead (a bash array the cmake hook
  # concatenates verbatim). Only the Darwin splice below uses them, so the
  # Linux derivation is unchanged.
  # Tool/data inputs have no lib directory; excluding them keeps the binaries
  # from carrying store references to build-only packages for rpaths that
  # would never resolve anything anyway.
  rpathInputs =
    builtins.filter
      (dep: !builtins.elem (dep.pname or dep.name or "") [
        "nasm"
        "bgfx-shaderc"
        "pinmame-data"
      ])
      buildInputs;
  rpathDirs = map (dep: "${lib.getLib dep}/lib") rpathInputs;
  rpathLinkerFlagString =
    lib.concatMapStringsSep " " (dir: "-Wl,-rpath,${dir}") rpathDirs;
in
stdenv.mkDerivation ({
  pname = "vpinball";
  # Version reflects the pinned upstream commit, e.g. "unstable-1a2b3c".
  version = "unstable-${lib.strings.substring 0 6 inputs.vpinball.rev}";

  src = inputs.vpinball;

  nativeBuildInputs = with pkgs; [
    pkg-config
    bison
    cmake
  ];

  inherit buildInputs;

  hardeningDisable = [ "format" ];

  # Upstream's platforms/<platform>/external.sh normally downloads and builds
  # these into the third-party/ staging tree. In Nix each is a separate
  # derivation; stage them into the (writable) workspace to mirror that layout.
  # Note: $PWD, not $src — the store path is read-only.
  #
  # nixpkgs packages on Darwin split headers (dev) and static libs (static)
  # into separate outputs; the lib.get* helpers fall back to the derivation
  # itself for the single-output pinned recipes.
  preConfigure = ''
    runHook prePreConfigure

    # shaderc host tool (compiles the embedded BGFX shaders at build time)
    mkdir -p third-party/tools/${platform.name}
    cp ${vpinPkgs.bgfx-shaderc}/bin/shaderc third-party/tools/${platform.name}/

    # Static libs linked by name from third-party/build-libs/${platform.name}
    mkdir -p third-party/build-libs/${platform.name}
    cp ${lib.getStatic vpinPkgs.zlib}/lib/libz.a third-party/build-libs/${platform.name}/
    cp ${lib.getStatic vpinPkgs.libogg}/lib/libogg.a third-party/build-libs/${platform.name}/
    cp ${lib.getStatic vpinPkgs.libopus}/lib/libopus.a third-party/build-libs/${platform.name}/
    cp ${lib.getStatic vpinPkgs.opusfile}/lib/libopusfile.a third-party/build-libs/${platform.name}/
    cp ${lib.getStatic vpinPkgs.libmysofa}/lib/libmysofa.a third-party/build-libs/${platform.name}/
    cp ${lib.getStatic vpinPkgs.libspatialaudio}/lib/libspatialaudio.a third-party/build-libs/${platform.name}/

    # OpenXR runtime loader (linked from third-party/runtime-libs/${platform.name})
    mkdir -p third-party/runtime-libs/${platform.name}
    cp -a ${lib.getLib vpinPkgs.openxr}/lib/${platform.sharedLibGlob "libopenxr_loader"} third-party/runtime-libs/${platform.name}/

    # Headers expected under third-party/include/
    cp -r ${lib.getDev vpinPkgs.zlib}/include/. third-party/include/
    cp -r ${lib.getDev vpinPkgs.libogg}/include/ogg third-party/include/
    # The pinned opus/opusfile installs under include/opus/; upstream
    # flattens these into third-party/include/ (miniaudio includes <opusfile.h>)
    cp ${lib.getDev vpinPkgs.libopus}/include/opus/*.h third-party/include/
    cp ${lib.getDev vpinPkgs.opusfile}/include/opus/opusfile.h third-party/include/
    cp ${lib.getDev vpinPkgs.libmysofa}/include/mysofa.h ${lib.getDev vpinPkgs.libmysofa}/include/mysofa_export.h third-party/include/
    cp -r ${lib.getDev vpinPkgs.libspatialaudio}/include/spatialaudio third-party/include/
    mkdir -p third-party/include/openxr
    cp ${lib.getDev vpinPkgs.openxr}/include/openxr/*.h third-party/include/openxr/

    # PinMAME machine data, shipped with the pinmame plugin as default data
    mkdir -p third-party/memmaps third-party/gamedefs
    cp -r ${vpinPkgs.pinmame-data}/memmaps/. third-party/memmaps/
    cp -r ${vpinPkgs.pinmame-data}/gamedefs/. third-party/gamedefs/

    runHook postPreConfigure
  '';

  cmakeFlags = [
    "-DPLATFORM=${platform.os}"
    "-DARCH=${platform.arch}"
    "-DBUILD_SHARED=OFF"
    "-DPOST_BUILD_COPY_EXT_LIBS=OFF"
  ]
  # x64 only: arm64 has no SSSE3.
  ++ lib.optionals (platform.arch == "x64") [
    "-DCMAKE_CXX_FLAGS=-mssse3"
  ]
  ++ [
    "-DCMAKE_BUILD_TYPE=${buildType}"
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    mkdir -p $out/plugins

    cp VPinballX_* $out/
    cp -r assets $out/
    cp -r scripts $out/
    cp -r docs $out/

    cp -r plugins $out/

    ln -s $out/VPinballX_* $out/bin/VPinballX

    runHook postInstall
  '';

  meta = with pkgs.lib; {
    description = "Visual Pinball Engine (open-source pinball simulator)";
    homepage = "https://github.com/vpinball/vpinball";
    license = licenses.gpl3Plus;
    platforms = platform.metaPlatforms;
    mainProgram = "VPinballX";
  };
}
# On macOS, CMake always assembles VPinballX_<RENDERER>.app (upstream's macos
# layout: executable in Contents/MacOS, plugins in Contents/PlugIns, resources
# and icon in Contents/Resources). This stage installs the bundle as the main
# output and exposes bin/VPinballX (an exec wrapper, see installPhase), so nix
# run works and the bundle can be copied to Applications. Dynamic libraries
# resolve from the Nix store via the rpaths embedded at link time (see
# rpathLinkerFlagString above). The attribute is absent on Linux so its
# derivation is unchanged.
// lib.optionalAttrs platform.isDarwin {
  # Runs before CMake configure; appends the store rpath flags (see above).
  postPatch = ''
    cmakeFlagsArray+=(
      "-DCMAKE_EXE_LINKER_FLAGS=${rpathLinkerFlagString}"
      "-DCMAKE_MODULE_LINKER_FLAGS=${rpathLinkerFlagString}"
    )
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin

    cp -a VPinballX_*.app $out/

    # bin/VPinballX execs the executable inside the bundle instead of symlinking
    # to it: NSBundle identifies the main bundle from the path the process was
    # exec'd with, and a symlinked path has no .app/Contents/MacOS component,
    # which makes SDL_GetBasePath (and with it the asset/plugin lookup) fall
    # back to the bin directory. The exe is located by the same glob as the
    # bundle, so a renderer change cannot leave the wrapper dangling.
    vpx_exe="$(echo "$out"/VPinballX_*.app/Contents/MacOS/VPinballX_*)"
    printf '#!/bin/sh\nexec "%s" "$@"\n' "$vpx_exe" > $out/bin/VPinballX
    chmod +x $out/bin/VPinballX

    runHook postInstall
  '';
})
