# 07: vpinball compiles on Darwin

**What to build:** `nix build` of `vpinball` succeeds on aarch64-darwin. The main package assembles the macOS **Staging tree** for the `macos-arm64` **Platform**, passes the Darwin CMake settings upstream uses (no SSSE3 flag), links the Apple frameworks it needs, and drops the Linux-only inputs. FFmpeg comes from nixpkgs, falling back to upstream's pinned FFmpeg and x264 only if it fails to link or run. The result is a bare executable at this stage.

**Blocked by:** 03, 04, 05, 06

**Status:** ready-for-agent

- [ ] CI builds `vpinball` (Release) on aarch64-darwin successfully
- [ ] The staging tree layout matches upstream's macOS script
- [ ] FFmpeg decision recorded
- [ ] Debug build is attempted and its status recorded
- [ ] Linux derivation paths are unchanged
