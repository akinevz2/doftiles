# herbctl — PACKAGE ADAPTER (the 2026-11 router-Makefile): one file per
# dots submodule package declaring what is genuinely herbctl-specific
# and owning only its concrete step recipes.
#
# on-deploy consumes the `metadata` contract below (one bare-value
# recipe per item, chained) and runs ALL routing/branching itself:
#   on-deploy managed herbctl install|uninstall|status|<item>|...
# The make verbs stay the interface.
#
# Method format: PACKAGE=source|pkg (doftiles.conf). The submodule:
# herbctl -> dots/herbctl/.local/share/herbctl.
#
# The .bin era is PRUNED: one stowed entrypoint only — `herbctl` is the
# POSIX sh wrapper (cd $HOME; exec the ELF); the ELF lives in the
# submodule checkout at $HOME/.local/share/herbctl/dist/herbctl
# (stow-reachable, freshly replaced by each build; running processes
# keep the old inode). No .local/bin/herbctl.bin name is created, and
# legacy leftovers are pruned by the `prune` step.

# The router passes DOTS + PKG_ROOT on the make command line (from
# the doftiles.conf DOTS record — the installed dots location); the
# ?= fallbacks cover bare human invocation. No relative walk-ups.
DOTS     ?= $(HOME)/dots
PKG_ROOT ?= $(DOTS)/herbctl
SUB_DIR  := $(abspath $(PKG_ROOT)/.local/share/herbctl)
LINK     := $(abspath $(PKG_ROOT)/.local/bin)
ARTIFACT := $(LINK)/herbctl
SYSBIN   := $(HOME)/.local/bin
ONDEPLOY := $(SYSBIN)/on-deploy

TOOLCHAIN_BINDIR := $(HOME)/.bun/bin
export PATH := $(TOOLCHAIN_BINDIR):$(PATH)

FORCE ?=
DRY   ?=
M     ?=
export FORCE DRY M

.DEFAULT_GOAL := all
.PHONY: toolchain build deps-dir deps-install compile rename-artifact wrapper \
        prune install-source install uninstall status

# ── the deploy contract (one echo per key; on-deploy consults it) ──────
	@echo key=HERBCTL
	@echo sub_dir=herbctl/.local/share/herbctl
	@echo artifact=herbctl/.local/bin/herbctl
	@echo install_name=herbctl
	@echo lang=bun
	@echo transports=bun,npm
	@echo methods=source
	@echo source_default=source
	@echo src_target=install-source

# ── the default: build + the wrapper entrypoint ────────────────────────
all: build

# ── install/uninstall/status: deferrals (no branching here) ────────────
install:
	@$(ONDEPLOY) managed herbctl install --method=$(M) --force=$(FORCE) --dry-run=$(DRY)

status:
	@$(ONDEPLOY) managed herbctl status

uninstall:
	@rm -f "$(ARTIFACT)" "$(LINK)/herbctl.bin"

# ── the source route composed through steps ─────────────────────────────
install-source: build

build: deps-install compile rename-artifact wrapper prune

deps-dir:
	@mkdir -p "$(SUB_DIR)/node_modules/.tmp"

deps-install: deps-dir
	@env TMPDIR="$(SUB_DIR)/node_modules/.tmp" bun install --cwd "$(SUB_DIR)"
	@# FRESHNESS: the cross-submodule dependencies are github branch
	# checkouts (#main, not npm) — re-resolve them to their branch tips
	# on every build so the compiled binary tracks the sibling checkouts
	# without a publish step. Best-effort: an offline run keeps the
	# lockfile-pinned resolution (plain install already ran above).
	@cd "$(SUB_DIR)" && bun update herbstutil 2>/dev/null \
		|| echo "herbctl: herbstutil tip re-resolve skipped (offline — lockfile resolution kept)"

# compile — freshness guard: skip the ~120MB standalone recompile when
# the build ARTIFACT in the submodule checkout (the wrapper's exec
# target, $HOME/.local/share/herbctl/dist/herbctl) is newer than every
# input (src/, package.json, bunli.config.ts). FORCE=1 forces.
# bun.lock is deliberately excluded (bun install touches its mtime on
# no-change runs).
compile:
	@if [ "$(FORCE)" = "1" ] || [ ! -x "$(SUB_DIR)/dist/herbctl" ] || \
	   find "$(SUB_DIR)/src" "$(SUB_DIR)/package.json" "$(SUB_DIR)/bunli.config.ts" \
	        -newer "$(SUB_DIR)/dist/herbctl" 2>/dev/null | grep -q .; then \
		cd "$(SUB_DIR)" && bun x bunli build --targets linux-x64 --minify; \
	else \
		echo "herbctl: up to date (FORCE=1 to rebuild)"; \
	fi

# rename-artifact — no-op when compile was skipped (dist/index only
# exists right after a real build). mv -f overwrites even a
# hard-linked dist/herbctl; the stray source map leaves with it.
rename-artifact:
	@if [ -f "$(SUB_DIR)/dist/index" ]; then \
		if [ "$$(readlink -f "$(SUB_DIR)/dist/index")" = "$$(readlink -f "$(SUB_DIR)/dist/herbctl")" ]; then \
			rm -f "$(SUB_DIR)/dist/index"; \
		else \
			mv -f "$(SUB_DIR)/dist/index" "$(SUB_DIR)/dist/herbctl"; \
			rm -f "$(SUB_DIR)/dist/index.map"; \
		fi; \
	fi

# wrapper — THE ENTRYPOINT: the bun-compiled ELF must never see the
# CALLER's cwd — bun reads bunfig.toml from the cwd, and opencode
# session/project dirs inject theirs (a preload line kills the
# compiled binary on spawn — every tracker spawned from a session
# dir died instantly). The stowed `herbctl` is a POSIX sh wrapper
# that runs the ELF from $HOME — from the submodule checkout's dist
# artifact (stow-reachable through $HOME/.local/share/herbctl), NOT
# from a second bin name. The stale artifact is rm'd (NEVER
# truncating in place: the deployed name may be a hardlink to the
# dist ELF — a bare `>` write would destroy it through the link).
wrapper:
	@rm -f "$(ARTIFACT)"
	@printf '#!/bin/sh\n# herbctl — the wrapper: the bun binary runs from $$HOME\n# (bun reads bunfig.toml from the cwd; session dirs inject theirs —\n# a preload line kills the compiled binary on spawn). The CALLER'"'"'S\n# cwd rides HERBCTL_ORIG_CWD (the terminal verbs'"'"' launch-directory\n# fallback: -d beats it).\nHERBCTL_ORIG_CWD=$$PWD; export HERBCTL_ORIG_CWD\ncd "$$HOME" && exec "$$HOME/.local/share/herbctl/dist/herbctl" "$$@"\n' > "$(ARTIFACT)"
	@chmod +x "$(ARTIFACT)"

# prune — the legacy .bin names are gone: the deployed ELF is only
# the submodule checkout's dist artifact; any leftover
# herbctl.bin (package-side and the deployed stow symlink) from the
# previous scheme is removed.
prune:
	@rm -f "$(LINK)/herbctl.bin" "$(SYSBIN)/herbctl.bin"

# ── toolchain (defer) ───────────────────────────────────────────────────
toolchain:
	@$(ONDEPLOY) toolchain --bun

# ── the package metadata: one config item per recipe (value only!), ────
# ── chained; the ORDER is the contract (see lib/adapters.ts) ───────────
metadata: git_repo pkg_name methods_supported repos_pkg repos_pkg_name

git_repo:
	@echo https://github.com/akinevz2/herbctl

pkg_name:
	@echo herbctl

methods_supported:
	@echo source,pkg

repos_pkg:
	@echo bun,npm

repos_pkg_name:
	@echo herbctl
