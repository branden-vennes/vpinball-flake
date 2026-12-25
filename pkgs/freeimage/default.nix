{
  lib,
  upstreamPlatform,
  stdenv,
  pkgs,
  inputs,
  buildType ? "Release",
}:
let
  # The shared-library file names the Platform produces. Linux keeps its brace
  # pattern (libfreeimage.so plus versioned siblings); macOS puts the version
  # before the suffix, so the glob matches every versioned name.
  sharedLibs =
    if upstreamPlatform.isDarwin
    then upstreamPlatform.sharedLibGlob "libfreeimage"
    else "libfreeimage.{so,so.*}";
in
stdenv.mkDerivation {
  name = "freeimage";

  src = inputs.freeimage;

  nativeBuildInputs = with pkgs; [
    cmake
  ];

  cmakeFlags = [
    "-DPLATFORM=${upstreamPlatform.os}"
    "-DARCH=${upstreamPlatform.arch}"
    "-DBUILD_STATIC=OFF"
    "-DCMAKE_BUILD_TYPE=${buildType}"
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib
    cp ${sharedLibs} $out/lib

    mkdir -p $out/include
    cp ../Source/FreeImage.h $out/include/

    runHook postInstall
  '';

  meta = with lib; {
    description = "Open source image library supporting common graphics file formats (toxieainc fork used by vpinball)";
    homepage = "https://github.com/toxieainc/freeimage";
    license = with licenses; [
      {
        fullName = "FreeImage Public License - Version 1.0";
        url = "https://freeimage.sourceforge.io/freeimage-license.txt";
        free = true;
      }
      gpl2Plus
      gpl3Plus
    ];
    platforms = upstreamPlatform.metaPlatforms;
  };

}
