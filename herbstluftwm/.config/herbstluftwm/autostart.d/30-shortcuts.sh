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

# hlwmi operator gate (v0.2.1 — the suspension daemon):
# mod-p: suspend (the pause key)
# mod-o: toggle — hlwm focus (suspend ↔ unsuspend)
# mod-u: resume if suspended, status if not
# mod-n: dunst history-pop (was hlwm focus/status)
# mod-y: herbctl reload (was mod-u)
# the 2026-12 remap (the operator's spec, revised):
# mod-p: SUSPEND (the pause key)
keyreg $Mod-p           spawn ~/.local/bin/hlwm suspend
# mod-o: TOGGLE — the focus verb (suspend when unlocked, unsuspend when suspended)
keyreg $Mod-o           spawn ~/.local/bin/hlwm focus
# mod-u: RESUME if suspended, STATUS if not
keyreg $Mod-u           spawn sh -c '~/.local/bin/hlwm status | grep -q "locked: yes" && exec ~/.local/bin/hlwm resume || exec ~/.local/bin/hlwm status'
# mod-y: herbctl reload (the house reload)
keyreg $Mod-y           spawn ~/.local/bin/herbctl reload

( sleep 3; ~/.local/bin/hlwm status --quiet 2>/dev/null | grep -q "locked: yes" && exec ~/.local/bin/hlwm unsuspend ) &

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
# Mod-f = the FINDER (`herbctl find` — was on Mod-t): a needle
# resolves a TAG first (`use <needle>` focuses/creates a tag), any tag
# or window next; with no needle it walks the tags (the global window
# selector). (The float register — the former Mod-f body — moved to
# Mod-x; see below.)
keyreg $Mod-f               spawn ~/.local/bin/herbctl find

# zoom: the toggle for windows already in the float layer —
# cornered (a: the tiled press routes through the corner machine —
# the EXCLUSIVE-FOREGROUND add, same as Mod-x's lift and Mod-t's
# yank: the window takes the float session) -> maximize onto a
# <tag>-max tag (b) -> restore via hc_unmaximize (c) (the
# maximize/restore record-keeping stays in the hc_maximize/
# hc_unmaximize helpers, which remain on disk)
keyreg $ModCtrl-f          spawn ~/.local/bin/herbctl zoom

# ModShift-f: the fullscreen toggle — ATOMIC: the hlwm builtin attr
# (herbctl fullscreen was retired with the registry port)
keyreg $ModShift-f          attr clients.focus.fullscreen toggle

# Mod-x = the FLOAT register (`herbctl focus` — was Mod-f): the float
# TOGGLE: no floats -> the PSEUDO-FULLSCREEN LIFT (float + fill the
# TAG ROOT geometry, NOT the frame; the pre-lift float geometry is
# recorded to hlwm env and reverted on the unfloat); a focused float
# -> UNFLOAT it back to the tiling layer, reverting its floating size
# to the pre-lift record. Mod-t never un-floats (the yank machine's
# shrink-and-step-aside has no un-float leg; the register rebinds were:
# focus Mod-f -> Mod-x, its yank neighbour Mod-x -> Mod-t, the finder
# Mod-t -> Mod-f).
keyreg $Mod-x               spawn ~/.local/bin/herbctl focus
# ModShift-x: the SEND override (`herbctl yank --send`): the focused
# window DRAGGED to the previously-used tag (use_previous + bring);
# an empty source tag with no focused window opens the tag search
# (the Mod-f finder); a switch landing on a still-empty tag after
# the settle re-read does the same; a single tag (nothing was brought
# into view) hands off to `herbctl open` prefilled to `herbctl new
# tag ` (the create-a-tag palette — the name is required). It stays
# on the x-family (ModShift-t carries the second-frame launcher).
keyreg $ModShift-x          spawn ~/.local/bin/herbctl yank --send
# ModCtrl-d: the minimize machine — ATOMIC (see the keyreg below):
# empty focused frame -> the mod-g picker; else clients.focus.minimized.
# The close_or_remove-on-empty-frame targeting was the retired
# `minimize --focused` (the hc_minimize idiom).
# ModCtrl-d: the minimize machine — ATOMIC: an empty focused frame
# hands off to the mod-g picker (herbctl hidden); otherwise the hlwm
# builtin sets clients.focus.minimized (herbctl minimize was retired)
keyreg $ModCtrl-d           or , and . compare tags.focus.curframe_wcount = 0 . spawn ~/.local/bin/herbctl hidden , attr clients.focus.minimized true

# ModCtrl-z: on an ALREADY-FLOATING window — pin it to the top-left
# quadrant of the monitor (`herbctl corner`: the size BECOMES the
# quadrant, deco-aware, size-hint reconciled; no un-float, no layer
# change). From the TILING layer — the companion-float / recall
# machine (`herbctl unfocus`). The dispatch is the verb's exit
# status: corner GUARDED (a tiled client throws, exit 1) so the ||
# falls back — the read happens inside the verb at execution time,
# no branching script, no compare pre-read.
keyreg $ModCtrl-z           spawn sh -c "$local/herbctl corner || $local/herbctl unfocus"

#### LAUNCHERS ####
ROFITHEME=${HOME}/.config/rofi/launcher.rasi
APPLAUNCHER="${HOME}/.local/bin/herbctl launch"
SCREENSHOTTER="scrot"
APPSWITCHER="rofi -modi windowcd -show windowcd -theme ${ROFITHEME}"

# terminal - `herbctl new terminal` is the TERMINAL launcher (allocate
# AND focus; `add terminal` allocates without focus); the rofi WM
# command selector lives on $Mod-c (`herbctl open`)
keyreg $Mod-Return          spawn ~/.local/bin/herbctl new terminal

# Mod-t: the STEP-ASIDE register (`herbctl yank` — was Mod-x): a
# single-frame tag -> use_previous ONLY (any window count); a focused
# float -> QUARTER-SIZE + centered + hand focus to the tiling layer,
# NEVER un-floating; from tiling with floats -> focus the float layer
# and UN-FLOAT the first available window; from tiling without floats
# -> YANK (float + center in root + fit to the parent frame — the
# pseudo-fullscreen root fill is Mod-x's) or tidy the empty frame.
keyreg $Mod-t               spawn ~/.local/bin/herbctl yank

# tag switcher
keyreg $ModCtrl-t           spawn ~/.local/bin/polyframes tags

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
keyreg $ModShift-t          chain , spawn ~/.local/bin/herbctl new frame , spawn $TERMINAL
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
keyreg $ModShift-a           or . and , compare tags.focus.curframe_wcount gt 0 , chain ! split left ! focus left . spawn $APPLAUNCHER           # was Mod-Tab
# ModShift-b: open a split below (unconditional split bottom).
#
# ModCtrl-b: focus the frame below; when there is none, split below
# and call the tile register (herbctl tile).
keyreg $ModShift-b spawn ~/.local/bin/herbctl frame bottom
keyreg $ModCtrl-b spawn ~/.local/bin/herbctl shift down

keyreg $ModCtrl-a spawn ~/.local/bin/herbctl shift left
keyreg $ModCtrl-e spawn ~/.local/bin/herbctl shift right
# split-auto + the tile register: one verb now (the former
# `chain . split auto . spawn hc_tile` register)
keyreg $ModShift-e           spawn ~/.local/bin/herbctl split new

# split into direction
keyreg $Mod-v spawn ~/.local/bin/herbctl frame right --cycle
keyreg $Mod-b spawn ~/.local/bin/herbctl frame down
keyreg $ModCtrl-v spawn ~/.local/bin/herbctl frame right
