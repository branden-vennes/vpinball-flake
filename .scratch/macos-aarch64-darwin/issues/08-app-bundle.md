# 08: Application bundle and bin/VPinballX

**What to build:** The package installs upstream's `.app` bundle (Info.plist, icon, resources) as its main output and exposes `bin/VPinballX` pointing at the executable inside it, so `nix run` works and the bundle can be copied to Applications. Dynamic libraries are found from the Nix store location without `DYLD_*` variables.

**Blocked by:** 07

**Status:** ready-for-agent

- [ ] The build output contains a valid bundle and `bin/VPinballX`
- [ ] `nix run` starts the application on a Mac without extra environment variables
- [ ] No unresolved library paths remain (checked on the built executable and libraries)
- [ ] Linux derivation paths are unchanged
