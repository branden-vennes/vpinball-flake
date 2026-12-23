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
  name = "libdmdutil";

  src = inputs.libdmdutil;

  nativeBuildInputs = with pkgs; [
    cmake
  ];

  buildInputs = (with pkgs; [
    zlib
  ])
  ++ (with vpinPkgs; [
    libframeutil
    libzedmd
  ])
  # The upstream macos libdmdutil dependency is configured without serum, vni, or pip colorization.
  # Only linux needs these as inputs.
  ++ lib.optionals upstreamPlatform.isLinux (with vpinPkgs; [
    libserum
    libvni
    libpupdmd
  ])
  ++ (with vpinPkgs; [
    libserialport
    sockpp
    cargs
    libusb
  ]);

  cmakeFlags = [
    "-DPLATFORM=${upstreamPlatform.os}"
    "-DARCH=${upstreamPlatform.arch}"
    "-DBUILD_STATIC=OFF"
    "-DPOST_BUILD_COPY_EXT_LIBS=OFF"
    "-DCMAKE_BUILD_TYPE=${buildType}"
  ]
  # Upstream's macOS build turns these backends off; the libraries still
  # build standalone and the app links them directly on macOS.
  ++ lib.optionals upstreamPlatform.isDarwin [
    "-DENABLE_SERUM=OFF"
    "-DENABLE_VNI=OFF"
    "-DENABLE_PUP=OFF"
  ];

  meta = with lib; {
    description = "Cross-platform library for performing DMD tasks used by vpinball";
    homepage = "https://github.com/vpinball/libdmdutil";
    license = licenses.gpl3Plus;
    platforms = upstreamPlatform.metaPlatforms;
  };

}
