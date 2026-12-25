# 06: Pinball and DMD stack builds on Darwin

**What to build:** pinmame and its data, libwinevbs, libaltsound, libzedmd, libframeutil, libdmdutil, libserum, libpupdmd, libvni, libftdi and libdof build on Darwin using the USB/HID and serial libraries from the earlier tickets, with Darwin backends instead of udev. Prebuilt Darwin binaries from upstream's source trees are not used.

**Blocked by:** 03, 04

**Status:** ready-for-agent

- [ ] Each listed package builds on aarch64-darwin in CI
- [ ] No systemd/libudev dependency remains on Darwin
- [ ] Shared libraries use the Darwin suffix and install names
- [ ] Linux derivation paths are unchanged
