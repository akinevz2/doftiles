# Working with Adapter Makefiles in the dots packages

The adapter Makefile is the package-specific half of a deployment
router. For every submodule package that builds a binary, one file at

```
dots/<pkg>/.local/share/depends/<pkg>/Makefile
```

declares what is genuinely `<pkg>`-specific (how to fetch, build and
sanitize the build output) and NOTHING else. All routing, branching,
method resolution, conf records and stow decisions live in
`on-deploy` (`dots/on-deploy/.local/share/on-deploy/`,
`src/commands/managed.ts` + `src/lib/adapters.ts`); the dots-level
`make stow-<pkg>` / `make install` targets reach the adapter through
it. Reference implementations: `herbctl`, `polyframes` (bun);
`get`, `herbstluftwm` (other toolchains). The 2026-11 scheme.

## 1. The standard header (every adapter)

```make
DOTS     ?= $(HOME)/dots
PKG_ROOT ?= $(DOTS)/<pkg>
SUB_DIR  := $(abspath $(PKG_ROOT)/.local/share/<pkg>)   # the submodule checkout
LINK     := $(abspath $(PKG_ROOT)/.local/bin)           # the package-owned artifact dir
ARTIFACT := $(LINK)/<pkg>                               # the stowed entry point
SYSBIN   := $(HOME)/.local/bin
ONDEPLOY := $(SYSBIN)/on-deploy

TOOLCHAIN_BINDIR := $(HOME)/.bun/bin
export PATH := $(TOOLCHAIN_BINDIR):$(PATH)

FORCE ?=
DRY   ?=
M     ?=
export FORCE DRY M

.DEFAULT_GOAL := all
.PHONY: toolchain build deps-dir deps-install compile rename-artifact link \
        install-source install uninstall status
```

Rules behind the header:

- **DOTS + PKG_ROOT are passed ON THE MAKE COMMAND LINE by the router**
  (from the doftiles.conf DOTS record — the installed dots location).
  The `?=` fallbacks exist only for bare human invocation. Never use
  relative walk-ups; always derive paths from these.
- `FORCE`, `DRY`, `M` are the documented knobs; export them so recipes
  they shell out to see them too.
- Builds anchor to the recorded dots checkout (`doftiles.conf`
  record DOTS). `make stow-<pkg> FORCE=1` REFUSES the adapter build in
  a non-anchor checkout (a mirror/worktree must sync and point at the
  anchor first).

## 2. The metadata contract (what on-deploy reads)

on-deploy consults the adapter with

```
make -C dots/<pkg> -f .local/share/depends/<pkg>/Makefile metadata
```

`metadata` CHAINS one item-per-target (each recipe echoes exactly one
bare value, no decoration, single stdout line):

```make
metadata: git_repo pkg_name methods_supported repos_pkg repos_pkg_name build_output

git_repo:
	@echo https://github.com/akinevz2/<pkg>
pkg_name:
	@echo <pkg>
methods_supported:
	@echo source,pkg            # "source" is always valid
repos_pkg:
	@echo bun,npm               # registry transports that carry the binary
repos_pkg_name:
	@echo <binary-name>         # the ~/.local/bin name
build_output:
	@echo dist/<binary-name>    # path RELATIVE TO SUB_DIR; "" for none
```

Derived automatically by on-deploy (do NOT re-declare in the adapter):

- `subDir`     = `<pkg>/.local/share/<pkg_name>` (pkg_name from the contract)
- `artifact`   = `<pkg>/.local/bin/<repos_pkg_name>` (the stow path)
- adapter-less stow packages (no adapter file) just stow.

The `key=VALUE` echo blocks seen at the top of some older adapters are
DEAD legacy (see §5); the live contract is the per-item chain.

## 3. The standard target set

- `all` (= `build link`) — the "make; make install" cadence.
- `install` / `status` / `uninstall` — DEFERRALS to the router, one
  line each; no branching in the adapter:

```make
install:
	@$(ONDEPLOY) managed <pkg> install --method=$(M) --force=$(FORCE) --dry-run=$(DRY)
status:
	@$(ONDEPLOY) managed <pkg> status
uninstall:
	@rm -f "$(ARTIFACT)"
```

- `install-source: build link` — the composed source route (the
  router's default method).
- `build: deps-install compile rename-artifact link sanitize` —
  the CHAIN. Keep the exact order; every step has a reason:

  - `deps-install` — install node/bun deps into SUB_DIR. For
    cross-submodule github-branch deps, RE-RESOLVE TO THE BRANCH TIP
    here on every build (`bun update herbstutil`, best-effort /
    offline-tolerant) so the compiled binary tracks sibling checkouts.
  - `compile` — the freshness guard: REBUILD ONLY when `FORCE=1`,
    when the deployed artifact is missing, or when any input
    (`src/`, `package.json`, config) is newer than the DEPLOYED
    binary:

    ```make
    compile:
    	@if [ "$(FORCE)" = "1" ] || [ ! -x "$(LINK)/<pkg>.bin" ] || \
    	   find "$(SUB_DIR)/src" ... -newer "$(LINK)/<pkg>.bin" | grep -q .; then \
    	cd "$(SUB_DIR)" && bun x bunli build ...; \
    	else echo "<pkg>: up to date (FORCE=1 to rebuild)"; fi
    ```

  - `rename-artifact` — normalize the compile output name
    (`dist/index` → `dist/<binary-name>`).
  - `link` — @$(ONDEPLOY) managed <pkg> link (ROUTER-OWNED: hard-links
    `SUB_DIR/build_output` → the dots artifact). The adapter must
    declare `build_output` in metadata for this to apply.
  - `sanitize` — the wrapper discipline (see §4).

## 4. The sanitize rule (binary wrappers)

Bun-compiled ELFs read `bunfig.toml` from the CWD, and opencode
session dirs inject a preload line that kills the compiled binary on
spawn. Therefore: the stowed artifact is a 2-line POSIX sh wrapper
that runs the ELF from $HOME; the ELF itself lands at
`dots/<pkg>/.local/bin/<pkg>.bin` (`$(LINK)/<pkg>.bin`):

```make
sanitize:
	@if [ -f "$(ARTIFACT)" ] && [ $$(wc -c < "$(ARTIFACT)") -gt 1048576 ]; then \
		if [ ! "$$(readlink -f "$(ARTIFACT)")" = "$$(readlink -f "$(LINK)/<pkg>.bin")" ]; then \
			mv -f "$(ARTIFACT)" "$(LINK)/<pkg>.bin"; \
		else rm -f "$(ARTIFACT)"; fi; \
	fi
	@printf '#!/bin/sh\n...exec "$$HOME/.local/bin/<pkg>.bin" "$$@"\n' > "$(ARTIFACT)"
	@chmod +x "$(ARTIFACT)"
```

The size test (>1MiB = ELF) plus the inode comparison make it
idempotent.

## 5. The make-in-makefile pitfalls (hard-earned, treat as LAW)

1. **`$(...)` inside a recipe is a MAKE VARIABLE REFERENCE, never a
   shell substitution.** Anything the shell must evaluate needs a
   doubled dollar: `$$(readlink -f x)`, `$$(wc -c < f)`. An unescaped
   `$(readlink -f x)` expands to the EMPTY STRING silently — the
   equality guards in `rename-artifact`/`sanitize` were `[ "" = "" ]`
   (always true), so every "successful" build shipped the STALE binary
   and every rename deleted the fresh one (the herbctl regression of
   2026-12-22, broken-inventory B-003). Audit for this FIRST whenever
   a build "succeeds" but nothing changes: `grep -n '\$(readlink\|\$(head\|\$(awk'`.
2. **Every recipe line needs a target line of its own.** Tab-indented
   lines that follow a comment (or a variable block) with no target
   line in between attach to the last rule seen — typically the
   `.PHONY` line — and never run (verified with a probe Makefile).
   Several adapters still carry a dead
   `key=VALUE` "deploy contract" block in exactly that shape; the live
   contract is the per-item `metadata:` chain at the bottom.
3. Two `$$(readlink -f ...)` expansions that RESOLVE EQUAL (same canonical path, e.g. a hardlink pair) mean "same file", not
   "both empty". Guard the empty case explicitly when a path may not
   exist yet (`readlink -f` canonicalizes a missing last component).
   `readlink -f` equality is a PATH STRING comparison — two different
   names never collapse to the same string, which is why the empty
   expansion made the original bugs unnoticeable.
4. **Keep recipes PLAIN SEQUENCES** — no conditionals/branching inside
   the adapter beyond the freshness guard. Method resolution
   (`--method M` > doftiles.conf record > `source`), validity checks,
   and conf updates are the ROUTER's job.
5. **Do not put comment text after the last prerequisite on a rule
   line** (`all: build link# comment …`) — it still parses, but it
   eats the following comment line's separation and reads as garbage
   in diffs. Put comments on their own lines.
6. **Verify the chain with tracing, not trust**: for diagnosis run
   `make -C dots/<pkg> -f .local/share/depends/<pkg>/Makefile
   <targets> SHELL='/bin/bash -x'` and read the `+` lines — this is
   how the `$()` bug surfaced. `--dry-run=1`/`make -n` are the polite
   variants.

## 6. How the pieces are reachable from the top

- `make stow-<pkg>` — relinks only (no build). With `FORCE=1`, builds
  THROUGH the adapter first (anchor checkout required). Bounded to the
  configured package selection (`*.depends` manifests).
- `make update` — fetch + ff + every submodule to latest published +
  rebuild; `make stow-<pkg> FORCE=1` afterwards where needed.
- `on-deploy managed <pkg> <op>` — install/uninstall/status/
  conf-get/conf-set/method/metadata/link/toolchain/build/install-source.
  `link --dry-run=1` prints the resolved src → dest pair.
- The version bump of the submodule rides the feature commit (dots
  rule 14); the built binary's `--version` must match its content.

## 7. Checklist — writing or touching an adapter

1. Header per §1 (copy an existing adapter — herbctl/polyframes for
   bun; adjust ARTIFACT/TOOLCHAIN lines for other toolchains).
2. Metadata contract per §2; `build_output` set ONLY when the router
   should own the hardlink; leave it unset ("", or the target
   absent) when the adapter owns its `link` step itself.
3. The `build` chain in the §3 order; freshness guard against the
   DEPLOYED artifact (`$(LINK)/...`), not against `dist/` — the
   deployed one is what must stay fresh.
4. Wrapper discipline per §4 for any compiled binary; scripts may
   stow directly.
5. Shell-escape audit: every shell-visible `$$`, every
   command-substitution `$(...)` re-read as a possible make variable
   expansion (pitfall §5.1).
6. Verify the FULL chain from scratch: `rm -rf dots/<pkg>/.local/share/<pkg>/dist`
   then `make stow-<pkg> FORCE=1`, then `on-deploy managed <pkg>
   status`, then the binary's `--version`.
7. Trailing newline in the Makefile (dots rule 8). Commit the adapter
   with the package it deploys (rule 11).
