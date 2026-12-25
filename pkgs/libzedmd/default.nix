{
  lib,
  upstreamPlatform,
  stdenv,
  pkgs,
  vpinPkgs,
  inputs,
  buildType ? "Release",
}:
stdenv.mkDerivation {
  name = "libzedmd";

  src = inputs.libzedmd;

  nativeBuildInputs = with pkgs; [
    cmake
  ];

  buildInputs = with vpinPkgs; [
    libserialport # TODO: Attempting to use this from nixpkgs but might need to repackage.
    cargs
    libframeutil
    sockpp
  ];

  cmakeFlags = [
    "-DPLATFORM=${upstreamPlatform.os}"
    "-DARCH=${upstreamPlatform.arch}"
    "-DBUILD_SHARED=ON"
    "-DBUILD_STATIC=OFF"
    "-DPOST_BUILD_COPY_EXT_LIBS=OFF"
    "-DCMAKE_BUILD_TYPE=${buildType}"
  ];

  meta = with lib; {
    description = "Library to drive the ZeDMD open-source DMD display";
    homepage = "https://github.com/ppuc/libzedmd";
    license = licenses.gpl3Only;
    platforms = upstreamPlatform.metaPlatforms;
  };
}
