{
  lib,
  upstreamPlatform,
  stdenv,
  pkgs,
  inputs,
  buildType ? "Release",
}:
stdenv.mkDerivation {
  name = "sockpp";

  src = inputs.sockpp;

  nativeBuildInputs = with pkgs; [
    cmake
  ];

  cmakeFlags = [
    "-DCMAKE_BUILD_TYPE=${buildType}"
  ];

  meta = with lib; {
    description = "Simple, modern, C++ socket library wrapping BSD sockets and related APIs";
    homepage = "https://github.com/fpagliughi/sockpp";
    license = licenses.bsd3;
    platforms = upstreamPlatform.metaPlatforms;
  };
}
