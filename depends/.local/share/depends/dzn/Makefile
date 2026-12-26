# dzn — TOOLCHAIN-CLASS METAPACKAGE: mesa's Vulkan driver for DXG
# (microsoft-experimental / former "dozen") — Vulkan ON the WSLg GPU(s)
# through /dev/dxg, the same paravirt interface the GL d3d12 driver
# already rides. Built from the version-matched Ubuntu mesa SOURCE
# package (apt source mesa) because Ubuntu resolute ships
# mesa-vulkan-drivers WITHOUT the microsoft-experimental driver.
#
# Post-build post-install, the loader sees (vulkaninfo --summary):
#   Microsoft Direct3D12 (NVIDIA GeForce RTX 4070)   [Dozen]
#   Microsoft Direct3D12 (Intel(R) UHD Graphics 630) [Dozen]
#
# Verified 2026-12-23: apiVersion 1.2.335, both adapters enumerate
# (WSLg's own gfxstream/venus transports do NOT function; dzn over
# /dev/dxg is the only GPU Vulkan route on WSL2).
#
# REDEPLOY: this adapter makes the build SELF-HEALING — after an OS
# reinstall, `make depends` reruns build (apt deps → apt source →
# meson → ninja install → ldconfig) with zero manual steps. The
# toolchain build needs the sudo grant; it is tty-gated like every
# adapter (make add-packages/configure flows).

DEPS     := meson ninja-build bison flex pkg-config libdrm-dev \
            libvulkan-dev libvkd3d-dev libwayland-dev wayland-protocols \
            libx11-dev libxcb1-dev libxext-dev libxfixes-dev \
            python3-mako python3-yaml
BUILD    := /tmp/mesa-dzn
MESACONF := -Dvulkan-drivers=microsoft-experimental -Dgallium-drivers= \
            -Degl=disabled -Dglx=disabled -Dplatforms=[] -Dllvm=disabled \
            -Dgbm=disabled -Dbuild-tests=false

FORCE ?=
export FORCE

ICD     := $(BUILD)/mesa-26.0.3/build-dzn/src/microsoft/vulkan/dzn_icd.x86_64.json
SO      := $(BUILD)/mesa-26.0.3/build-dzn/src/microsoft/vulkan/libvulkan_dzn.so

DEFAULT_GOAL := build
.PHONY: build deps install install-source uninstall status toolchain trust

deps:
	@bash -c 'test 0 = $$(id -u) || sudo -v' 2>/dev/null \
		|| { echo "dzn: needs the sudo grant (rerun: sudo -v, or make the call on a tty)" >&2; exit 2; }
	@sudo -n apt-get install -y $(DEPS) >/dev/null 2>&1 || \
		sudo apt-get install -y $(DEPS) || { echo "dzn: the apt deps FAILED" >&2; exit 1; }
	@sudo -n sh -c 'grep -rq "^deb-src " /etc/apt/sources.list.d/ /etc/apt/sources.list 2>/dev/null' || \
		sudo sh -c 'echo "deb-src http://archive.ubuntu.com/ubuntu $$(. /etc/os-release && printf %s $$VERSION_CODENAME) main" > /etc/apt/sources.list.d/deb-src.list'
	@sudo -n apt-get update -qq || sudo apt-get update -qq || true

build install-source:
	@if [ -f "$(SO)" ] && [ "$(FORCE)" != "1" ]; then \
		echo "dzn: built ($(SO) exists; FORCE=1 rebuilds)"; \
	else \
		$(MAKE) --no-print-directory -f .local/share/depends/dzn/Makefile deps || exit 1; \
		echo "dzn: apt source mesa (the installed lib version's source)..."; \
		mkdir -p $(BUILD) && cd $(BUILD) && rm -rf mesa-26.0.3 && apt-get source mesa \
			|| { echo "dzn: apt source FAILED (deb-src missing? run: make -C $$(cd $(BUILD)/.. && pwd)/.. 2>/dev/null; dzn deps ran above)" >&2; exit 1; }; \
		cd $(BUILD)/mesa-*/ && meson setup build-dzn $(MESACONF) \
			|| { echo "dzn: meson configure FAILED" >&2; exit 1; }; \
		ninja -C build-dzn || { echo "dzn: the build FAILED" >&2; exit 1; }; \
		echo "dzn: built"; \
	fi
	@cd $(BUILD)/mesa-*/build-dzn && ninja install >/dev/null 2>&1 && \
		ldconfig; echo "dzn: installed to /usr/local (ICD: /usr/local/share/vulkan/icd.d/dzn_icd*.json)"
	@test -f /usr/local/share/vulkan/icd.d/dzn_icd.x86_64.json \
		|| { echo "dzn: install FAILED (no ICD in /usr/local/share/vulkan)" >&2; exit 1; }

uninstall:
	@bash -c 'test 0 = $$(id -u) || sudo -v' 2>/dev/null || exit 2
	@sudo sh -c 'rm -f /usr/local/lib/x86_64-linux-gnu/libvulkan_dzn.so* \
		/usr/local/share/vulkan/icd.d/dzn_icd*.json && ldconfig' \
		&& echo "dzn: uninstalled (the /usr/local mesa overlays remain; rebuild to restore)"

status:
	@if [ -f /usr/local/share/vulkan/icd.d/dzn_icd.x86_64.json ] \
		&& command -v vulkaninfo >/dev/null 2>&1 \
		&& timeout 30 vulkaninfo --summary 2>/dev/null | grep -q "driverName.*= Dozen"; then \
		echo "dzn: present (GPU Vulkan via Dozen: $$(timeout 30 vulkaninfo --summary 2>/dev/null | grep -c 'driverName.*= Dozen') device(s))"; \
	else \
		echo "dzn: MISSING (vulkaninfo without a Dozen device)"; exit 1; \
	fi

toolchain:
	@echo "dzn: this IS the toolchain-class metapackage"

trust:
	@echo "dzn: no trust needed"
