# 08: Application bundle and bin/VPinballX

**What to build:** The package installs upstream's `.app` bundle (Info.plist, icon, resources) as its main output and exposes `bin/VPinballX` pointing at the executable inside it, so `nix run` works and the bundle can be copied to Applications. Dynamic libraries are found from the Nix store location without `DYLD_*` variables.

**Blocked by:** 07

**Status:** ready-for-agent

- [x] The build output contains a valid bundle and `bin/VPinballX`
- [x] `nix run` starts the application on a Mac without extra environment variables
- [x] No unresolved library paths remain (checked on the built executable and libraries)
- [x] Linux derivation paths are unchanged

## Comments

- `pkgs/vpinball/default.nix` only. The Darwin `installPhase` now installs the whole CMake-assembled `VPinballX_BGFX.app` as the main output and writes `bin/VPinballX`; store rpaths are added to the link lines via a Darwin-only `postPatch`. `buildInputs` and the base `cmakeFlags` were lifted into `let` bindings so the rpath directories derive from the same list; the evaluated Linux values are unchanged (`packages.x86_64-linux.vpinball` stays `vvnpy0sbpm0…`, `-debug` stays `86fspcbmrq8…`, and `scripts/check-linux-derivations.sh ticket/07-vpinball-compiles` passes).
- **bin/VPinballX is an exec wrapper, not a symlink (recorded deviation):** the ticket's "pointing at the executable inside it" was first implemented as a plain symlink and the launch test segfaulted. `NSBundle` identifies the main bundle from the path the process was exec'd with; a symlinked path (`$out/bin/VPinballX`) has no `.app/Contents/MacOS` component, so `SDL_GetBasePath` (→ `FileLocator::m_appPath`) fell back to `bin/`, losing `Contents/Resources` assets and `Contents/PlugIns`, and the renderer crashed on a missing texture (`assets/BallEnv.exr`). The wrapper `exec`s the real bundle path, which restores bundle detection; deviating this way was cheaper than patching upstream sources (out of scope per spec).
- **Resource/plugin layout works as upstream intends:** SDL3's `SDL_SYS_GetBasePath` returns `[NSBundle mainBundle].resourcePath` for bundled apps, so `FileLocator` resolves `assets|scripts|docs` under `Contents/Resources` and (via its `TARGET_OS_OSX` branch) plugins at `m_appPath/../PlugIns` = `Contents/PlugIns`. Confirmed at runtime: `Application path: …/VPinballX_BGFX.app/Contents/Resources/`, and plugins dlopen from `Contents/PlugIns/*/plugin-*.dylib`.
- **Library resolution decision (recorded):** the executable and every plugin dylib are linked with store rpaths for all 26 `buildInputs` library directories (`CMAKE_EXE_LINKER_FLAGS`/`CMAKE_MODULE_LINKER_FLAGS`). Chosen over (a) staging dylib copies into `Contents/Frameworks` upstream-style, which contradicts the flake's `POST_BUILD_COPY_EXT_LIBS=OFF` architecture, and (b) post-link `install_name_tool`, which was verified to survive the linker's ad-hoc signature but keeps the artifact unmutated after link if avoided. Gotcha recorded in the build skill: cmakeFlags list elements must not contain spaces (Nix exports list attributes as a space-joined string and the cmake hook re-splits them), hence `cmakeFlagsArray` in `postPatch`.
- **Verification (this Mac, aarch64-darwin):**
  - Release `.#vpinball` (output `yp1k271g`): bundle with `Contents/{MacOS,Resources,PlugIns,Frameworks,Info.plist}`; `plutil -lint` OK; `CFBundleExecutable/Identifier/IconFile` resolve (`org.vpinball.VPinballX_BGFX`, `VPinballX.icns`); 17 plugins with `plugin.cfg` (+ PinMAME `memmaps`/`gamedefs`) in `Contents/PlugIns`.
  - `otool` sweep of all 19 bundle Mach-Os: exe carries 27 `LC_RPATH` (26 store dirs + upstream's `@executable_path/../Frameworks`), plugins 29 each (26 + their `@loader_path` set); 4 `@rpath` deps total (exe: `libfreeimage.3.19.0`, `libwinevbs.0`, `libbgfx`; `plugin-vni`: 1) and every one resolves against an embedded rpath; zero unresolved, no stray `@…` deps.
  - Signatures: binaries are `adhoc, linker-signed` and `codesign -v` passes on the stripped outputs.
  - `nix run .#vpinball` with no `DYLD_*`: window created on the built-in display, BGFX on Metal (Vulkan requested by config, unavailable, falls back — upstream behavior), audio via coreaudio, plugins loaded from the bundle (B2S, PinMAME, WMP, AltSound, PUP, Nixie, …; others "found but disabled", the stock preference state), frontend theme loaded, graceful exit through the SIGINT handler. The only startup errors were OpenXR "no runtime" messages, expected on a machine without an XR runtime (spec: best-effort).
  - Bundle copy test: `cp -R` of the bundle to `/tmp` launches and resolves everything relative to the copy (`Application path: /tmp/…/Contents/Resources/`), covering "can be copied to Applications".
  - Debug `.#vpinball-debug` (output `xdahdicg`): builds (11m42s) and installs the same bundle + wrapper layout with the same rpath counts. Ticket 04's caveat still holds: nixpkgs-sourced deps stay Release.
- Checks: `nix flake check --no-build --all-systems` passes; `checks.aarch64-darwin.deps-build` passes with the unchanged drv `3m7pi6b3`; Linux guard passes after the commit.
- Not covered here (later tickets): table loading/play acceptance is ticket 11; `vpinfe` and the tools are 09/10. The `result`-style bundle output dir is intentionally the whole `.app` at the store root so it can be copied out as-is.
