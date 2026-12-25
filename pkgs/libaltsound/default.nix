{
  lib,
  upstreamPlatform,
  stdenv,
  pkgs,
  inputs,
  buildType ? "Release",
}:
stdenv.mkDerivation {
  name = "libaltsound";

  src = inputs.libaltsound;

  nativeBuildInputs = with pkgs; [
    cmake
  ];

  #buildInputs = with pkgs; [
  #  zlib
  #];

  cmakeFlags = [
    "-DPLATFORM=${upstreamPlatform.os}"
    "-DARCH=${upstreamPlatform.arch}"
    "-DBUILD_STATIC=OFF"
    "-DCMAKE_BUILD_TYPE=${buildType}"
  ];

  meta = with lib; {
    description = "Library for alternate sound playback in pinball emulators (used by vpinball)";
    homepage = "https://github.com/vpinball/libaltsound";
    license = licenses.bsd3;
    platforms = upstreamPlatform.metaPlatforms;
  };
}
