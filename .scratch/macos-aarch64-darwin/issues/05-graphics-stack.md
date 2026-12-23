# 05: Graphics stack builds on Darwin

**What to build:** freeimage, bgfx (shared, with the vpinball-patched bgfx) and the shaderc host tool build on Darwin without X11, Wayland or GL inputs, with the architecture and deployment-target settings upstream uses. The shaderc tool is available for the main build to compile shaders.

**Blocked by:** 02

**Status:** ready-for-agent

- [ ] freeimage, bgfx and shaderc build on aarch64-darwin in CI
- [x] No Linux-only inputs are required on Darwin
- [x] The shaderc tool and bgfx libraries are exposed in the form the main package stages
- [x] Linux derivation paths are unchanged

## Comments

- `pkgs/freeimage` and `pkgs/bgfx` now take their platform settings from `upstreamPlatform` instead of hard-coded Linux values. freeimage passes `-DPLATFORM=${os} -DARCH=${arch}` (macos/arm64 on Darwin, exactly what upstream's macos-arm64 script passes; freeimage's own CMake then sets `CMAKE_OSX_ARCHITECTURES=arm64` and `CMAKE_OSX_DEPLOYMENT_TARGET=14.0` internally, which is what upstream relies on) and installs the platform's shared-library glob (`libfreeimage*.dylib` on Darwin, the original brace pattern on Linux). bgfx appends `upstreamPlatform.cmakeOsxFlags` and installs `libbgfx.${libSuffix}`.
- `platform.nix` gained `isDarwin` and `cmakeOsxFlags`: the `-DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET=14.0` pair upstream's macos-arm64 scripts pass to the bgfx, SDL and OpenXR builds; empty on Linux. Ticket 06's libraries can reuse it.
- `pkgs/bgfx-shaderc` needed no change: its X11/Wayland/GL inputs were already Linux-only, and shaderc is a host tool that upstream configures without OSX flags. Its aarch64-darwin derivation is unchanged (the store already held its output).
- `flake.nix`'s `checks.aarch64-darwin.deps-build` now also builds the handwritten graphics trio (ADR 0001 rule 3 keeps these recipes handwritten on both platforms), so `nix build .#checks.aarch64-darwin.deps-build` covers them without the full `vpinball` tree.
- **Artifacts checked on aarch64-darwin** (each built locally; these are the exact derivations the Darwin `vpinball` deriver depends on — freeimage `8cp0wv4`, bgfx `ylf9lb2`, shaderc `qfvdyqh6`):
  - freeimage: `lib/libfreeimage.dylib` and `lib/libfreeimage.3.19.0.dylib` (Mach-O arm64; install name `@rpath/libfreeimage.3.19.0.dylib`; links only `libc++.1.dylib` and `libSystem.B.dylib`, no X11/Linux references), `include/FreeImage.h`. The ARM NEON JPEG SIMD sources compiled; only upstream warnings (LibJXR dangling-else).
  - bgfx: `lib/libbgfx.dylib` (Mach-O arm64; install name `@rpath/libbgfx.dylib`; `LC_BUILD_VERSION minos 14.0, sdk 14.4`, so the deployment target took effect; links Cocoa, Metal, QuartzCore, IOKit, CoreFoundation, VideoToolbox, CoreMedia, CoreVideo and Foundation), `lib/libbimg_encode.a`, `include/{bgfx,bimg,bx}`.
  - bgfx-shaderc: `bin/shaderc` (Mach-O arm64) runs on the host and reports `version 1.19.175`.
- `buildInputs` of all three Darwin derivations are empty: no X11, Wayland or GL inputs on Darwin.
- Linux is unchanged: `packages.x86_64-linux` and `devShells.x86_64-linux` derivation paths are identical to the branch base, `checks.x86_64-linux.deps-build` is unchanged, and the Linux freeimage/bgfx/bgfx-shaderc derivation envs (cmakeFlags, installPhase) are byte-identical.
- **CI caveat (first box left open):** the macOS job builds the full `.#vpinball`, which still stops at the not-yet-ported ticket 06 libraries, so CI has not built these yet. They were built locally on aarch64-darwin as the exact derivations the Darwin `vpinball` deriver depends on; `checks.aarch64-darwin.deps-build` is the narrower CI-visible target in the meantime, and the macOS job covers the trio once tickets 06/07 land.
- Install names are `@rpath/...`; resolving them at runtime is the main package's rpath work (tickets 07/08).
