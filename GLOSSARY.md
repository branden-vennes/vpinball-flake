# vpinball-flake

A Nix flake that builds Visual Pinball (VPinballX) from source by porting upstream vpinball's own build scripts into one derivation per dependency.

## Language

**Platform**:
An upstream vpinball build target, named as upstream names it, such as `linux-x64` or `macos-arm64`. Each **Platform** has its own build script and its own set of libraries.
_Avoid_: Target, OS, system (a Nix "system" such as `aarch64-darwin` is the flake's name for where a build runs, not an upstream **Platform**)

**Pinned dependency**:
A library built from the exact commit that upstream's `config.sh` declares for it, so the flake matches what upstream tests against.
_Avoid_: Vendored library, locked dependency

**Dependency scope**:
The set of **Pinned dependency** packages the flake builds, kept separate from plain nixpkgs so unrelated packages keep their standard builds.
_Avoid_: Overlay (it is deliberately not one)

**Staging tree**:
The `third-party/` layout upstream's build expects its dependencies to be in. The main package fills it from the **Pinned dependency** builds before compiling.
_Avoid_: Vendor directory, deps folder

**Seam**:
The single point where a feature is tested from the outside. For macOS support, the flake's public build output on `aarch64-darwin`.
_Avoid_: Test boundary, test layer

**Acceptance table**:
A table from the owner's benchmark list that must load, render and play correctly on a real Mac before macOS support counts as done.
_Avoid_: Test table, benchmark
