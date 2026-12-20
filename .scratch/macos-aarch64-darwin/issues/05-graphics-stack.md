# 05: Graphics stack builds on Darwin

**What to build:** freeimage, bgfx (shared, with the vpinball-patched bgfx) and the shaderc host tool build on Darwin without X11, Wayland or GL inputs, with the architecture and deployment-target settings upstream uses. The shaderc tool is available for the main build to compile shaders.

**Blocked by:** 02

**Status:** ready-for-agent

- [ ] freeimage, bgfx and shaderc build on aarch64-darwin in CI
- [ ] No Linux-only inputs are required on Darwin
- [ ] The shaderc tool and bgfx libraries are exposed in the form the main package stages
- [ ] Linux derivation paths are unchanged
