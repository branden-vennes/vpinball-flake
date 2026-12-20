## Agent skills

### Issue tracker

Issues and specs are local markdown files under `.scratch/<feature-slug>/`. See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`), recorded as a `Status:` line in each issue file. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.

## Build knowledge (pi harness)

This repo already ships a project skill for the pi harness at `.pi/skills/vpinball-build/`. Read it before changing the Nix build: adding or bumping upstream dependencies, debugging compile, link, shader or runtime errors, checking drift against upstream's `platforms/config.sh` and `external.sh`, or working on `upstream-sources.nix` and `flake.nix`.

- `.pi/skills/vpinball-build/SKILL.md`: overview and quick-reference architecture.
- `.pi/skills/vpinball-build/references/architecture.md`: how the upstream build scripts map onto the pure Nix build.
- `.pi/skills/vpinball-build/references/debugging-cookbook.md`: error signatures, root causes and fixes.

These docs describe the Linux build. For macOS work, treat them as the reference for how the flake is structured, but check them against upstream's `macos-arm64` platform script, and update them as the macOS support lands.
