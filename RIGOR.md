# rigor

## pairs
- $HOME deployment <-> repo source: scripts/rigor (R18 check)
- stow package content <-> git history: scripts/rigor (R19 checks)
- commit subjects <-> automation scope: scripts/rigor (C3/C4 advisory)
## invariants
- every tracked package file's $HOME deployment must resolve inside the repo.
- every stow package must be fully tracked in git (no version-less deploys).
## findings
- [x] R18 | scripts/rigor | rm through stow folds destroyed tracked source
      (system-theme, 2026-11-28) | guard: script (fold-drift check — failing
      sample: sandbox symlink to /tmp/outside flagged; passing: repo-resolving
      link accepted; untracked-sample file flagged, false positives on
      in-package links eliminated)
- [x] R19 | scripts/rigor | version-less packages (system-theme, polkit,
      desktop-environment, filemanager-sff) deploy unversioned data |
      guard: script (no-tracked-files + untracked-in-package checks; run
      2026-11-28 flagged all four plus genuinely uncommitted work)
- [x] C1-C4 | scripts/rigor | sweep/automation-commit classes from the
      20-commit audit | guard: script (node_modules sweep check FAIL +
      generic-contribute-subject WARN advisories)
## waived

# scope: deployment user-friendliness and least surprise (2026-12-06)
# note: the guard named above as scripts/rigor runs as `make rigor`
# (depends/.local/bin/rigor); scripts/ does not exist in this repo.
## pairs
- README commands <-> Makefile targets and on-deploy commands
- README display setup <-> session units (xwayland, check-x-server, herbst)
- doftiles.conf records <-> the components that read them (X_DPI -> autostart)
- routine reload recipes <-> systemd unit relationships
- first session on a new machine <-> defaults (DPI, font size) and hints
- deploy output ("reloaded", "SUCCESS") <-> actual session state
## invariants
- every command the README tells a user to run exists and does as described.
- a routine reload never stops the X server or the window manager.
- a recorded setting is read by the component it configures.
- a first session on an unconfigured machine is readable without an agent.
- docs name only files, targets and services that exist.
- success is announced only after the effect is verified.
## findings
