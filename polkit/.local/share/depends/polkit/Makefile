# polkit — STOW METAPACKAGE (the wsl shape: opt-in wiring, no
# submodule): the polkit authentication agent for the herbst session —
# the piece that draws the root dialog when pkexec fires (gdebi's apt
# step depends on it).
#
# The apt package is policykit-1-gnome (Ubuntu's build of the GNOME
# polkit agent). It ships NO binary on PATH — only an XDG autostart
# entry with OnlyShowIn=XFCE;Unity;X-Cinnamon, which a herbstluftwm
# session never satisfies, and xdg-desktop-autostart.target is dead
# here — so NEITHER the wm.depends binary walk NOR the distro
# autostart can carry it. This adapter owns the install (through the
# <target>.deploy protocol, exact package name) and the package owns
# the session wiring: polkit-agent.service (stowed alongside).

.PHONY: build install uninstall status

# the dots-relative deploy script (the <target>.deploy protocol)
DEPLOY := $(HOME)/dots/depends/.local/bin/install/ubuntu.deploy

FORCE ?=
DRY   ?=
export FORCE DRY

# the apt packages this metapackage covers: the polkit agent, and the
# GTK desktop portal — the dialog service snap apps (chromium's open/
# save dialogs) use. BOTH ship nothing on PATH (the agent lives in
# /usr/lib, the portal in /usr/libexec), so the wm.depends binary walk
# can never carry either: the adapter owns both installs.
PKGS := policykit-1-gnome xdg-desktop-portal-gtk
# the agent binary the package installs (NOT on PATH — /usr/lib)
AGENT := /usr/lib/policykit-1-gnome/polkit-gnome-authentication-agent-1

.DEFAULT_GOAL := status

# build rung — a pkg-only package has nothing to compile
build:
	@echo "polkit: pkg-only package — the adapter owns the deploy (no binary for the walk)"

# ── install: the exact package name through the <target>.deploy ──────
# ── protocol (ubuntu.deploy exact-match fast path; sudo may ask)   ──
install:
	@for pkg in $(PKGS); do \
		if dpkg -s $$pkg >/dev/null 2>&1; then \
			echo "polkit: $$pkg installed"; \
		else \
			cmd=$$($(DEPLOY) install $$pkg) || exit 1; \
			echo "         running: $$cmd"; \
			[ "$(DRY)" = 1 ] && continue; \
			sh -c "$$cmd" || exit 1; \
		fi; \
	done
	@echo "polkit: enable the session unit with 'make services-check'"

uninstall:
	@echo "polkit: no uninstall (system packages stay; remove by hand if ever needed)"

status:
	@for pkg in $(PKGS); do \
		if dpkg -s $$pkg >/dev/null 2>&1; then \
			echo "  $$pkg  installed"; \
		else \
			echo "  $$pkg  MISSING"; \
		fi; \
	done
	@if [ -x $(AGENT) ]; then \
		printf "  agent unit  "; systemctl --user is-active polkit-agent.service 2>/dev/null || true; \
	else \
		echo "  agent binary  MISSING"; \
	fi
