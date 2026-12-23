# 03: Exact-match libraries come from nixpkgs on Darwin

**What to build:** zlib, libogg, libopus, libmysofa, OpenXR, SDL3_image, SDL3_ttf, libusb (libdmdutil's pin) and hidapi are provided on Darwin by the unmodified nixpkgs package, because their versions equal upstream's pins (ADR 0001). Each is checked for the static libraries, headers and layout vpinball links against. If a package cannot provide that layout, the deviation is recorded and the next rule in the ADR is applied.

**Blocked by:** 02

**Status:** ready-for-agent

- [ ] Each listed library resolves to the nixpkgs package on aarch64-darwin and builds in CI
- [x] The artifacts vpinball links against (static libs, headers, loader) are available in the expected form
- [x] Any fallback to an override or handwritten recipe is recorded with the reason
- [x] Linux derivation paths are unchanged

## Comments

- The exact-match list is `darwin-nixpkgs-deps.nix`, imported in the **Dependency scope** (`vpinPkgs` in `flake.nix`) and merged over the scope on Darwin only (`// lib.optionalAttrs isDarwin darwinDeps`), shadowing the pinned recipes by attribute name, so every consumer (`vpinball`, `libdmdutil`, `libdof`, ...) picks them up without per-package conditionals. Linux keeps the SHA-pinned recipes in `pkgs/` untouched.
- Pins verified against the locked nixpkgs (`a349d4b`): zlib 1.4, libogg 1.3.6, libopus 1.6.1 (pin equals the `v1.6.1` tag), libmysofa 1.3.5 (pin equals `v1.3.5`), OpenXR `release-1.1.65`, SDL3_image 3.4.10, SDL3_ttf 3.2.2, libusb 1.0.30 (libdmdutil's pin; libdof uses its own older pin and stays custom for ticket 04), hidapi 0.15.0. All match the nixpkgs versions exactly.
- **Deviations (overrides, recorded):**
  - **libogg**: nixpkgs builds it shared-only on Darwin (`BUILD_SHARED_LIBS=ON`) but vpinball links `libogg.a`. Kept nixpkgs' source and recipe via `overrideAttrs`: static, PIC, docs/tests off, and the now-empty `doc` output dropped.
  - **libopus**: same problem with its meson recipe; `overrideAttrs` adds `-Ddefault_library=static`. Source and recipe are nixpkgs'.
  - For both, the next ADR rule (override the source to the pin) is unnecessary because nixpkgs' source is the pinned release (libopus' source path is identical to the pin); the layout gap is closed by changing the build flags of the nixpkgs recipe instead, and recorded here as the deviation.
  - No other overrides: zlib, libmysofa, openxr-loader, sdl3-image, sdl3-ttf, libusb1 and hidapi are plain nixpkgs packages.
- **Artifacts checked on aarch64-darwin** (real builds of each derivation, matched against the `vpinball` deriver's inputs):
  - zlib: `static` output `lib/libz.a`, `dev` headers `zlib.h`/`zconf.h`.
  - libogg: out `lib/libogg.a`, `dev` `include/ogg/*.h`.
  - libopus: out `lib/libopus.a`, `dev` `include/opus/*.h`.
  - libmysofa: out `lib/libmysofa.a`, `dev` `include/mysofa.h` and `mysofa_export.h` (its recipe also builds a dylib, harmless).
  - openxr-loader: out `lib/libopenxr_loader.dylib` (nixpkgs already builds the dynamic loader, so no `DYNAMIC_LOADER=ON` override needed), `dev` `include/openxr/*.h`. Matches the staging glob `libopenxr_loader*.dylib`.
  - sdl3-image: `lib` output `lib/libSDL3_image*.dylib`, `dev` headers and CMake config; sdl3-ttf: out holds both dylib and headers. Both are consumed via `buildInputs`, and nixpkgs' `dev` propagation wires the `lib` output for linking.
  - libusb1: out `lib/libusb-1.0.dylib`, `dev` `include/libusb-1.0/libusb.h`; libdmdutil's Darwin deriver now points at `libusb-1.0.30.drv`. libdof's `libusb` stays the custom `libusbDof` (ticket 04).
  - hidapi: out `lib/libhidapi*.dylib` and `include/hidapi/*.h`; libdof's Darwin deriver points at nixpkgs `hidapi-0.15.0.drv`.
- `pkgs/vpinball/default.nix` now uses `lib.getStatic`, `lib.getDev` and `lib.getLib` when staging those libraries, so nixpkgs' split outputs resolve on Darwin and the single-output Linux recipes resolve to themselves. The staging script for Linux is byte-identical: `packages.x86_64-linux` and `devShells.x86_64-linux` derivation paths are unchanged (`vpinball` is `/nix/store/bqxl60r3v1qk5i2ks0jnz1ias640n2mf-vpinball-unstable-5d29c2.drv` before and after), and `nix flake check --no-build --all-systems` passes.
- **CI caveat (first box left open):** the macOS job still fails at `bgfx` (ticket 05), so CI has not yet built these libraries and the first box stays unchecked. All nine derivations were built locally on aarch64-darwin (the same derivations the Darwin `vpinball` drv depends on, with the same store paths); once ticket 05 lands they will build inline in the macOS job and the box can be ticked.
- The `vpinball-build` skill docs were updated with a short note on Darwin dependency sourcing.
- **Risk for ticket 04/07:** nixpkgs' `sdl3-image` and `sdl3-ttf` link nixpkgs `sdl3` 3.4.20 (`libSDL3.0.dylib`), while the pinned SDL3 built in ticket 04 is 3.4.22. That puts two dylibs with the same install name in the closure. Ticket 04 should decide whether to override these two to use the pinned SDL3 or record the mismatch.
