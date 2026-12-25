# 01: Darwin tracer bullet: the flake exposes aarch64-darwin

**What to build:** The flake lists `aarch64-darwin` as a supported system, and its outputs (packages, dev shell, legacy packages) evaluate for it. A single shared notion of the target **Platform** (`macos`/`arm64` or `linux`/`x64`) and library suffix exists for later tickets to use. The dev shell works on Darwin (Linux-only debugger swapped for the platform equivalent), and each package's platform declaration reflects what is actually supported. Linux behaviour is unchanged.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] `aarch64-darwin` outputs evaluate without error (via CI if local evaluation is unavailable)
- [ ] x86_64-linux derivation paths are identical before and after the change
- [ ] A shared platform/architecture/library-suffix helper exists and is used by the main package
- [ ] The dev shell evaluates on Darwin
- [ ] Packages that cannot yet build on Darwin are marked unsupported there rather than failing at evaluation
