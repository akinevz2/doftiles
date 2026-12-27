# shortcuts.sh — the COMMAND shortcuts: notification keys + the hlwmi
# operator gate, launchers, window management (float/yank/vanish),
# framing (split/frame) and close/quit.

# ==== notifications — dunst ====
# The old dunst_keybinds fragment is folded here (across 2026 as an
# unsourced leftover since the keys.d merge — grave bindings live here
# again). 2026-11 muscle-memory remap: mod-comma SHOWS a notification
# (history pop), mod-period HIDES the current one, mod-n opens the
# context menu, modctrl-n triggers the action. modctrl-d stays
# dismiss-all; modshift-n keeps the paced pop-all.
# dunst history is LIFO: repeated mod-comma pops go older — the
# "previous notification" navigation. There is no dunstctl API to
# detect whether a history popup is open, so no conditional rebinding.
keyreg $Mod-grave       spawn dunstctl history-pop
keyreg $Mod-numbersign  spawn dunstctl close
keyreg $ModCtrl-grave   spawn dunstctl context
keyreg Ctrl-Shift-space spawn dunstctl close-all
keyreg Ctrl-Shift-grave spawn pause_notification_toggle

# mod-period: TRIGGER the current notification's action (the click
# equivalent — the track notifications' recovery)
keyreg $Mod-period      spawn dunstctl action
# mod-comma: dismiss ONE (the current notification)
keyreg $Mod-comma       spawn dunstctl history-pop
# mod-i: dunst context actions (the notification's action menu)
keyreg $Mod-i           spawn dunstctl context
# mod-m: dismiss ALL
keyreg $Mod-m           spawn dunstctl close-all
# mod-n: dunst history-pop (the peek)
keyreg $Mod-n           spawn dunstctl close

# mod-c: the WM command selector (the dynamic rofi palette)
keyreg $Mod-c           spawn ~/.local/bin/herbctl open

# hlwmi operator gate (v0.2.1 — the suspension daemon): TEMP DISABLED
# (the "temp disable of hlwmi" commit) — mod-p = suspend, mod-o =
# the focus toggle, the shift-u resume/status toggle, and the boot
# auto-unsuspend hook all commented out; re-enable on demand.
# mod-p: suspend (the pause key)
# mod-o: toggle — hlwm focus (suspend ↔ unsuspend)
# the 2026-12 remap (the operator's spec, revised):
# mod-p: SUSPEND (the pause key)
# keyreg $Mod-p           spawn ~/.local/bin/hlwm suspend
# mod-o: TOGGLE — the focus verb (suspend when unlocked, unsuspend when suspended)
# keyreg $Mod-o           spawn ~/.local/bin/hlwm focus
# mod-u: the UNFOCUS machine (the companion float) — ModShift-u takes
# the RESUME/STATUS toggle it displaces.
keyreg $Mod-u           spawn ~/.local/bin/herbctl unfocus
# ModShift-u: RESUME if suspended, STATUS if not (TEMP DISABLED)
# keyreg $ModShift-u      spawn sh -c '~/.local/bin/hlwm status | grep -q "locked: yes" && exec ~/.local/bin/hlwm resume || exec ~/.local/bin/hlwm status'
# mod-y: the YANK register (herbctl yank) — the reload survives on
# ModShift-r.
keyreg $Mod-y           spawn ~/.local/bin/herbctl yank

# ( sleep 3; ~/.local/bin/hlwm status --quiet 2>/dev/null | grep -q "locked: yes" && exec ~/.local/bin/hlwm unsuspend ) &

keyreg $Mod-semicolon 	spawn ~/.local/bin/herbctl remove --free

# Mod-q: the LAYERED CLOSE — the bare body of `herbctl remove` (the
# $Mod-q machine migrated home from `vanish --force`, which it was):
# a floating window closes; the frame holds windows -> the frame's
# window closes; the frame is empty -> the frame removes; the frame
# AND tag are empty -> use_previous + the tag removes. The targeted
# legs ride on the verb: --wid (the cascade on an explicit window),
# --from-view/-F (the targeted minimize), --dismiss/-d (the toggle).
keyreg $Mod-q spawn ~/.local/bin/herbctl remove

# Mod-z: the glance-clock toggle (dclock, floating layer, bottom-right)
keyreg $Mod-z spawn ~/.local/bin/hc_time-toggle

# mod-g: the hidden-window picker (peek floats; when the floating
# layer is empty — or every float is hidden — it offers the hidden
# windows via the rofi picker: none -> the all-but-focused windows
# switcher, exactly one -> revealed directly, more -> the
# hidden-windows menu). The picker also serves the other callers (the
# empty-frame hand-off in ModCtrl-d, the clickmap A1).
keyreg $Mod-g               spawn ~/.local/bin/herbctl hidden

# (ModCtrl-t = the tag switcher, registered down in LAUNCHERS — the
# original autostart registered BOTH `herbctl tile` and `polyframes
# tags` on it; hlwm keeps the LAST registration, so the switcher was
# the effective bind and tile lives on ModCtrl-Return.)

# quick float toggle for the focused window: floated windows are
# centered inside their focused frame (visual float indicator);
# pressing again focuses the tiling layer — no un-float (un-float
# happens from the tiling side: an empty focused frame pulls the
# first float in)
# (the full state machine lives in `herbctl focus` — the hc_focus
# script stays on disk as a legacy shim, no keybind calls it.
# Mod-f = the COMPANION FLOAT (the unfocus machine): leave the float
# layer / create it — a focused float un-floats into an empty focused
# frame, else focus hands to the tiling layer; from tiling, the
# focused window becomes a small top-left companion float (or a
# pre-existing float is recalled). (The FINDER — `herbctl find` —
# retired from this register: it stays reachable through the Mod-index
# word machine and the send/create handoffs).
# Mod-f = the FLOAT-FOCUS register (`herbctl lift` — the retired
# `focus` verb's machine: a float lifts + fills; a focused float
# returns to the tiling layer with its pre-lift record). Mod-u
# carries the UNFOCUS machine (the leave/create-the-float-layer
# toggle).
keyreg $Mod-f               spawn ~/.local/bin/herbctl lift

# zoom: the toggle for windows already in the float layer —
# cornered (a: the tiled press routes through the corner machine —
# the EXCLUSIVE-FOREGROUND add, same as Mod-x's lift and ModShift-x's
# yank: the window takes the float session) -> maximize onto a
# <tag>-max tag (b) -> restore via hc_unmaximize (c) (the
# maximize/restore record-keeping stays in the hc_maximize/
# hc_unmaximize helpers, which remain on disk)
keyreg $ModCtrl-f          spawn ~/.local/bin/herbctl zoom

# ModShift-f: the fullscreen toggle — ATOMIC: the hlwm builtin attr
# (herbctl fullscreen was retired with the registry port)
keyreg $ModShift-f          attr clients.focus.fullscreen toggle

# the REGISTER REWIND (the o/s/t shuffle): the FLOAT register (the
# lift/un-float toggle — the pseudo-fullscreen lift floats + fills, a
# focused float returns to the tiling layer with its pre-lift record)
# lives on Mod-s (and the companion float on Mod-f); the YANK register
# (the step-aside machine) took ModShift-x. Mod-t carries the SEND
# override; Mod-x keeps the LIFT. (The float-register `herbctl focus`
# is off the keybind surface since Mod-s became the hc_south traversal
# — the verb stays callable.)
# Mod-s: the hc_south traversal (the Mod-e contraversal) — the empty
# frame removed, the singleton edge frame removed, the frame below
# focused, a non-max layout folded to max, else the tabs cycling
# opposite to Mod-w.
keyreg $Mod-s               spawn ~/.local/bin/hc_south
# Mod-x: the YANK register (the step-aside machine).
keyreg $Mod-x               spawn ~/.local/bin/herbctl yank
# ModShift-x: the SEND override (`herbctl yank --send`): the focused
# window DRAGGED to the previously-used tag (use_previous + bring).
# Mod-t: the SECOND-FRAME TERMINAL — split a frame when the focused
# one holds a window, then the terminal opens into the fresh frame.
keyreg $ModShift-x          spawn ~/.local/bin/herbctl yank --send
keyreg $Mod-t               chain , spawn ~/.local/bin/herbctl new frame , spawn $TERMINAL
keyreg $ModShift-e          or , shift right , focus --level=frame right , chain . split right . shift right
# ModShift-e: the CLIENT-SHIFT pair (the ModShift-w mirror to the
# right): shift the focused client right into the frame right; else
# the focus walks right; else split RIGHT and shift the client into
# it. (Was `herbctl split new`; the ModCtrl-e/ModCtrl-b machines stay
# the herbctl-native variants.)
keyreg $ModShift-s          or , shift down , focus --level=frame down , chain . split bottom . shift down
# ModShift-s: the SOUTH mirror (the ModShift-w shape downward): shift
# the focused client down, else the frame below, else split BOTTOM and
# shift.
# Mod-e: the EXTRACT machine (hc_extract) — a frame right takes the
# focus; a max frame at the LAST index explodes (the auto split + the
# focused client tiled into it); else the frame below; else
# cycle_frame -1.
keyreg $Mod-e               spawn ~/.local/bin/hc_extract
# ModCtrl-d: the minimize machine — ATOMIC (see the keyreg below):
# empty focused frame -> the mod-g picker; else clients.focus.minimized.
# The close_or_remove-on-empty-frame targeting was the retired
# `minimize --focused` (the hc_minimize idiom).
# ModCtrl-d: the minimize machine — ATOMIC: an empty focused frame
# hands off to the mod-g picker (herbctl hidden); otherwise the hlwm
# builtin sets clients.focus.minimized (herbctl minimize was retired)
keyreg $ModCtrl-d           or , and . compare tags.focus.curframe_wcount = 0 . spawn ~/.local/bin/herbctl hidden , attr clients.focus.minimized true

# ModCtrl-z: the ZOOM register (the toggle for windows already in the
# float layer — cornered -> maximize onto a <tag>-max tag -> restore;
# Mod-f's lift and the float family own the rest). (The corner machine
# is off the keybind surface since the move — `herbctl corner` stays
# callable.)
keyreg $ModCtrl-z           spawn ~/.local/bin/herbctl zoom

#### LAUNCHERS ####
ROFITHEME=${HOME}/.config/rofi/launcher.rasi
APPLAUNCHER="${HOME}/.local/bin/herbctl launch"
SCREENSHOTTER="scrot"
APPSWITCHER="rofi -modi windowcd -show windowcd -theme ${ROFITHEME}"

# terminal - `herbctl new terminal` is the TERMINAL launcher (allocate
# AND focus; `add terminal` allocates without focus); the rofi WM
# command selector lives on $Mod-c (`herbctl open`)
keyreg $Mod-Return          spawn ~/.local/bin/herbctl new terminal

# ModShift-t: the TAGSPACE (polyframes tags — the ModCtrl-t tenant
# moved to the Shift register); ModCtrl-t carries the TILE.
keyreg $ModShift-t          spawn ~/.local/bin/polyframes tags

# ModCtrl-Return: tile the launcher's window into a new frame (the
# split-launch machine retired — `herbctl tile` allocates the frame
# and brings the window in)
keyreg $ModCtrl-Return     spawn ~/.local/bin/herbctl tile

keyreg $ModShift-Return      spawn $APPLAUNCHER
# ModCtrl-g: the same app launcher, on the un-shifted register (the
# rofi app menu — the plainest launcher key in the set)
keyreg $ModCtrl-g           spawn $APPLAUNCHER
# ModShift-o: the mirror of ModCtrl-g — the o-register carried only
# the focus verb (Mod-o), the launcher rides the shifted variant
keyreg $ModShift-o          spawn $APPLAUNCHER

# shift-t opens a second frame only when the focused one already holds
# a window; an empty frame stays as is and the terminal opens into it
# shift-t's old second-frame chain moved to Mod-t; the plain TILE
# lives on ModCtrl-t (a ModCtrl-Return duplicate — kept until the
# Return pair is reviewed).
keyreg $ModCtrl-t           spawn ~/.local/bin/herbctl tile
# shift-g: the FILE BROWSER (NEMO, detached via the WM — the
# hc_filemanager helper; nemo reuses its running instance over D-Bus)
keyreg $ModShift-g          spawn ~/.local/bin/hc_filemanager

# applauncher
keyreg $ModCtrl-w           or . and , compare tags.focus.curframe_wcount gt 0 , spawn $APPSWITCHER . close_or_remove         # was Mod-Tab

# CLOSE OR QUIT WM
# ModShift-q: the targeted kill — xkill, the twin of ModCtrl-q (the old
# remove --tiling binding died in the rewire; the layered close is
# Mod-q's — the bare `herbctl remove` body).
keyreg $ModShift-q          spawn ~/.local/bin/herbctl xkill
keyreg $ModCtrl-q           spawn ~/.local/bin/herbctl xkill
keyreg $ModShift-r          reload

# WINDOWING
keyreg $Mod-a spawn ~/.local/bin/herbctl frame left
keyreg $ModShift-a             or . and , compare tags.focus.curframe_wcount gt 0 , chain ! split left ! focus left . spawn $APPLAUNCHER
# ModShift-b: open a split below (unconditional split bottom).
#
# ModCtrl-b: focus the frame below; when there is none, split below
# and call the tile register (herbctl tile).
keyreg $ModShift-b spawn ~/.local/bin/herbctl frame bottom
keyreg $ModCtrl-b spawn ~/.local/bin/herbctl shift down

# ModShift-a: the split-left LAUNCHER (the a-pair settled back: the
# launcher on the Shift register, the client-shift on ModCtrl-a).
keyreg $ModShift-a             or . and , compare tags.focus.curframe_wcount gt 0 , chain ! split left ! focus left . spawn $APPLAUNCHER
# ModCtrl-a: the SHIFT-LEFT machine (`herbctl shift left` = shift,
# else focus left, else split left + shift) — the mirror of
# ModCtrl-e's shift-right.
keyreg $ModCtrl-a spawn ~/.local/bin/herbctl shift left
keyreg $ModCtrl-e spawn ~/.local/bin/herbctl shift right
# split-auto + the tile register: one verb now (the former
# `chain . split auto . spawn hc_tile` register)

# split into direction
keyreg $Mod-v spawn ~/.local/bin/herbctl frame right --cycle
keyreg $Mod-b spawn ~/.local/bin/herbctl frame down
keyreg $ModCtrl-v spawn ~/.local/bin/herbctl frame right
