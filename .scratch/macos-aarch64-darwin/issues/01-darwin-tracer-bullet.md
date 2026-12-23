# 01: Darwin tracer bullet: the flake exposes aarch64-darwin

**What to build:** The flake lists `aarch64-darwin` as a supported system, and its outputs (packages, dev shell, legacy packages) evaluate for it. A single shared notion of the target **Platform** (`macos`/`arm64` or `linux`/`x64`) and library suffix exists for later tickets to use. The dev shell works on Darwin (Linux-only debugger swapped for the platform equivalent), and each package's platform declaration reflects what is actually supported. Linux behaviour is unchanged.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [x] `aarch64-darwin` outputs evaluate without error (via CI if local evaluation is unavailable)
- [x] x86_64-linux derivation paths are identical before and after the change
- [x] A shared platform/architecture/library-suffix helper exists and is used by the main package
- [x] The dev shell evaluates on Darwin
- [x] Packages that cannot yet build on Darwin are marked unsupported there rather than failing at evaluation (for the frontend and tools; see the comment on the vpinball tree below)

## Comments

- The Platform helper is `platform.nix`, exposed in the **Dependency scope** as `upstreamPlatform`. It carries `os`, `arch`, `name` (the upstream Platform name, e.g. `macos-arm64`), `isLinux`, `libSuffix`, a shared-library glob and the `meta.platforms` list for the vpinball tree, which is the flake's own list of supported systems.
- The main package uses it for the `PLATFORM`/`ARCH` CMake options, the Staging tree directory names, the OpenXR library glob, the x64-only SSSE3 flag and `meta.platforms`. Dependency packages take it for `meta.platforms` and to leave Linux-only inputs out on Darwin; they still pass `linux`/`x64` to CMake and still hard-code `.so` where they name libraries. Tickets 03 to 06 switch them.
- Linux-only inputs (X11, Wayland, GL, pipewire, libdrm, libgbm, egl-wayland, systemd/libudev, wayland-scanner) are gated behind the platform in `vpinball`, `bgfx`, `bgfx-shaderc`, `hidapi`, `libdof`, `libusb`, `openxr` and `sdl3`. They are spliced in where they sit in each list, so the x86_64-linux lists and derivations do not change. SDL's X11 and Wayland forcing is Linux-only; Darwin uses SDL's own backends.
- The dev shell uses `lldb` instead of `gdb` on Darwin.
- `vpinfe`, `vpxtool` and `vpx-editor` are the packages that cannot yet build on Darwin: they stay Linux-only in `meta.platforms` and are left out of the package set where `lib.meta.availableOn` says they are unsupported, so the Darwin outputs evaluate and `nix flake check` does not fail on them. Ticket 09 ports them or records them as unsupported with a reason.
- **Exception for the owner to accept or reject:** `vpinball` and its dependencies also list `aarch64-darwin` in `meta.platforms`, although none has been built there yet, so their declarations do not yet reflect what is actually supported. This is deliberate. nixpkgs refuses to evaluate a derivation whose `meta.platforms` excludes the host, so marking them unsupported would stop the Darwin outputs and the dev shell from evaluating (the first and fourth boxes) and stop ticket 02 from attempting the build. Which of them really build on Darwin is recorded by tickets 03 to 07; any that cannot is narrowed back to Linux there.
- Verified locally on an Apple Silicon Mac (Nix 2.34.7): the `aarch64-darwin` packages, dev shell and legacy packages evaluate; `nix flake check --no-build --all-systems` passes; `nix build --dry-run` of `vpinball`, `vpinball-debug` and the dev shell evaluates on Darwin without error. The `x86_64-linux` derivation paths of every package and of the dev shell are identical before and after (`vpinball` is `/nix/store/bqxl60r3v1qk5i2ks0jnz1ias640n2mf-vpinball-unstable-5d29c2.drv` both times). Nothing has been built on Darwin yet.
- The README and build skill docs still describe the Linux build; ticket 12 updates them.
