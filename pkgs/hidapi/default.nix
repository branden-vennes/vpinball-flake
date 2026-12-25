{
  lib,
  upstreamPlatform,
  stdenv,
  pkgs,
  inputs,
  buildType ? "Release"
}:
stdenv.mkDerivation {
  name = "hidapi";

  src = inputs.hidapi;

  nativeBuildInputs = with pkgs; [
    pkg-config
    cmake
  ];

  # udev (from systemd) is only an input on Linux.
  buildInputs = lib.optionals upstreamPlatform.isLinux [
    pkgs.systemd
  ];

  cmakeFlags = [
    "-DHIDAPI_WITH_LIBUSB=OFF"
    "-DCMAKE_BUILD_TYPE=${buildType}"
  ];

  meta = with lib; {
    description = "Cross-platform library for USB and Bluetooth HID-class device access";
    homepage = "https://github.com/libusb/hidapi";
    license = licenses.bsd3;
    platforms = upstreamPlatform.metaPlatforms;
  };

}
