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
# layout: executable in Contents/MacOS, plugins in Contents/PlugIns). This
# stage installs the bare executable from inside the bundle; the Linux phase's
# assets/scripts/docs/plugins copies have no Darwin counterpart at this stage,
# and proper bundle packaging (Info.plist, icon, resources, nix run) is
# ticket 08. The attribute is absent on Linux so its derivation is unchanged.
// lib.optionalAttrs platform.isDarwin {
  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin

    cp VPinballX_*.app/Contents/MacOS/VPinballX_* $out/bin/VPinballX

    runHook postInstall
  '';
})
