# 01: Darwin tracer bullet: the flake exposes aarch64-darwin

**What to build:** The flake lists `aarch64-darwin` as a supported system, and its outputs (packages, dev shell, legacy packages) evaluate for it. A single shared notion of the target **Platform** (`macos`/`arm64` or `linux`/`x64`) and library suffix exists for later tickets to use. The dev shell works on Darwin (Linux-only debugger swapped for the platform equivalent), and each package's platform declaration reflects what is actually supported. Linux behaviour is unchanged.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] `aarch64-darwin` outputs evaluate without error (via CI if local evaluation is unavailable)
- [x] x86_64-linux derivation paths are identical before and after the change
- [x] A shared platform/architecture/library-suffix helper exists and is used by the main package
- [x] The dev shell evaluates on Darwin
- [ ] Packages that cannot yet build on Darwin are marked unsupported there rather than failing at evaluation

## Comments

**2026-12-21, implementation.** Checked by evaluating the flake outputs with the upstream source fetches stubbed, because the session proxy refuses them. x86_64-linux package and dev shell derivation paths are identical before and after; the aarch64-darwin packages, dev shell and legacy packages evaluate. The first box stays open until ticket 02's CI evaluates with the real sources.

- The helper is `platform.nix`, exposed in the dependency scope as `upstreamPlatform`. Dependency packages still pass `linux`/`x64` to CMake; tickets 03-06 switch them.
- `vpinfe`, `vpxtool` and `vpx-editor` stay Linux-only and are left out of the Darwin package set (ticket 09).
- `vpinball` and its dependencies list `aarch64-darwin` in `meta.platforms` even though none has been built there yet. Marking them unsupported would stop them, and the dev shell, from evaluating, and would stop ticket 02 from attempting the build.
- That leaves the "marked unsupported" box open: it holds for the three tools, not for the `vpinball` tree. The owner can accept this and tick it, or ask for another approach.
- Until tickets 03-06 land, Darwin evaluates the handwritten Linux recipes, not yet the three-way sourcing rule of ADR 0001.
