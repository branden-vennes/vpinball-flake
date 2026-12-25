{
  lib,
  upstreamPlatform,
  stdenv,
  pkgs,
  inputs,
  buildType ? "Release",
}:
stdenv.mkDerivation ({
  name = "libwinevbs";

  src = inputs.libwinevbs;

  nativeBuildInputs = with pkgs; [
    bison
    cmake
  ];

  #buildInputs = with pkgs; [
  #];

  cmakeFlags = [
    "-DPLATFORM=${upstreamPlatform.os}"
    "-DARCH=${upstreamPlatform.arch}"
    "-DPOST_BUILD_COPY_EXT_LIBS=OFF"
    "-DCMAKE_BUILD_TYPE=${buildType}"
  ]
  ++ lib.optionals upstreamPlatform.isLinux [
    "-DCMAKE_C_FLAGS=-Wno-format-security"
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/include/libwinevbs
    mkdir -p $out/lib

    cp -a ${upstreamPlatform.sharedLibGlob "libwinevbs"} $out/lib
    cp -r ../include/* $out/include/libwinevbs/
    cp -r ../wine/include/* $out/include/
    cp -r ../atl/include/* $out/include/
    cp -r ../atlmfc/include/* $out/include/

    runHook postInstall
  '';

  meta = with lib; {
    description = "Wine-based VBScript (Visual Basic Script) runtime wrapper used by vpinball";
    homepage = "https://github.com/vpinball/libwinevbs";
    # No LICENSE file in repo; README states code is from Wine (LGPL-2.1) and ReactOS (GPL-2.0)
    license = with licenses; [ lgpl21Only gpl2Only ];
    platforms = upstreamPlatform.metaPlatforms;
  };
}
# Apple's <locale.h> does not declare locale_t/uselocale/newlocale; they
# live in <xlocale.h>, but windef.h's __LIBWINEVBS__ shim assumes the glibc
# layout. The xlocale.h file must be included on Apple; the patched header is installed, so
# consumers of this derivation get the fix too. The attribute is absent on
# Linux so its derivation is unchanged.
// lib.optionalAttrs upstreamPlatform.isDarwin {
  postPatch = ''
    sed -i 's|#include <locale.h>|#ifdef __APPLE__\n#include <xlocale.h>\n#endif\n#include <locale.h>|' wine/include/windef.h
  '';
})
