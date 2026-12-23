# services.sh — the per-reload service chain: the panel, the input
# remap, the session snapshot, and the reload-completed housekeeping.
# `unlock` runs last (it is the WM's "transaction committed" marker).

### PANEL ###
# kill stale panel processes from a previous session; the polywins
# hook listener exits with polybar (it is a child process)
herb spawn ${HOME}/.local/bin/polyctl reload

### INPUT REMAP ###
xmodmap -e "keycode 20 = minus underscore backslash bar backslash bar"

### THE NESTED DISPLAY AT LAUNCH ###
# ONE apply (no loops): the wanted size (pinned to the manager env by
# xwayland's nested-display-pin) is issued once at launch — the gate's
# event waiter already made it settle for most spawns; this call is the
# safety for the gate-timeout path (it is a no-op when already matched).
"$HOME/.local/bin/nested-display-apply" >/dev/null 2>&1 || true

### SESSION SNAPSHOT ###
# run on every autostart pass (fresh start AND reload): refresh the
# title→tag cache. The script keeps the previous session's file when it
# captures zero clients, so a fresh WM start (empty before clients map
# back in) never wipes the last session's roster — inspect it after a
# reboot with `hc_save-context print`.
"$HOME/.local/bin/hc_save-context" >/dev/null

### RELOAD DETECTION HOOK ###
# Check if this is a fresh start or a reload.
# If reload detected, notify via dunst and print the reminders.
STATUS=$(hc_reload_hook)
if [ "$STATUS" = "reload" ]; then
    # Reload detected — wm survived, autostart re-running
    hc_notify -a "herbstluftwm" -u normal -t 2000 "herbstluftwm reloaded" "autostart completed"
    # Print all reminder notifications
    ~/.local/bin/dunst_print-reminders
fi

### COMMIT THE TRANSACTION ###
# unlock, just to be sure
herb unlock
