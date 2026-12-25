{
  lib,
  upstreamPlatform,
  stdenv,
  pkgs,
  inputs,
  buildType ? "Release",
}:
stdenv.mkDerivation {
  name = "libpupdmd";

  src = inputs.libpupdmd;

  nativeBuildInputs = with pkgs; [
    cmake
  ];

  cmakeFlags = [
    "-DPLATFORM=${upstreamPlatform.os}"
    "-DARCH=${upstreamPlatform.arch}"
    "-DBUILD_STATIC=OFF"
    "-DBUILD_SHARED=ON"
    "-DCMAKE_BUILD_TYPE=${buildType}"
  ];

  meta = with lib; {
    description = "Library for detecting PUP (Pinup Player) DMD triggers for pinball emulation";
    homepage = "https://github.com/ppuc/libpupdmd";
    license = licenses.gpl3Only;
    platforms = upstreamPlatform.metaPlatforms;
  };
}
