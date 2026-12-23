#!/usr/bin/env bash

unset WAYLAND_DISPLAY
source ${HOME}/.exports
DISPLAY=$(on-deploy detect-server)
export DISPLAY

export local=${HOME}/.local/bin

# X DPI: WSLg reports its screen as 169mm x 127mm, which reads as ~384
# DPI; X11 apps that scale from the monitor's physical size (alacritty)
# then draw everything about 3.5x too large. This panel is a 27" 1440p
# (109 PPI) and 96 keeps 12pt at its conventional size. The value is the
# X_DPI record of doftiles.conf (`make configure` — "display DPI", or
# `on-deploy configure --dpi N`); unset or malformed means the 96 default.
# Idempotent: merged on every reload.
X_DPI=$(
    [ -r "${HOME}/.config/doftiles.conf" ] && . "${HOME}/.config/doftiles.conf" 2>/dev/null
    printf '%s' "${X_DPI:-96}"
)
case "$X_DPI" in ''|*[!0-9]*) X_DPI=96 ;; esac
echo "Xft.dpi: $X_DPI" | xrdb -merge 2>/dev/null || true

herb() {
    herbstclient "$@"
}

keyreg() {
    herb keybind "$@"
}

### MODS ###
Mod=Mod1            # Alt — primary mod inside Xephyr
ModShift=Mod1-Shift
ModCtrl=Mod1-Control

### SIZES ###
# resizestep: frame resizes (RESIZING below + the nav corner binds);
# nudgestep: fine window resizes. Both are FRACTIONS of the frame/
# monitor dimension (hlwm resize DIRECTION [FRACTIONDELTA]; for a
# focused FLOAT the delta is ignored — it grows toward the next edge).
# resize takes NO --level flag (that's focus/shift only).
resizestep=0.02
nudgestep=0.01

### REGISTER RELOAD ###
herb emit_hook reload
herb set_layout max
herb keyunbind --all

### SPAWN ENVIRONMENT ###
# hlwm's spawn env inherits the systemd default PATH, which lacks the
# nvm toolchain (herbstutil lives there and the hc_* helpers read WM
# state through it). Push the user node toolchain into the WM's spawn
# env explicitly — idempotent, nvm-version agnostic.
for _nvm_bin in "$HOME"/.config/nvm/versions/node/*/bin; do
    if [ -x "$_nvm_bin/herbstutil" ] && ! herbstclient getenv PATH | grep -qF "$_nvm_bin"; then
        herb setenv PATH "$_nvm_bin:$(herbstclient getenv PATH)"
    fi
done
# ~/.local/bin must be in the WM spawn env too: the helper scripts
# spawn through it, and rofi menu selections run via
# `setsid bash -c` resolving names through PATH. The systemd default
# PATH lacks it.
if ! herbstclient getenv PATH | tr ':' '\n' | grep -qxF "$HOME/.local/bin"; then
    herb setenv PATH "$HOME/.local/bin:$(herbstclient getenv PATH)"
fi

# Software-GL vars (wsl.sh exports) only apply to login shells; apps
# spawned BY the WM inherit the WM's env, which lacks them. On WSL the
# /dev/dri nodes are vgem (no real GPU), so hardware GL attempts fail —
# WebKit compositing crashes (luakit) and Firefox renders dead windows.
# Push the software-GL flags into the WM spawn env (same pattern as the
# PATH push above). Applied live on reload: setenv lands in the running
# WM's env, so spawned apps inherit without a full WM restart.
for _var in LIBGL_ALWAYS_INDIRECT LIBGL_ALWAYS_SOFTWARE GSK_RENDERER MESA_LOADER_DRIVER_OVERRIDE; do
    if [ -n "${!_var:-}" ]; then
        herb setenv "$_var" "${!_var}"
    fi
done

# WSLg graphics (same guard as the polkit/askpass routes): vgem offers
# NO Vulkan — force the GL gsk renderer so GTK4 apps stop erroring their
# vulkan probes on every spawn. GL goes HARDWARE through /dev/dxg
# (GALLIUM_DRIVER=d3d12, the WSLg GPU path). The old
# MESA_LOADER_DRIVER_OVERRIDE=llvmpipe is retired: it was the 2026-12-23
# DRI3-quieting move that also forsook the GPU (file-roller's purple
# window is not worth software GL).
if [ -d /mnt/wslg ]; then
    export GSK_RENDERER=gl
    herb setenv GSK_RENDERER gl
    if [ -e /dev/dxg ]; then
        export GALLIUM_DRIVER=d3d12
        herb setenv GALLIUM_DRIVER d3d12
    fi
fi

# The WM-env TERMINAL: exports.d feeds interactive shells only - the
# systemd-launched WM never sources it, so herbctl terminal fell back
# to its alacritty default. Exported HERE it reaches every hlwm spawn.
export TERMINAL="${TERMINAL:-alacritty}"
herb setenv TERMINAL "$TERMINAL"
