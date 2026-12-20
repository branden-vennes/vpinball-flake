## Agent skills

### Issue tracker

Issues and specs are local markdown files under `.scratch/<feature-slug>/`. See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`), recorded as a `Status:` line in each issue file. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.

## Skills and agent files

This repo is meant to work with any coding agent or model provider. Nothing here is tied to one harness.

- **Skills:** all project skills live in `.agents/skills/` (the `SKILL.md` format). `.claude/skills` and `.pi/skills` are symlinks to it for harnesses that only look in their own directory; never edit through a separate copy. Agents that read `.agents/skills/` directly need nothing extra.
- **Instructions:** this file, `AGENTS.md`, is the single source. `CLAUDE.md` only imports it (`@AGENTS.md`), so do not add content there.
- **Installed skills:** the mattpocock skills are recorded in `skills-lock.json`. Update them with `npx skills@latest update`, then check that the files still land in `.agents/skills/`.

### Build knowledge

Read the `vpinball-build` skill (`.agents/skills/vpinball-build/`) before changing the Nix build: adding or bumping upstream dependencies, debugging compile, link, shader or runtime errors, checking drift against upstream's `platforms/config.sh` and `external.sh`, or working on `upstream-sources.nix` and `flake.nix`.

- `.agents/skills/vpinball-build/SKILL.md`: overview and quick-reference architecture.
- `.agents/skills/vpinball-build/references/architecture.md`: how the upstream build scripts map onto the pure Nix build.
- `.agents/skills/vpinball-build/references/debugging-cookbook.md`: error signatures, root causes and fixes.

These docs describe the Linux build. For macOS work, treat them as the reference for how the flake is structured, but check them against upstream's `macos-arm64` platform script, and update them as the macOS support lands.
