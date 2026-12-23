# theme.sh — colors/decorations/wallpaper: the sibling "theme" script
# applies only on a fresh WM start (guarded by a persistent hlwm env
# flag) and exits immediately on reloads, so reloading this autostart
# never re-sets decorations (no theme jitter).
"$HOME/.local/bin/hc_reload-theme"
