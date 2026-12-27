# firefox — SYSTEM-CLASS METAPACKAGE: the native Mozilla Firefox .deb
# from the official Mozilla APT repository (packages.mozilla.org).
#
# Why an adapter and NOT wm.depends: Ubuntu's 'firefox' apt package is
# the SNAP TRANSITIONAL (1:1snap1-*) — the binary→package walk would
# resolve 'firefox' to it and install a package that ships no browser
# (snaps do not run on WSL). The walk's contract is "one apt package
# name per binary"; a third-party repo with pins is beyond it. So the
# adapter owns the install: repo + pins + deb, idempotently, like dzn.
# (The stowed wsl/.local/bin/firefox wrapper stays Windows-first; the
# native binary is its fallback and the rebranding review's browser.)
#
# Mozilla's documented procedure (2026-12): keyring + signed-by repo +
# Pin-Priority 1000 on the mozilla origin + Pin-Priority -1 on Ubuntu's
# firefox (the snap transitional can never be selected). The repo file
# format follows the release: deb822 .sources on resolute (26.04)+,
# classic .list on noble (24.04) and older — detected at runtime, not
# hardcoded.
#
# The signing key fingerprint (Mozilla-published):
#   35BAA0B33E9EB396F59CA838C0BA5CE6DC6315A3
# A mismatch is a HARD FAIL — the repo is never added on a bad key.
#
# REDEPLOY: self-healing like dzn — after an OS reinstall `make
# depends` reruns the whole route with zero manual steps. The sudo
# grant is tty-gated (the deps target pattern); a non-tty run without
# a cached grant exits 2 with the rerun hint.

FPR    := 35BAA0B33E9EB396F59CA838C0BA5CE6DC6315A3
KEYDIR := /etc/apt/keyrings
KEY    := $(KEYDIR)/packages.mozilla.org.asc
PINS   := /etc/apt/preferences.d/mozilla /etc/apt/preferences.d/firefox-ubuntu

FORCE ?=
export FORCE

.DEFAULT_GOAL := build
.PHONY: build install install-source uninstall status toolchain trust

build:
	@if [ -x /usr/bin/firefox ] && [ "$(FORCE)" != "1" ]; then \
		echo "firefox: present ($$(dpkg-query -W -f='$${Version}' firefox 2>/dev/null || echo unknown version))"; \
	else \
		echo "firefox: MISSING — installing the native deb via the Mozilla APT repo"; \
		bash -c 'test 0 = $$(id -u) || sudo -v' 2>/dev/null \
			|| { echo "firefox: needs the sudo grant (rerun: sudo -v, or make the call on a tty)" >&2; exit 2; }; \
		sudo install -d -m 0755 $(KEYDIR) \
			|| { echo "firefox: keyring dir FAILED" >&2; exit 1; }; \
		tmp=$$(mktemp); \
		if command -v curl >/dev/null 2>&1; then \
			curl -fsSL https://packages.mozilla.org/apt/repo-signing-key.gpg -o "$$tmp" \
				|| { echo "firefox: signing key download FAILED" >&2; exit 1; }; \
		elif command -v wget >/dev/null 2>&1; then \
			wget -qO "$$tmp" https://packages.mozilla.org/apt/repo-signing-key.gpg \
				|| { echo "firefox: signing key download FAILED" >&2; exit 1; }; \
		else \
			echo "firefox: neither curl nor wget present" >&2; exit 1; \
		fi; \
		gpg -n -q --import --import-options import-show "$$tmp" 2>/dev/null \
			| grep -q "$(FPR)" \
			|| { echo "firefox: signing key fingerprint MISMATCH — expected $(FPR); repo NOT added" >&2; exit 1; }; \
		sudo install -m 0644 "$$tmp" $(KEY) \
			|| { echo "firefox: keyring install FAILED" >&2; exit 1; }; \
		rm -f "$$tmp"; \
		major=$$(. /etc/os-release && printf %s "$$VERSION_ID" | cut -d. -f1); \
		if [ "$$major" -ge 26 ] 2>/dev/null; then \
			printf 'Types: deb\nURIs: https://packages.mozilla.org/apt\nSuites: mozilla\nComponents: main\nSigned-By: $(KEY)\n' \
				| sudo tee /etc/apt/sources.list.d/mozilla.sources >/dev/null; \
		else \
			printf 'deb [signed-by=$(KEY)] https://packages.mozilla.org/apt mozilla main\n' \
				| sudo tee /etc/apt/sources.list.d/mozilla.list >/dev/null; \
		fi \
			|| { echo "firefox: repo file write FAILED" >&2; exit 1; }; \
		printf 'Package: *\nPin: origin packages.mozilla.org\nPin-Priority: 1000\n' \
			| sudo tee /etc/apt/preferences.d/mozilla >/dev/null \
			|| { echo "firefox: mozilla pin write FAILED" >&2; exit 1; }; \
		printf 'Package: firefox\nPin: release o=Ubuntu\nPin-Priority: -1\n' \
			| sudo tee /etc/apt/preferences.d/firefox-ubuntu >/dev/null \
			|| { echo "firefox: ubuntu pin write FAILED" >&2; exit 1; }; \
		sudo apt-get update -qq || sudo apt-get update \
			|| { echo "firefox: apt update FAILED" >&2; exit 1; }; \
		if [ "$(FORCE)" = "1" ]; then \
			sudo apt-get install --reinstall -y firefox \
				|| { echo "firefox: reinstall FAILED" >&2; exit 1; }; \
		else \
			sudo apt-get install -y firefox \
				|| { echo "firefox: apt install FAILED" >&2; exit 1; }; \
		fi; \
		test -x /usr/bin/firefox \
			|| { echo "firefox: install FAILED (/usr/bin/firefox absent)" >&2; exit 1; }; \
		echo "firefox: installed ($$(dpkg-query -W -f='$${Version}' firefox 2>/dev/null))"; \
	fi

install install-source: build

uninstall:
	@bash -c 'test 0 = $$(id -u) || sudo -v' 2>/dev/null || exit 2
	@sudo apt-get remove --purge -y firefox >/dev/null 2>&1 || true; \
	sudo rm -f /etc/apt/sources.list.d/mozilla.list \
		/etc/apt/sources.list.d/mozilla.sources \
		/etc/apt/keyrings/packages.mozilla.org.asc \
		/etc/apt/preferences.d/mozilla \
		/etc/apt/preferences.d/firefox-ubuntu \
		&& echo "firefox: uninstalled (repo, key, pins removed)"

status:
	@if [ -x /usr/bin/firefox ]; then \
		echo "firefox: present ($$(dpkg-query -W -f='$${Version}' firefox 2>/dev/null || echo unknown version), native deb)"; \
	else \
		echo "firefox: MISSING (native deb absent — the wm.depends-style PATH check cannot see this: the stowed wrapper satisfies it)"; \
		exit 1; \
	fi

toolchain:
	@echo "firefox: this IS the system-class metapackage (native deb, not a build toolchain)"

trust:
	@echo "firefox: no trust needed"