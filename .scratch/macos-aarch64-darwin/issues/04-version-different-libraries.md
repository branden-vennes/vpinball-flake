# 04: Version-different libraries use the nixpkgs recipe with the pinned source

**What to build:** SDL3 (deliberately pinned), opusfile, libspatialaudio, libserialport (both pins), libusb for libdof, cargs and sockpp build on Darwin by taking the nixpkgs recipe and overriding its source to upstream's pin. Where nixpkgs has no recipe (sockpp and cargs were not found), they are handwritten for Darwin instead. Each deviation from the pin is recorded.

**Blocked by:** 02

**Status:** ready-for-agent

- [ ] Each library builds on aarch64-darwin in CI at upstream's pinned commit
- [x] Libraries without a nixpkgs recipe have a Darwin recipe
- [x] Static/shared form and layout match what vpinball and its dependants expect
- [x] Linux derivation paths are unchanged

## Comments

- `darwin-nixpkgs-deps.nix` now covers both ADR 0001 sourcing rules; `flake.nix` passes `inputs = allInputs` into it and still merges it over the scope on Darwin only. Linux keeps the SHA-pinned recipes.
- **Review follow-ups:** ADR 0001 gained a consequence line for the `sdl3-image`/`sdl3-ttf` input override; `darwin-nixpkgs-deps.nix` records that everything in it is built Release-only (buildType is not threaded into the nixpkgs recipes, so `vpinball-debug` links Release copies of these libraries; ticket 07 attempts Debug and records its status) and asserts the filtered opusfile patch list has one entry.
- Pins checked against the locked nixpkgs (`a349d4b`); all are version-different, so each uses the nixpkgs recipe with the source overridden (rule 2) except the two with no nixpkgs recipe (rule 3):
  - SDL3: pin `4efb4a0` is 3.4.22, nixpkgs 3.4.20.
  - opusfile: pin `6dfd29e` is a post-0.12 snapshot (2026-03-28), nixpkgs 0.12.
  - libspatialaudio: pin `d149ed9` is 0.4.1, nixpkgs 0.3.0.
  - libserialport: both pins (libzedmd and libdof) are the same commit `21b3dfe`, a post-0.1.2 commit whose version macros still say 0.1.2; nixpkgs 0.1.2 release. Both pins are read separately (`inputs.libserialport` and `inputs.libserialportDof`) so a future divergence builds a separate instance; today they are identical and the two scope names resolve to one derivation.
  - libusb for libdof/libftdi: pin `15a7ebb` is 1.0.29; nixpkgs 1.0.30 (which stays the exact-match `libusb` for libdmdutil from ticket 03).
  - cargs (`0698c3f`, 1.1.0) and sockpp (`e6c4688`, 1.0.0) have no nixpkgs recipe; the handwritten `pkgs/cargs` and `pkgs/sockpp` recipes build on Darwin unchanged.
- **Deviations (recorded):**
  - **SDL3**: nixpkgs recipe with `src`/`version` overridden. The flags follow upstream's macOS build where nixpkgs differs: `x11Support = false` (upstream does not enable X11), `SDL_OPENGLES=OFF`, `SDL_TESTS=OFF` and `SDL_INSTALL_TESTS=OFF`; with SDL's test suite not built, nixpkgs' `installedTests` output and the `postInstall` that fills it are dropped. `SDL_TEST_LIBRARY` stays ON (a deviation from upstream, which sets it OFF) because the nixpkgs SDL3_image and SDL3_ttf recipes link `SDL3::SDL3_test` in their own test suites. `doCheck = false` also skips running the test suite: 3.4.22's `platform_testGetPowerInfo` failed and `testautomation-no-simd` timed out on Darwin (421 s). `meta.changelog` is dropped because nixpkgs builds it from `src.tag`, which the pinned store path lacks.
  - **sdl3-image / sdl3-ttf**: exact-version matches from ticket 03, but nixpkgs builds them against nixpkgs SDL3 3.4.20. Their `sdl3` input is overridden to the pinned SDL3, so the closure has one SDL3; `otool -L` confirms both link `/nix/store/...-sdl3-3.4.22-lib/lib/libSDL3.0.dylib` (current version 401.22.0).
  - **opusfile**: nixpkgs autotools recipe with `src`/`version` overridden. Added `autoreconfHook` because the pinned git archive has no `./configure`. Static only (`--disable-shared --enable-static`, `dontDisableStatic`), with HTTP/doc disabled, like the Linux recipe and upstream's macOS build. Only the `include-multistream.patch` is kept; the CVE-2022-47021 fix is already in the pinned snapshot. The static archive has no OpenSSL references.
  - **libspatialaudio**: nixpkgs recipe's `postPatch` (CMake-4 fix) cleared because 0.4.1 already requires CMake 3.23. Static (`BUILD_SHARED_LIBS=OFF`), testing off, PIC. Added `-DCMAKE_INSTALL_LIBDIR=lib` because the pinned pc template joins `${prefix}` with `@CMAKE_INSTALL_LIBDIR@` and nixpkgs' cmake hook passes an absolute libdir, which produced a doubled path. Its pc still carries upstream 0.4.1's `-LMYSOFA_LIBRARY_DIRS-NOTFOUND` placeholder (same as the Linux recipe); nothing consumes the pc file.
  - **libserialport**: nixpkgs recipe with `src` overridden and `autoreconfHook` added (pinned git archive has no `./configure`).
  - **libusbDof**: nixpkgs `libusb1` recipe with `src`/`version` overridden to 1.0.29 and `withDocs = false` (no consumer uses the docs).
- **Artifacts checked on aarch64-darwin** (each of these derivations was built locally):
  - SDL3: `lib` output `lib/libSDL3.0.dylib`, `libSDL3.dylib`, and `libSDL3_test.a` (the test support library SDL3_image/SDL3_ttf link); `dev` output `include/SDL3` and `lib/cmake/SDL3`; no X11/Wayland/Vulkan store references remain, the GLES2 renderer and its strings are gone (only SDL's stub EGL symbols remain), and there is no `installedTests` output.
  - opusfile: out `lib/libopusfile.a`, `dev` `include/opus/opusfile.h`.
  - libspatialaudio: out `lib/libspatialaudio.a` and `include/spatialaudio` (including generated `SpatialaudioConfig.h`, SOFA support enabled).
  - libserialport: out `lib/libserialport.0.dylib`, `libserialport.dylib`, `include/libserialport.h`.
  - libusbDof: out `lib/libusb-1.0.dylib`, `dev` `include/libusb-1.0/libusb.h`; libdof and libftdi derivers point at it (libftdi's flags use the `dev` include and `lib/libusb-1.0.dylib`).
  - cargs: out `include/cargs.h`, `lib/libcargs.dylib`; sockpp: out `include/sockpp/*` and `lib/libsockpp*.dylib`.
- `pkgs/vpinball/default.nix` stages opusfile/libspatialaudio through `lib.getStatic`/`lib.getDev`; `pkgs/libftdi/default.nix` reads libusbDof's `dev`/`out` outputs and uses `upstreamPlatform.libSuffix` instead of hard-coded `.so`.
- Linux is unchanged: `packages.x86_64-linux.vpinball` is still `/nix/store/bqxl60r3v1qk5i2ks0jnz1ias640n2mf-vpinball-unstable-5d29c2.drv`, the Linux guard passes, and `nix flake check --no-build --all-systems` passes.
- **CI caveat (first box left open):** the macOS job still fails at `bgfx` (ticket 05), so CI has not built these libraries yet. All derivations listed above were built locally on aarch64-darwin as the exact derivations the Darwin `vpinball` deriver depends on; once ticket 05 lands the macOS job can go green.
- libdmdutil, libdof and libzedmd still pass `-DPLATFORM=linux -DARCH=x64` and libftdi's own Darwin build is not attempted here; ticket 06 owns those.
