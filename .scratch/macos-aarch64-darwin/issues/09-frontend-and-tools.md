# 09: Frontend and tools on Darwin

**What to build:** vpinfe, vpxtool and vpx-editor either build on Darwin or are explicitly marked unsupported there, so flake-wide evaluation and checks pass. vpinfe gets Darwin-appropriate wrapping (no X11 or `LD_LIBRARY_PATH`; Chromium handling decided). vpx-editor uses the Darwin Electron build with its own hash, or is marked unsupported.

**Blocked by:** 02

**Status:** ready-for-agent

- [ ] Each tool builds on aarch64-darwin or is marked unsupported with a reason
- [ ] `nix flake check` does not fail because of them on Darwin
- [ ] Decisions about Chromium and Electron are recorded
- [ ] Linux derivation paths are unchanged
