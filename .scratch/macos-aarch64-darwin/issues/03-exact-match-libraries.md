# 03: Exact-match libraries come from nixpkgs on Darwin

**What to build:** zlib, libogg, libopus, libmysofa, OpenXR, SDL3_image, SDL3_ttf, libusb (libdmdutil's pin) and hidapi are provided on Darwin by the unmodified nixpkgs package, because their versions equal upstream's pins (ADR 0001). Each is checked for the static libraries, headers and layout vpinball links against. If a package cannot provide that layout, the deviation is recorded and the next rule in the ADR is applied.

**Blocked by:** 02

**Status:** ready-for-agent

- [ ] Each listed library resolves to the nixpkgs package on aarch64-darwin and builds in CI
- [ ] The artifacts vpinball links against (static libs, headers, loader) are available in the expected form
- [ ] Any fallback to an override or handwritten recipe is recorded with the reason
- [ ] Linux derivation paths are unchanged
