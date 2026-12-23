# 02: CI: macOS build and Linux regression guard

**What to build:** A GitHub Actions workflow runs on pushes to the macOS branch and on manual dispatch. A Linux job compares the x86_64-linux derivation paths against the branch's base as a hard regression guard. A macOS job (Apple Silicon runner) installs Nix, evaluates the flake outputs and builds `vpinball` (Release only, no binary cache yet). Results are readable through the API where the proxy allows; otherwise logs are pasted by the owner. Actions must be enabled on the fork first (an owner step).

**Blocked by:** 01

**Status:** ready-for-agent

- [x] Workflow triggers on pushes to the macOS branch and on manual dispatch only
- [x] Linux job fails if any x86_64-linux derivation path changed
- [x] macOS job evaluates the aarch64-darwin outputs and attempts a `vpinball` build
- [ ] Run times and the list of failing dependencies are recorded on the ticket after the first run
- [x] Notes say what the owner must enable (Actions on the fork) and how logs are retrieved

## Comments

- Added `.github/workflows/ci.yml` with two jobs. Triggers are a push to `macos-aarch64-darwin` and `workflow_dispatch` (optional `base_ref` input, default `main`).
- **Linux regression guard:** runs on `ubuntu-latest`, installs Nix, and runs `scripts/check-linux-derivations.sh`. It evaluates `packages.x86_64-linux` and `devShells.x86_64-linux` at the merge base of `HEAD` with the base ref and at `HEAD`, then fails if any derivation path differs. Verified locally on Apple Silicon against `origin/main`: 6 packages and 1 dev shell unchanged; the failure path was also checked against an older revision.
- **macOS build:** runs on `macos-15` (Apple Silicon), installs Nix, runs `nix flake check --no-build --all-systems`, explicitly forces evaluation of `legacyPackages.aarch64-darwin`, then runs `nix build .#vpinball --no-link --print-build-logs` (Release only). No binary cache is configured yet.
- **Owner prerequisites:** Actions must be enabled on the fork (Repository Settings -> Actions -> General -> Allow all actions and reusable workflows). On `branden-vennes/vpinball-flake` the API reports Actions already enabled. `workflow_dispatch` is only offered once the workflow file exists on the fork's default branch (currently `main`); the owner must either set the fork's default branch to `macos-aarch64-darwin` or otherwise get the workflow file onto the default branch. The push trigger works as soon as the workflow lands on `macos-aarch64-darwin`.
- **Retrieving logs:** use `gh run list --repo branden-vennes/vpinball-flake --workflow ci.yml`, then `gh run view <run-id> --repo branden-vennes/vpinball-flake` for timing and `gh run view <run-id> --repo branden-vennes/vpinball-flake --log` (or `--log-failed`) for logs. If the proxy blocks the API, the owner pastes the job logs onto this ticket.
- **First run pending:** not triggered from this session because the branch was not pushed. Fill in the run time, failing dependencies (if any) and check the last box once the first workflow run completes. Local evaluation on Apple Silicon (`nix flake check --no-build --all-systems` plus forcing `legacyPackages.aarch64-darwin`) passed; this is not a substitute for the CI run.
