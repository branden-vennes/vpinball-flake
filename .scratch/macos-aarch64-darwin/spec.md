# Spec: macOS (aarch64-darwin) support

Status: ready-for-agent

## Problem Statement

The flake builds Visual Pinball (VPinballX) from source only for `x86_64-linux`. A user on an Apple Silicon Mac cannot `nix build` or `nix run` it, even though upstream vpinball ships a `macos-arm64` platform whose build script this flake is a Nix port of. Every package declares itself Linux-only, hard-codes Linux library names and flags, and pulls in X11, Wayland, ALSA/pipewire and udev dependencies that do not exist on Darwin.

## Solution

`aarch64-darwin` becomes a supported system. On a Mac, `nix build .#vpinball` produces a working VPinballX built from the same SHA-pinned dependency tree as on Linux, following upstream's `macos-arm64` platform script (same pinned versions, same staging layout, same flags). Linux behaviour is unchanged. Maintenance scripts keep working and understand both platforms.

## User Stories

1. As a Mac user, I want to run `nix build .#vpinball` on Apple Silicon, so that I can play Visual Pinball without hand-building its dependency tree.
2. As a Mac user, I want `nix run` to launch VPinballX, so that I can try it without installing anything.
3. As a Mac user, I want every dependency to match upstream's pinned version, or a recorded exception, so that behaviour matches upstream's tested configuration.
4. As a Mac user, I want a Debug build (`vpinball-debug`) as well as Release, so that I can diagnose crashes.
5. As a Mac user, I want the built application to find all its dynamic libraries without setting `DYLD_*` variables, so that it launches from the Nix store or a copied bundle.
6. As a Mac user, I want the rendering to use the Metal-backed BGFX path upstream uses on macOS, so that performance and compatibility match upstream.
7. As a Mac user, I want PinMAME, DMD (dmdutil, zedmd, serum, pupdmd, vni), AltSound and DOF to be available, so that ROM-based tables behave as on Linux.
8. As a Mac user, I want USB/HID device support (libusb, hidapi, libftdi, libserialport) to build on Darwin, so that DOF output hardware and ZeDMD work.
9. As a Mac user, I want the pinned OpenXR loader to be built, so that the XR code path links as upstream expects.
10. As a Mac user, I want the application bundle layout upstream defines (Info.plist, icon, Resources) preserved or deliberately documented, so that the result behaves like an upstream macOS build.
11. As a Mac user, I want `vpinfe` to work on macOS, so that I can use the frontend, or a clear note that it is not yet supported.
12. As a Mac user, I want `vpxtool` and `vpx-editor` to build on Darwin or be explicitly marked unsupported there, so that `nix flake show` and `nix flake check` do not fail.
13. As a Linux user, I want my existing `x86_64-linux` packages to be byte-for-byte unaffected in behaviour, so that adding macOS does not regress my setup.
14. As a maintainer on Linux, I want to evaluate the aarch64-darwin outputs without a Mac, so that I can catch evaluation errors in review.
15. As a maintainer, I want the dev shell to work on Darwin, so that I can iterate on vpinball there.
16. As a maintainer, I want `check-external.sh` to compare upstream's macOS build variables as well as Linux, so that new upstream macOS dependencies are flagged.
17. As a maintainer, I want the bgfx-cmake update script to work from any host system, so that it does not assume x86_64-linux.
18. As a maintainer, I want each package's `meta.platforms` to be accurate, so that unsupported combinations fail with a clear message instead of a build error.
19. As a maintainer, I want Darwin-only and Linux-only inputs to be isolated per package, so that the diff stays reviewable and Linux builds do not change.
20. As a maintainer, I want a GitHub Actions workflow that builds the flake on an Apple Silicon macOS runner, so that every push to the macOS branch is checked on real Darwin without anyone owning a Mac.
21. As a maintainer, I want the workflow to use a binary cache, so that dependency builds are not repeated on every run.
22. As a contributor, I want the README to state the supported systems and how to build on a Mac, so that I know what to expect.
23. As a contributor, I want known gaps on macOS (untested features, unsupported tools) documented, so that I do not rediscover them.

## Implementation Decisions

- **Supported systems:** the flake's system list gains `aarch64-darwin` alongside `x86_64-linux`. Intel macOS (`macos-x64`) is not added.
- **Reference:** upstream's `macos-arm64` platform script, at the pinned vpinball revision, is the source of truth for flags and staging. The flake keeps its structure of one derivation per dependency, staged into the `third-party/` tree by the main package, with `macos-arm64` in the directory names.
- **Platform parameterisation:** packages that pass a platform and architecture to CMake select `macos`/`arm64` on Darwin and `linux`/`x64` on Linux, via a single shared notion of the target platform rather than per-package conditionals where possible. Library suffix (`so` vs `dylib`) is likewise derived from the platform, not hard-coded.
- **Compiler flags:** Linux-specific flags (SSSE3) are not applied on arm64. Darwin CMake builds set the arm64 architecture and a macOS deployment target of 14.0, matching upstream.
- **Linux-only inputs:** X11, Wayland, GL/GLU/libglvnd, pipewire, libdrm, libgbm, egl-wayland and systemd/libudev are only inputs on Linux. On Darwin, frameworks come from the nixpkgs Apple SDK where needed (AppKit and what the dependencies require).
- **SDL3 family:** the Linux-specific backend forcing (X11 on, Wayland off) is Linux-only; Darwin uses the upstream macOS configuration.
- **BGFX and shaderc:** built shared with the vpinball-patched bgfx on both platforms; on Darwin without X11/Wayland. The shaderc host tool is staged under the platform-specific tools directory.
- **USB/HID stack:** libusb, hidapi, libftdi and libserialport use their Darwin backends instead of udev. The duplicated "Dof" variants keep working.
- **Dependency sourcing on Darwin** (see ADR 0001): nixpkgs unmodified when its version equals upstream's pin; the nixpkgs recipe with the source overridden to the pin when the version differs or the pin is an unreleased snapshot; handwritten only when nixpkgs has no equivalent. Linux keeps its current recipes. Checked against the locked nixpkgs: exact matches are zlib, libogg, libopus, libmysofa, OpenXR, SDL3_image, SDL3_ttf, libusb (libdmdutil's pin) and hidapi. To override: SDL3 (pin 3.4.22, nixpkgs 3.4.20, deliberately pinned), opusfile, libspatialaudio, libserialport, libusb (libdof's older pin) and cargs. sockpp and cargs were not found in nixpkgs, so they are probably handwritten. Forks and vpinball-specific builds stay handwritten. Equal versions still need checking for the static libraries and layout vpinball links against.
- **FFmpeg:** the Linux build uses nixpkgs ffmpeg; Darwin uses it too, and the pinned FFmpeg plus x264 from upstream's script is built only if nixpkgs ffmpeg fails to link or run.
- **No vendored binaries:** upstream's prebuilt Darwin libraries inside the libdmdutil and libdof trees are never vendored; everything is built in Nix.
- **Output layout:** the package installs the `.app` bundle upstream defines (as its main output) and also exposes `bin/VPinballX` pointing at the executable inside it, so `nix run` works and the bundle can be copied to Applications. Dynamic library lookup (rpath / install names) must work from the Nix store location.
- **Frontend and tools:** `vpinfe` gets Darwin-appropriate wrapping (no `LD_LIBRARY_PATH`/X11; Chromium handling to be decided). `vpx-editor` needs the Darwin Electron build and hash, or an explicit unsupported marker. `vpxtool` only needs its platform declaration widened if it builds.
- **Dev shell:** the Linux-only debugger is replaced on Darwin with the platform's equivalent.
- **CI:** a GitHub Actions workflow on an `aarch64-darwin` runner installs Nix, evaluates the flake outputs and builds `vpinball` (Release only at first, no binary cache until real run times are known). It runs on pushes to the macOS branch and on manual dispatch. A Linux job compares the x86_64-linux derivation paths before and after each change as a hard regression guard. Actions must be enabled on the fork; job logs are read through the API where the proxy allows it, otherwise pasted by the owner.
- **Maintenance scripts:** the drift-check and bgfx-cmake update scripts stop hard-coding `x86_64-linux`, and the drift check also inspects the macOS platform script.
- **Meta:** every package's `meta.platforms` reflects what is actually supported.
- **Docs:** the README supported-systems statement and a short macOS build section are updated.

## Testing Decisions

- **Single seam:** the flake's public outputs. A good test exercises only observable behaviour: what the flake evaluates to and builds for a given system, and whether the resulting application starts. No per-package tests.
- **Evaluation check (runs anywhere, including Linux):** the aarch64-darwin packages, dev shell and legacy packages evaluate without error, and the x86_64-linux outputs' derivation paths are unchanged by the work (a regression guard for Linux).
- **Build check (CI, on a Mac runner):** the GitHub Actions workflow runs `nix build .#vpinball` (and optionally `.#vpinball-debug`) on aarch64-darwin and must pass. This is the primary automated build check; a local Mac or rented builder is a faster loop for the same check.
- **Acceptance (on a real Mac):** done means the built VPinballX launches, renders and plays the owner's acceptance tables, with PinMAME sound and DMD output. The list of table names and versions is kept in the repo (`acceptance-tables.md`); the table files stay on the owner's Mac. DOF hardware, OpenXR and the frontend are best-effort, with gaps documented.
- **Prior art:** the repository has no automated tests today; the closest existing checks are the drift script and a build of the Linux package. Nothing to imitate for the seam beyond those.
- **Limitation:** this container is Linux and cannot build Darwin derivations. Nix evaluation here also needs GitHub tarball downloads that the cloud session's proxy currently refuses (HTTP 403), so even the evaluation check may have to run in CI. Build and acceptance results must come from a Mac runner or a real Mac.

## Out of Scope

- Intel macOS (`x86_64-darwin`) and iOS/iPadOS.
- Packaging as a signed, notarized, distributable app.
- A Nix binary cache for Darwin.
- Any change to the upstream vpinball sources or patches beyond what the flake already applies.
- Linux aarch64 support.
- Feature parity guarantees for XR, DOF hardware or other optional plugins until someone tests them on a Mac.

## Further Notes

- Upstream's macOS script builds the same dependency set as Linux plus x264 and FFmpeg, and uses some prebuilt Darwin libraries shipped inside the libdmdutil and libdof source trees (libzedmd, libserialport, libsockpp, libcargs, libusb, hidapi, libftdi). The flake currently builds these from source; whether the same works on Darwin is a risk to check early.
- The main risk is the application bundle and dynamic library handling; it is worth getting a bare compile of the dependency tree working first and doing the bundle last.
- Work stays on the owner's fork for now; no upstream PR is planned yet. The macOS branch is rebased onto `main` when upstream moves (force-push only when the owner asks, never to `main`); `main` stays a mirror of upstream.
- Iteration starts with CI. If that loop is too slow, the owner can share a Mac folder with the session; a rented Mac builder is a last resort.
- Vocabulary is in `GLOSSARY.md`; the dependency-sourcing decision is `docs/adr/0001-darwin-dependency-sourcing.md`.
