# Darwin dependencies: nixpkgs when the version matches, otherwise pinned

On Darwin each **Pinned dependency** follows a three-way rule: use the nixpkgs package unmodified when its version matches upstream's pin exactly; otherwise take the nixpkgs recipe and override its source to the pinned commit; handwrite a recipe only when nixpkgs has no equivalent (forks and vpinball-specific builds). Every deviation from the pin is recorded. Linux keeps its existing handwritten recipes, so its derivations do not change.

We chose this over "always build the pinned set from source" because nixpkgs recipes already handle Darwin frameworks, install names and rpaths, and exact matches come from the binary cache. We chose it over "always use nixpkgs" because upstream pins specific commits and some of them differ from nixpkgs or are unreleased snapshots.

## Considered Options

- **Pinned set from source everywhere (the Linux approach).** Matches upstream exactly but needs Darwin-specific handwork in about 14 packages.
- **A global overlay overriding versions.** Rejected: overriding shared libraries such as zlib would rebuild unrelated nixpkgs packages and lose their cache hits.

## Consequences

- A library's nixpkgs version can drift when `flake.lock` changes, so the exact-match list has to be re-checked after a nixpkgs update.
- An exact-match package can still need its own dependency substituted: `SDL3_image` and `SDL3_ttf` match their nixpkgs versions, but nixpkgs builds them against nixpkgs SDL3 rather than the pinned SDL3, so their `sdl3` input is overridden to keep one SDL3 in the closure. Such deviations are recorded on the ticket like the others.
- Linux and Darwin use different recipes for the same library until the two are unified after macOS support is complete.
