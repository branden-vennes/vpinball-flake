{
  lib,
  upstreamPlatform,
  stdenv,
  pkgs,
  vpinPkgs,
  inputs,
  buildType ? "Release",
}:
let
  sharedLibs =
    if upstreamPlatform.isDarwin
    then upstreamPlatform.sharedLibGlob "libvni"
    else "libvni.{so,so.*}";
in
stdenv.mkDerivation {
  name = "libvni";

  src = inputs.libvni;

  nativeBuildInputs = (with pkgs; [
    cmake
  ])
  ++ (with vpinPkgs; [
    libframeutil
  ]);

  cmakeFlags = [
    "-DPLATFORM=${upstreamPlatform.os}"
    "-DARCH=${upstreamPlatform.arch}"
    "-DBUILD_STATIC=OFF"
    "-DBUILD_SHARED=ON"
    "-DCMAKE_BUILD_TYPE=${buildType}"
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib
    mkdir -p $out/include
    cp ../src/vni.h $out/include
    cp ${sharedLibs} $out/lib

    runHook postInstall
  '';

  meta = with lib; {
    description = "Library for handling Virtual Pinball Nine (VNI) colorization files for DMDs";
    homepage = "https://github.com/PPUC/libvni";
    license = licenses.gpl2Only;
    platforms = upstreamPlatform.metaPlatforms;
  };

}
