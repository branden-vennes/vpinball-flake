# 04: Version-different libraries use the nixpkgs recipe with the pinned source

**What to build:** SDL3 (deliberately pinned), opusfile, libspatialaudio, libserialport (both pins), libusb for libdof, cargs and sockpp build on Darwin by taking the nixpkgs recipe and overriding its source to upstream's pin. Where nixpkgs has no recipe (sockpp and cargs were not found), they are handwritten for Darwin instead. Each deviation from the pin is recorded.

**Blocked by:** 02

**Status:** ready-for-agent

- [ ] Each library builds on aarch64-darwin in CI at upstream's pinned commit
- [ ] Libraries without a nixpkgs recipe have a Darwin recipe
- [ ] Static/shared form and layout match what vpinball and its dependants expect
- [ ] Linux derivation paths are unchanged
