# wsl — the WSL env fragment (dots/wsl metapackage; OPT-IN: the wsl
# package is deliberately NOT in stows.required — machines opt in with
# `make stow-wsl` and configure further per machine).
# Sourced by ~/.config/exports's exports.d loader in every shell on
# machines that stowed the package; guarded by check-wsl so a non-WSL
# host that opted in anyway stays clean.
if [ -x "$HOME/.local/bin/check-wsl" ] && "$HOME/.local/bin/check-wsl"; then
    # DISPLAY FALLBACK ONLY: localhost:0.0 when the shell has none.
    # An ALREADY-SET DISPLAY wins — the authoritative value is the one
    # check-x-server persisted to the user manager (it probes and finds
    # the live server, e.g. localhost:1.0 when :0 is bind-ghosted).
    # Overriding it here poisoned shells AND hlwm's autostart: every
    # herbstclient hung in SYN-SENT on a dead :0 (2026-12-01 outage).
    : "${DISPLAY:=localhost:0.0}"
    export DISPLAY
    # GL rendering: HARDWARE by default (DOTS_GL=hardware). WSLg exposes
    # the host GPU through /dev/dxg and mesa's d3d12 driver, so GL apps
    # (alacritty, chromium, gtk4) use the real GPU. `DOTS_GL=software`
    # in the environment restores the llvmpipe software path — the
    # setting that was unconditional in the VcXsrv era (no /dev/dri
    # there; hardware GL attempts crashed luakit and Firefox).
    # LIBGL_ALWAYS_INDIRECT deliberately NOT set: indirect GLX through
    # VcXsrv segfaults wgpu/glutin and WebKit GL paths (alacritty and
    # luakit die with SIGSEGV at startup). LIBGL_ALWAYS_SOFTWARE alone
    # routes through llvmpipe and works.
    if [ "${DOTS_GL:-hardware}" = "software" ]; then
        export LIBGL_ALWAYS_SOFTWARE=true
    else
        unset LIBGL_ALWAYS_SOFTWARE
    fi
    # GTK4's renderer (2026-12-23): the gsk VULKAN path probes the
    # /dev/dri vgem node and fails loudly on every GTK4 spawn
    # (file-roller: "DRI3 error", "freedreno tu_knl", "anv renderD128")
    # before falling back to GL. Force the GL renderer — WSLg exposes
    # Vulkan nowhere; the DRI3 probe noise dies with the vulkan attempt.
    # GL itself routes HARDWARE through /dev/dxg — GALLIUM_DRIVER=d3d12
    # renders on the real Windows GPU (verified: "D3D12 (Intel UHD
    # 630)" on WS-MINIFRIDGE); guarded on /dev/dxg so machines without
    # it fall back to the loader's choice.
    export GSK_RENDERER=gl
    if [ -e /dev/dxg ]; then
        export GALLIUM_DRIVER=d3d12
    fi
    # Firefox GPU path: WebRender over X11 EGL — verified alive with
    # software GL (WebRender falls back to SWGL when EGL has no GPU).
    export MOZ_WEBRENDER=1
    export MOZ_X11_EGL=1
    # Gecko X11 input: use the XInput2 extension (touchpad smooth
    # scrolling / touch events). Standard dotfiles convention; pairs
    # with dom.w3c_touch.events.enabled in the profile prefs.js.
    export MOZ_USE_XINPUT2=1
    # X11 ONLY: WSLg's Wayland socket belongs to its own Weston — a GTK
    # app that sees WAYLAND_DISPLAY renders there, outside herbstluftwm.
    export GDK_BACKEND=x11
    unset WAYLAND_DISPLAY
    # BROWSER -> the runtime-conditional wrapper (dots/wsl)
    export BROWSER="firefox"
    # Allows VS Code usage within the X11
    export DONT_PROMPT_WSL_INSTALL=true
    # X-Generic: keep xdg-open OFF its WSL branch. With
    # XDG_CURRENT_DESKTOP empty, xdg-open (xdg-utils >= 1.2) detects
    # the WSL kernel (/proc/version microsoft) + explorer.exe on PATH
    # and routes EVERY open through `explorer.exe <wslpath>` — the
    # Windows side, which knows nothing of the FreeDesktop mime
    # associations (a .deb opened by the file manager/xdg-open never
    # reached gdebi). X-Generic is the menu-spec-recognized value that
    # maps to xdg-open's `generic` DE — the mimeapps.list-correct path
    # (file manager -> xdg-open -> gdebi.desktop -> gdebi-gtk).
    # This is a REAL Linux GUI session (herbstluftwm on VcXsrv); the
    # Windows interop stays available through BROWSER's wrapper.
    export XDG_CURRENT_DESKTOP=X-Generic
fi
