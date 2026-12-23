# 06: Pinball and DMD stack builds on Darwin

**What to build:** pinmame and its data, libwinevbs, libaltsound, libzedmd, libframeutil, libdmdutil, libserum, libpupdmd, libvni, libftdi and libdof build on Darwin using the USB/HID and serial libraries from the earlier tickets, with Darwin backends instead of udev. Prebuilt Darwin binaries from upstream's source trees are not used.

**Blocked by:** 03, 04

**Status:** ready-for-agent

- [ ] Each listed package builds on aarch64-darwin in CI
- [x] No systemd/libudev dependency remains on Darwin
- [x] Shared libraries use the Darwin suffix and install names
- [x] Linux derivation paths are unchanged

## Comments

- The ten CMake-driven recipes (pinmame, libwinevbs, libaltsound, libzedmd, libdmdutil, libserum, libpupdmd, libvni, libftdi, libdof) now take `-DPLATFORM=${upstreamPlatform.os} -DARCH=${upstreamPlatform.arch}` instead of hard-coded `linux`/`x64`. All are "vpinball-style" libraries: their CMake sets `CMAKE_OSX_ARCHITECTURES=arm64` internally for `PLATFORM=macos` (pinmame also sets `CMAKE_OSX_DEPLOYMENT_TARGET=14.0` there; the others pick up the same target from nixpkgs stdenv's `MACOSX_DEPLOYMENT_TARGET`, which the locked nixpkgs pins to 14.0), and upstream's macos-arm64 scripts pass no OSX flags to any of them except libftdi, below. `pinmame-data` and `libframeutil` are platform-neutral (data fetch, header-only) and unchanged; `cargs` and `sockpp` are platform-neutral CMake builds and unchanged.
- libdmdutil: upstream's macOS build configures with `-DENABLE_SERUM=OFF -DENABLE_VNI=OFF -DENABLE_PUP=OFF` (the vpinball plugins link those libraries directly on macOS), so libserum/libpupdmd/libvni became Linux-only buildInputs and the flags are appended on Darwin only. The Linux buildInputs order is preserved exactly.
- libwinevbs: two Darwin-only changes. (1) `-DCMAKE_C_FLAGS=-Wno-format-security` is now Linux-only (a GCC diagnostic; upstream's macOS build does not pass it). (2) Apple's `<locale.h>` does not declare `locale_t`/`uselocale`/`newlocale` — they live in `<xlocale.h>` — but windef.h's `__LIBWINEVBS__` shim assumes the glibc layout, so a Darwin-only `postPatch` adds `#ifdef __APPLE__` / `#include <xlocale.h>` / `#endif` around its `<locale.h>` include. The patched header is installed, so consumers (the vpinball app, ticket 07) get the fix too. The postPatch attribute is absent on Linux (via `// lib.optionalAttrs`), keeping its derivation byte-identical.
- libftdi: upstream's macOS script passes `-DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET=14.0` to it (its CMake sets neither internally), so it now appends `upstreamPlatform.cmakeOsxFlags`. **Deviation:** upstream also passes `-DCMAKE_INSTALL_NAME_DIR=@rpath` and `-DCMAKE_INSTALL_RPATH=@loader_path` for its flat third-party layout; the nix build keeps the hook's default install-name dir (store-absolute install names) instead. Upstream's extra `cmake_policy(SET CMP0042 NEW)` sed line is redundant once `cmake_minimum_required(VERSION 3.10)` is set, which the existing preConfigure sed already does.
- libzedmd: upstream's macOS script also passes `-DCMAKE_C_VISIBILITY_PRESET=default -DCMAKE_CXX_VISIBILITY_PRESET=default` to libzedmd's CMake, but libzedmd's CMakeLists unconditionally `set()`s both to `hidden`, so those flags are no-ops upstream and were not added.
- libvni/libwinevbs install phases copy the platform's shared-library glob (`libvni*.dylib` / `libwinevbs*.dylib` on Darwin; the original Linux strings byte-identical).
- flake.nix: `darwinPinballStack` adds the stack — plus cargs/sockpp, closing the coverage gap noted in ticket 05 — to `checks.aarch64-darwin.deps-build`; the darwin-nixpkgs-deps.nix rule-3 note was updated to match.
- The USB/HID/serial libraries come from the scope's nixpkgs-based entries on both platforms (hidapi, libusb, libusbDof, libserialport, libserialportDof — ticket 04), so the stack uses them on Darwin with no new wiring. No prebuilt upstream Darwin binaries are used anywhere.
- **Artifacts checked on aarch64-darwin** (each built locally; these are the exact derivations the Darwin `vpinball` deriver depends on):
  - All fourteen harness outputs build. Every dylib is Mach-O arm64 with `minos 14.0, sdk 14.4`.
  - libdof: `libdof.dylib` links libserialport, libhidapi, libftdi1, libusb-1.0, libc++, libSystem — no udev/systemd references, and its Darwin derivation has no systemd buildInput.
  - libdmdutil: `libdmdutil.dylib` links libcargs, libzedmd, libserialport, libsockpp, libusb-1.0 — and no serum/vni/pupdmd, matching upstream's macOS configuration.
  - libwinevbs: `libwinevbs.dylib` (install name `@rpath/libwinevbs.0.dylib`); the installed `windef.h` carries the xlocale.h fix.
  - pinmame: `libpinmame.dylib` plus `include/pinmame/{libpinmame.h,PinMAMEPlugin.h}`, the layout upstream stages; pinmame-data ships memmaps/gamedefs.
  - Install names are store-absolute or `@rpath/...`; resolving `@rpath` at runtime is the main package's rpath work (tickets 07/08).
- Linux is unchanged: all fourteen Linux derivations' drvPaths are byte-identical to the branch base, and the official guard (`scripts/check-linux-derivations.sh ticket/05-graphics-stack`) passes.
- **CI caveat (first box left open):** the macOS job builds the full `.#vpinball`, which ticket 07 still has to make build, so CI has not built these yet; `checks.aarch64-darwin.deps-build` is the narrower CI-visible target in the meantime.
- Note: a stale cached libpupdmd darwin build from the Linux branch existed in the store from earlier experiments (it "built" with `$ORIGIN` rpaths, meaningless on macOS); the macos-branch build replaces it.
