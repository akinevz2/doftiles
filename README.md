# dots

> **Coming from an older deployment?** If you have been running an older
> checkout of `akinevz2/doftiles` with local modifications and don't have
> the current `make update`/`make rebuild` machinery, the manual rebase
> procedure below brings your checkout up to date while preserving every
> local change. Run these steps from `~/dots` (or wherever your clone
> lives):
>
> ```bash
> # 1. Record your current position — this is the commit your
> #    modifications sit on top of.
> git log --oneline -1          # note the hash; you'll see it again after the rebase
>
> # 2. Stash any uncommitted work (tracked files only — stow packages
> #    should have no untracked content; if they do, stage or gitignore
> #    it first).
> git stash push -m "local changes before rebase"
>
> # 3. Fetch the current tip of main.
> git fetch origin
>
> # 4. If you are on main, create a working branch so the rebase has
> #    somewhere to land.  Skip this if you already have a user branch.
> git checkout -b "$(id -un)" main    # creates e.g. `kine` from main
>
> # 5. Rebase your branch onto the current origin/main.  Every commit
> #    you made since your last common ancestor is replayed on top of
> #    the latest published state.
> git rebase origin/main
> #    → if a conflict appears: resolve it, `git add <files>`,
> #      `git rebase --continue`.  Repeat until clean.
>
> # 6. Move every submodule to its latest published commit and reattach
> #    the branches.
> git submodule update --init --remote
> git submodule foreach 'b=$(git config -f .gitmodules --get submodule."$displaypath".branch 2>/dev/null); [ -n "$b" ] || b=main; git checkout -q -B "$b" 2>/dev/null; true'
>
> # 7. Inside each submodule that carries your own modifications, replay
> #    them the same way.
> git submodule foreach '
>   if [ -n "$(git stash list)" ] || [ -n "$(git log --branches --not --remotes --oneline | head -1)" ]; then
>     b=$(git config -f .gitmodules --get submodule."$displaypath".branch 2>/dev/null);
>     [ -n "$b" ] || b=main;
>     git fetch origin;
>     git rebase "origin/$b" || {
>       echo "CONFLICT in $sm_path — resolve, git rebase --continue, then re-run"; exit 1; };
>   fi; true'
>
> # 8. Pop the stash.
> git stash pop                 # skip if step 2 stashed nothing
>
> # 9. Bootstrap the deployment machinery from the fresh checkout.
> make depends                  # sync + build on-deploy
> make rebuild                  # full pipeline: build + install + stow
> ```
>
> After step 9 the system is at the current tip of every repo with your
> modifications replayed on top.  From here, `make update` syncs,
> `make rebuild` builds and deploys, and `make ff-to-development`
> commits + pushes your staged changes through the user-branch workflow.

## Maintaining your own dots

The day-to-day workflow is three commands: `update` pulls,
`ff-to-development` publishes, and `rebuild` does everything.

### Publishing changes — `make ff-to-development`

Stage the files you want to publish with `git add`, then run:

```bash
cd ~/dots
git add -u                    # or targeted: git add Makefile herbctl/...
make ff-to-development        # commit, sync, rebase, push, merge to main
```

The flow, step by step:

1. **Preflight** — refuses if any files are untracked or unstaged.  Stage
   everything or gitignore it first.
2. **Branch** — on `main`, creates/switches to the user branch (`id -un`,
   e.g. `kine`), tracking `origin/main`.
3. **Commit submodules** — for each submodule with staged changes, generates
   a commit message via `make describe` (opencode) and commits.  A describe
   failure **aborts** — there is no automatic fallback message.
4. **Commit dots** — same describe + commit for the dots repo.  The
   submodule gitlinks ride this commit.
5. **Sync** — runs `make update` (fetch + fast-forward + submodules to
   latest).  The working tree is clean because we just committed.
6. **Rebase** — each submodule onto its `origin/<branch>`, then the user
   branch onto `origin/main`.
7. **If NOT clean** — bail.  Stage the remaining changes and re-run.
8. **If clean** — push submodules, push dots, checkout `main`, fast-forward
   merge the user branch, delete it, leave clean on `main`.

`DEPLOY=0` skips the closing stow.  A rebase conflict is the only
hand-intervention point: resolve it, `git rebase --continue`, re-run.

### Syncing — `make update`

Sync-only: fetch the repo, fast-forward/rebase the working branch onto
`origin/main`, move every configured submodule to its branch tip.  No
build, no deploy.  A checkout with uncommitted changes is left as it is
and the flow stops on it — commit, push or stash inside the submodule.

```bash
make update                   # sync only
make rebuild                  # then build + install + stow
```

### Building and deploying — `make rebuild`

The full pipeline in one command: `make update` + build every adapter
from source + install system dependencies + restow all stow.depends
packages.  Replaces the old `make update FORCE=1`.

```bash
make rebuild                  # sync + build (freshness-guarded) + deploy
make rebuild FORCE=1          # sync + forced full recompile + deploy
```

### Offline operations — `make stow` / `make install`

Work on whatever is already on disk, with no network access:

```bash
make stow                     # relink stow.depends packages from disk
make install                  # configure + binary walk + packages install
make build                    # compile adapter packages from local checkouts
```

Their syncing counterparts pull first:

```bash
make restow                   # pull + build + restow
make reinstall                # pull + on-deploy rebuild + full install
```

### The verbs

| Recipe           | Effect                                                                                       |
| ---------------- | -------------------------------------------------------------------------------------------- |
| `depends`        | all dependency assurance in one pass: toolchain metapackages (bun via npm, rustup via apt), manifest-scoped submodule sync, on-deploy build, trust sweep (every adapter with a `trust:` target), adapter install |
| `bootstrap`      | alias for `depends` |
| `on-deploy`      | sync the on-deploy sources, rebuild the binary when stale, deploy it via stow |
| `stow` / `all` / `wm` | **OFFLINE** — stow from disk (no build, no sync): relinks the `stow.depends` packages from whatever is currently on disk |
| `install`        | **OFFLINE** — configure + wm.depends binary walk + preserve + per-package install rules (no sync) |
| `build`          | **OFFLINE** — compile every `stow.depends` adapter package from the local checkouts |
| `restow`         | **SYNCING** — pull + build + restow: syncs the repo and submodules, rebuilds, then restows |
| `reinstall`      | **SYNCING** — pull + on-deploy rebuild + full install flow |
| `update`         | **SYNC-ONLY** — fetch, rebase/ff the user branch onto `origin/main`, move every configured submodule to its branch tip — no build, no deploy |
| `rebuild`        | **FULL PIPELINE** — update + build + install + stow: the single command that syncs everything to latest, compiles from source, and redeploys (`FORCE=1` bypasses all freshness guards) |
| `ff-to-development` | the developer publish flow: preflight (refuse untracked/unstaged) → commit staged changes in submodules then dots (describe via opencode; no fallback) → `make update` → rebase onto origin → push + ff-merge to main if clean, bail if not (`DEPLOY=0` skips the stow) |
| `services-*`     | `services.depends` unit control via `on-deploy services` (`check`/`start`/`stop`/`restart`; non-interactive runs require `YES=1`) |
| `status`         | the `check` + `services status` + credentials reminder                                       |

---

## About

dots is a GNU Stow–based dotfiles repository for a
[herbstluftwm](https://herbstluftwm.org)–centered Linux environment. The
system deploy — the `on-deploy` binary — is implemented in the
[on-deploy repository](https://github.com/akinevz2/on-deploy) (the deploy
tool's source and releases, checked out here as a submodule); this
repository is its **procedural specialiser**: the manifests, the
per-package Makefiles and the recorded configuration that turn the general
deployer into *this* system's deployment. The `Makefile` here is
delegation-only — every target is a short sequence of `on-deploy` commands,
except the bootstrap build of the binary itself, which cannot delegate to
anything before it exists.

- every top-level directory is a **stow package**: its contents mirror `$HOME`
  and are linked with `stow -R -t $HOME <package>` (similar to a plain stow
  repository, but nothing is run by hand — always through the Make recipes,
  which wrap restowing with hooks, conflict resolution and service reloads)
- repo-level files (`Makefile`, `README.md`, `AGENTS.md`, `docs/`, `scripts/`,
  `stow.depends`, `wm.depends`, `system.depends`) are **not** stowed
- the secrets produced at deploy time (`shell/.cache/*.env`) are gitignored;
  `~/.my-credentials` (name + email only) is tracked on purpose
- the primary consumers are a WSL2 host (herbstluftwm + compton against
  VcXsrv/X11; the `DISPLAY=localhost:0.0` convention holds everywhere) and
  devcontainers

## First-time deployment

The deployment is an explicit chain; each step is idempotent and safe to
re-run:

```bash
cd ~/dots
make depends                  # toolchains, submodule sync, on-deploy, trust, adapters
make rebuild                  # full pipeline: update + build + install + stow
```

### Windows 11 Pro WSL2: VcXsrv prerequisite

For a Windows 11 Pro WSL2 deployment that uses VcXsrv/X11, disable the
**WSLg** advanced feature in **WSL Settings** before starting the WM. WSLg
provides its own Wayland/X11 integration and can install a hidden `Weston WM`
on the X11 root window. That claims the WM redirect and causes
`herbstluftwm` to fail with:

```text
herbstluftwm: another window manager is already running
```

After disabling WSLg, restart the VcXsrv virtual X server and deploy/reload
the stack through the Makefile:

```bash
cd ~/dots
make restart wm livereload YES=1
```

The `check-x-server.service` probe should then select the local VcXsrv display
(`DISPLAY=:0` or `localhost:0.0`), enable the service chain, and allow
herbstluftwm to own the X11 root window. Do not disable
`check-x-server.service`; it is the display readiness and environment
propagation step, not the source of the WM conflict.

### The `make on-deploy` rule — the binary refresh

`make on-deploy` is the belt-and-braces step that guarantees the deployer
servicing the deployment is the freshest build of its own sources. It runs
three things in order:

```bash
make on-deploy
# 1. git submodule update --init --remote   ← syncs the on-deploy sources
# 2. make -C depends -f .local/share/depends/on-deploy/Makefile install
#      ├─ bun-ensure       (the bun toolchain, npm-bootstrapped when missing)
#      ├─ deps-install     (STALE-guarded: bun install)
#      ├─ compile          (STALE-guarded: bunli build → dist/on-deploy)
#      └─ stow -R on-deploy                    ← THE deploy step
# 3. re-ensures the package link pre-exists
```

The deployed command is a **live-by-reference symlink chain**:

```
~/.local/bin/on-deploy
  → ~/dots/on-deploy/.local/bin/on-deploy     (stow-owned link)
  → ../share/on-deploy/dist/on-deploy         (committed link)
  → the built binary itself
```

Because the chain resolves directly into `dist/`, the moment `bunli build`
writes a fresh binary the deployed command *is* that binary — the stow step
guarantees the link exists and is owned by the package. Freshness is the
`STALE` predicate: `src/` + `package.json` + `bunli.config.ts` vs
`dist/on-deploy` mtimes; the build is skipped when up to date:

```bash
make on-deploy          # rebuilds ONLY when sources are newer than dist
make on-deploy FORCE=1  # ignore mtimes, always rebuild (~1 min, 121M bundle)
make on-deploy DRY=1    # print what would run
```

`make restow`, `make reinstall` and `make rebuild` all declare `on-deploy`
as a prerequisite, so the "latest on-deploy services the deployment"
property holds for syncing operations. The offline `make stow` and
`make install` require the binary to already exist (`make on-deploy` to
bootstrap it).

### Configuration — the user branch

Manifests (`stow.depends`, `wm.depends`, `system.depends`, `services.depends`)
and the deployment-method record (`depends/.config/doftiles.conf`) are
**tracked on a branch named after your unix username**. `main` carries the
generic content; a machine that personalizes lives on its own branch:

```bash
cd ~/dots
on-deploy configure          # edit the manifests (TUI or flags); every save is
                             # committed to the branch `kine` (id -un) automatically
git branch --show-current    # → kine (after the first personalization)
git push origin kine         # the user branch is pushed like any other
```

## The per-package depends scheme

`on-deploy depends` drives every stow package that ships
`dots/<pkg>/.local/share/depends/<pkg>/Makefile`; the package owns ALL of its
build / link / install recipes there, so no package behavior is hardcoded into
on-deploy (`depends` discovers and delegates only):

- `toolchain` — `on-deploy toolchain --<lang>` (missing toolchains install
  through the platform package manager; `--check` fail-fasts with the
  "toolchain missing" message instead)
- `build` — compile from the submodule checkouts, placing nothing
- `link` — place the built binaries into `dots/<pkg>/.local/bin/` (the
  package owns its artifacts; a subsequent `stow -R` ships them into
  `~/.local/bin` and swaps legacy regular files for the package links)
- `install` — source by default; `pkg` routes through the package managers
  (the platform package manager for distro artifacts, the bun/npm registry
  for JS artifacts). The method is recorded per package in
  `~/.config/doftiles.conf` (`M=` overrides for one run); knobs: `FORCE=1`,
  `DRY=1`, `M=`

## Packages

| Package        | Stows into `$HOME`                    | Contents                                                                                                          |
| -------------- | ------------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| `agents`       | `~/.local/bin` | OpenCode helper tools (`github-mcp-wrapper`, `opencode-remote(-add)`) |
| `opencode`     | `~/.config/opencode` | OpenCode configuration + the vendored `opencode-screencast` plugin; the CLI itself is the bun global `@opencode/cli` (registry metapackage) |
| `bat`          | —                                     | pkg-only adapter: bat deploys through the system package manager (apt package `bat`, binary `batcat`, carried in `wm.depends`) — no sources, no toolchain |
| `compton`      | `~/.config/compton`, units            | compositor configuration and its user service                                                                     |
| `depends`      | `~/.local/bin/install/`, `~/.config/doftiles.conf` | the deployment machinery remnants: the four bun submodules (`on-deploy`, `herbstutil`, `herbctl`, `polyframes`) at `.local/share/`, the per-package depends Makefile and the `<target>.deploy` scripts |
| `dunst`        | `~/.config/dunst`, `~/.config/systemd` | notification daemon configuration and its user service                                          |
| `herbstluftwm` | `~/.config/{herbstluftwm,alacritty,rofi}`, `~/.local/bin` | the WM stack: the autostart, the theme (`reload_theme`, `winbarctl`), the whole `hc_*`/`hlwm_*` float + focus machinery, and its user services |
| `polybar`      | `~/.config/polybar`, `~/.local/bin`, `~/.local/share/polybar` | the bar (`config.ini`, `polybar.sh`, `polywins.sh`), the control scripts (`polyctl`, `ewmh_labels`) and the bar-control Makefile |
| `shell`        | `$HOME`                               | `.bashrcx` (sourced by the preserved `~/.bashrc`), `.profile`, `.aliases`, `.exports`, `.zshrc`, `.zprofile`, `.taskrc`, `~/.my-credentials`; the `firefox` wrapper (+ `.desktop` and `mimeapps.list`), `check-wsl`, and the `install/` hook scripts |
| `clipboard`    | `$HOME`                               | clipboard integration utilities and history management scripts |
| `blitch`       | `$HOME`                               | blitch: the forked forked forked fork forked forked forked forked fork of herbstluftwm with experimental features |
| `herbctl`      | `$HOME`                               | the herbctl command-line tool for herbstluftwm operations |
| `herbstutil`   | `$HOME`                               | herbstutil: a robust command-line tool for reading and setting herbstluftwm attributes |
| `on-deploy`    | `$HOME`                               | the on-deploy deployment tool, bun runtime, and submodule checkouts; the deploy script that drives per-package manifests |
| `himalaya`     | `$HOME`                               | himalaya: the CLI email client configuration (mailboxes, addresses, messages) |
| `oama`         | `$HOME`                               | oama: a command-line tool for the oama config system (configuration management and secrets) |
| `mutt`         | `$HOME`                               | mutt: the email client configuration, address books, and mail scripts |
| `polyframes`   | `$HOME`                               | polyframes: a polybar layout module that adds extra frame decorations |
| `wsl`          | `$HOME`                               | WSL integration scripts for checking and configuring the Windows Subsystem for Linux environment |
| `polytags`     | `$HOME`                               | polytags: a polybar tag bar module for displaying window tags with customizable styling |
| `polkit`       | `$HOME`                               | polkit policy configuration for privileged operations |
| `system-theme` | `$HOME`                               | system-wide theme configuration for applications and the desktop environment |
| `xrdp`, `xvfb`, `x11vnc`, `novnc` | user units         | individually deployable headless / VNC / RDP stacks (not in `stow.depends`; `systemctl --user` face only)          |

`stow.depends` lists the stow set of bulk targets; `wm.depends` the required
binaries plus the deploy target; `services.depends` the unit start order.

## Requirements

Building/deploying the repository needs `git`, `make`, GNU `stow`, `bash` and
systemd (user session). The WM stack binaries are manifested in `wm.depends`
(herbstluftwm, herbstclient, compton, polybar, rofi, hsetroot, xset, dunst,
notify-send, jq, rg, fzf, gh, batcat, btop): `on-deploy install` verifies
each and installs the missing ones through the `<target>.deploy` scripts
(binary name → package resolved via the platform's package-manager search —
e.g. `batcat` resolves to the apt package `bat`). The language toolchains
are installed as metapackages through `make depends` — bun via npm and
rustup via the system package manager.

For contributing, see [AGENTS.md](AGENTS.md). It is a guide for coding agents, not a deployment guide. To deploy, follow the First-time deployment section above; for the design notes, start at [docs/README.md](docs/README.md).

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
- [ ] U1 | Makefile livereload | a routine reload restarted xwayland and so
      stopped herbst and every unit bound to it; fixed in da4ff1e5, not yet
      run on the live session | guard: none
- [ ] U2 | README.md:1-150 | describes a branch model, a VcXsrv display setup
      and a scripts/ directory that no longer match the repo; one heading is
      empty and its text sits under another section | guard: none
- [ ] U3 | README.md Packages table | 11 top-level directories are never
      mentioned, so a new user cannot tell what they deploy | guard: none
- [ ] U4 | */.config/systemd/user/*.service | four unit descriptions say
      "inside VcXsrv" while the session runs nested in WSLg | guard: none
- [ ] U5 | compton/.config/compton/README_IMPLEMENTATION.md | tells the
      reader to copy files by hand from a hardcoded /home/kine path, and
      names helper scripts that are not in the package | guard: none
- [ ] U6 | docs/ | six documents, no index, and DEPOT.md still carries
      unfilled [prose: ...] placeholders | guard: none
- [ ] U7 | get/.local/share/depends/get/Makefile:70 | the deployed got is a
      hard link into the submodule checkout, so a submodule update that
      replaces the file leaves the old content until link runs again; not
      checked whether a routine deploy re-runs link | guard: none
- [ ] U8 | */.local/share/depends/*/Makefile (blitch, herbctl) | build does not
      depend on toolchain, and it depends on link, which needs on-deploy: on a
      fresh machine bun or on-deploy is missing and the failure is cryptic |
      guard: none
- [ ] U9 | herbstutil/.local/share/depends/herbstutil/Makefile:103-121 | the
      trust step run by make bootstrap approves every blocked install script
      in every submodule without asking, and reports it only afterwards |
      guard: none
- [ ] U10 | himalaya/.config/himalaya/config.toml:10,26,40 | the tracked mail
      config names the maintainer's three accounts (one default), so a new
      user deploys someone else's mail identity; no secrets are included |
      guard: none
## notes (appended while the co-study run was in progress; the ten slots above
## are full - these extend existing findings and are candidates for the next
## round)
- U10 also covers mutt/.config/mutt/muttrc (name and sender address) and
      oama/.config/oama/config.yaml (the GPG key id that encrypts tokens).
- U3 also covers job-search-mcp: a third-party submodule with no adapter
      makefile, not in the stow list, absent from the README.
- U2 also covers AGENTS.md: it places the *-mcp-wrapper scripts in an `agents`
      package; they are in the opencode package.
- opencode/.config/opencode/opencode.jsonc: three MCP server commands hardcode
      /home/kine; the aws-mcp entry sits beside `servers` instead of inside it;
      the same three servers are also defined in ~/development/opencode.json.
- opencode/.config/opencode/cli.json sets session permissions to autoaccept.
- herbstutil and herbctl adapter makefiles carry an orphan "deploy contract"
      echo block attached to .PHONY, which never runs.
- novnc/.config/systemd/user/novnc.service: install exits 1 when the unit is
      not linked, and the unit has Restart=on-failure. Package is opt-in only.
- three session units hardcode /home/kine in their Exec lines: herbst.service
      (ExecStartPost nested-display-init), wslg-clipboard-bridge.service,
      polkit-agent.service. Seventeen tracked files contain the path in all.
- polybar/.config/polybar/config.ini:56-60 names five fonts (Fira Code,
      FontAwesome, Siji, unifont, Noto Sans Symbols); none is installed here,
      all fall back to DejaVu Sans, and no manifest names a font package.
- polybar/.local/bin/polyctl:12-13: reload kills every polybar process and
      starts the bar without silencing its output.
- SECURITY, first to fix: poolside/.config/poolside/credentials.json is
      tracked, holds a 45-character `token`, was pushed to origin/main, and
      the repository is PUBLIC. The token was not printed or tested. Rotate
      it, stop tracking the file, then scrub the history (needs approval).
- shell/.config/exports:9,11,15 sets GIT_EDITOR, VIEW and VISUAL to VS Code
      unconditionally, while shell/.shellx.rc:19-24 picks EDITOR by detection.
- Makefile has no default goal: bare `make` runs `depends` (a submodule sync)
      instead of showing help.
- README.md:174 gives the package-makefile location as .local/state/depends/;
      all 21 live under .local/share/depends/<pkg>/Makefile.
- README.md:223 sends readers to AGENTS.md as the detailed guide; AGENTS.md
      now defers to the dots-reference skill, which only OpenCode loads.
- AGENTS.md deprecates the make commit route; Makefile:693 and
      depends/.local/bin/dots-commit still provide it.
- stow.depends lists `get` twice; stow.depends and wm.depends carry no header
      comment (wm.depends is positional: binaries, session, target).
- wsl/.local/bin/firefox:38 prints $FFEXE, which the script never sets.
- opt-in service packages novnc, x11vnc, xrdp, xvfb (not in any manifest):
      install exits 1 when the unit is not linked, Restart=on-failure, and
      dependencies on each other are undeclared. x11vnc runs without a
      password (localhost only); xrdp sets crypt_level=low and prompts for
      credentials the VNC backend does not check; xvfb listens on TCP without
      authentication.
- pipewire is in no manifest since a40fc811, yet ~/.config/pipewire is still
      linked on this machine: dropping a package leaves its links behind.
## progress outside this file (recorded 2026-12-06, before any merge)
- ux-fresh-deployer (7 commits, not on main): README heading, makefile path
      and package table; docs/README.md index; Makefile default goal; three
      units without /home/kine, four descriptions without VcXsrv; shell
      exports guard the VS Code editor settings. Addresses part of U2, U3,
      U4 and the notes on units and editors. Not merged, not deployed.
- context-snapshot (8 commits incl. this one, not on main): hc_save-context
      full snapshot, hc_context-recall, hc_session-logoff, the /logoff
      command and skill note, letsgo. Exercised live on 2026-12-06 (snapshot,
      a throwaway-tag recall, a real recall after a WSL restart, logoff dry
      run and real run). No automated test ships with these scripts.
- main carries da4ff1e5 (livereload skips xwayland, U1); livereload has not
      been run since that fix.
- Unchanged on every branch: U5, U6, U7, U8, U9, U10 and the SECURITY note
      on the tracked credentials file.
- No guard exists for any finding: stage 3 has not started.
## guards (stage 3, started 2026-12-07 on branch rigor-guards)
- depends/.local/bin/rigor created (9e38bc78); `make rigor` runs again. It was
      missing from the repository and from its history under that path.
- guard: script | tracked-credentials | fails when a credentials.json is
      tracked. Proven: a sample with a/credentials.json fails and names it;
      a sample without it passes; an untracked copy does not trip it.
- guard: script | unit-home-paths | fails when a *.service holds a written-out
      /home/<name>/ path. Proven: /home/alice/ fails with file and line;
      %h/ passes. Currently FAILING on purpose: three units on main still
      carry /home/kine; the fix sits on ux-fresh-deployer.
- Written by a local GLM session under an exact brief, interrupted before
      its commit; the script was reviewed and committed by the main agent.
- guard: script | readme-make-targets | fails when a make command named in
      README.md (at the start of a line, or in backticks) is not a Makefile
      target; targets defined together on one line count. Proven: an unknown
      target fails and is named; `make stow` (defined as "all stow wm
      restow:") passes.
- guard: script | livereload-keeps-x-server | fails when the livereload recipe
      no longer skips xwayland before its per-unit reload loop (U1). Proven: a
      copy of the recipe without the skip fails; the real recipe passes.
- The proof for all four checks ships as depends/.local/share/rigor/proof.sh
      (15 assertions, failing and passing samples in a throwaway repository).
- `make rigor` today: 3 pass, unit-home-paths fails on purpose (see above).
## layout (2026-12-07): main is generic, the user branch is personal
- ~/dots is checked out to the branch kine and is the LIVE configuration
      (every stow link points into it); it must never be switched to main
      while a session runs.
- ~/development/system is a git worktree of the same repository checked out
      to main. Generic changes are made there; the guard passes there today
      (4 of 4, after merging rigor-guards and ux-fresh-deployer).
- kine is main plus nothing yet. Next: move the personal details from main
      to kine, one kind per commit, leaving templates on main. Candidates:
      mail accounts and GPG key (himalaya, mutt, oama), the git name and
      email, /home/kine in 15 tracked files (opencode 6, shell 2, docs 2,
      compton 2, herbstluftwm 1, depends 1), the rarebox and vision hosts in
      the opencode config, the poolside package.
- ~/development tracks `system` as a stale submodule pointer; it now shows
      as modified because the worktree lives there. Not changed here.
- 2026-12-07: no tracked file names a home directory in writing any more
      (815af906); guard 5 `home-paths` holds it (eb38cdef). Still personal on
      main: the mail accounts and GPG key, the git name and email, the
      rarebox and vision hosts in the opencode config, the poolside package.
      Found on the way: shell/.local/share/applications/start-herbst.desktop
      starts start-herbst.sh, which is not in the repository.
- 2026-12-07: personal items moved off main. poolside is on kine only (b65ce012),
      the rarebox provider likewise (fa5362b3); guards 6 `personal-packages`
      and 7 `git-identity-untracked` hold it (1ec20e19; proof: 22 assertions).
      The git identity file was already untracked and ignored on every branch.
      kine carries them again in one commit on top of main (2077770b), so the
      guard on kine fails `personal-packages` by design: it describes main.
      Work flows main -> kine only. Still personal on main: the mail identity
      (himalaya, mutt, oama) - needs templates filled by make configure.

## scope: submodule pin / freshness / version flow (2026-12-13)
## pairs
- recorded pins <-> submodule checkouts (gitlink drift after a pulled
  main records rewritten commits)
- adapter freshness guards (mtime) <-> plumbing history rewrites
  (identical content keeps mtimes; the guards read "up to date" over
  stale content)
- deployed artifact --version <-> the version manifest at the pin
## invariants
- a pull landing new pins re-anchors the checkouts; drift never
  masquerades as uncommitted work blocking update
- a moved checkout's tracked sources are touched, so the mtime guards
  see moves that keep file content identical
- stow-<pkg> FORCE=1 rebuilds through the adapter before relinking
- a submodule version bump is part of the feature commit it marks
## findings
- [x] P1 | Makefile update | gitlink-only dirt made update skip the
      snapshot that heals it (chicken-and-egg: three submodules sat on
      rewritten-away pins after the 2026-12-13 squash and every pull
      flow reported "uncommitted work") | guard: make (update
      self-heals drift-only dirt; make re-anchor for the rest)
- [x] P2 | Makefile stow-% | FORCE=1 advertised by the adapters did
      nothing through the pattern verbs (stow never builds): a stale
      polyframes artifact was relinked under a SUCCESS banner |
      guard: make (stow-% FORCE=1 runs the package adapter build first)
- [x] P3 | adapter freshness guards | a content-identical pin move
      (plumbing rewrite) leaves src mtimes older than dist — "up to
      date" over stale content; the deployed polyframes binary
      predated its pin by two days | guard: make (update /
      ff-to-development touch moved checkouts' tracked sources)
- [x] P4 | polyframes package.json | the v2.6.1 bump was clobbered
      away in the "dependencies" squash — the deployed binary reported
      v2.6.0 over v2.6.1 content | guard: doctrine (the bump rides the
      feature commit; the marker re-recorded on top as c3213c9,
      history extended not rewritten)
## notes
- make update from a mirror/worktree checkout (~/development/system)
  used to die mid-flow at the on-deploy anchor check AFTER its useful
  snapshot work; the build+stow now gate to the anchor (doftiles.conf
  DOTS) and point there. Recorded as doctrine, not a finding: the
  anchor split is by design (RIGOR.md layout, 2026-12-07).
- 2026-12-13: the pin scope above is RETIRED by operator decision. No
  submodule is pinned any more — every flow moves each submodule to
  the latest published commit of its branch (`git submodule update
  --init --remote`), and the recorded-gitlink snapshot, re-anchor,
  gitlink-drift detection and the source-touching were removed from
  the Makefile. P1 and P3 describe machinery that no longer exists;
  the guards named there were removed with it.
