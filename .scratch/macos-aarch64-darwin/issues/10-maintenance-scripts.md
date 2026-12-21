# 10: Maintenance scripts understand both platforms

**What to build:** The drift-check and bgfx-cmake update scripts no longer assume `x86_64-linux`, and the drift check also reads upstream's macOS platform script so new macOS-only dependencies are flagged.

**Blocked by:** 01

**Status:** ready-for-agent

- [ ] Both scripts run on a Linux host and on a Mac host
- [ ] The drift check reports variables used by the macOS platform script that the flake does not handle
- [ ] Running the scripts on the existing pins produces no spurious changes
