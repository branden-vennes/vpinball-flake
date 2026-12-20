# 02: CI: macOS build and Linux regression guard

**What to build:** A GitHub Actions workflow runs on pushes to the macOS branch and on manual dispatch. A Linux job compares the x86_64-linux derivation paths against the branch's base as a hard regression guard. A macOS job (Apple Silicon runner) installs Nix, evaluates the flake outputs and builds `vpinball` (Release only, no binary cache yet). Results are readable through the API where the proxy allows; otherwise logs are pasted by the owner. Actions must be enabled on the fork first (an owner step).

**Blocked by:** 01

**Status:** ready-for-agent

- [ ] Workflow triggers on pushes to the macOS branch and on manual dispatch only
- [ ] Linux job fails if any x86_64-linux derivation path changed
- [ ] macOS job evaluates the aarch64-darwin outputs and attempts a `vpinball` build
- [ ] Run times and the list of failing dependencies are recorded on the ticket after the first run
- [ ] Notes say what the owner must enable (Actions on the fork) and how logs are retrieved
