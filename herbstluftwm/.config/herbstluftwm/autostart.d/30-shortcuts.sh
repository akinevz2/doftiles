# shortcuts.sh — command shortcuts: notifications, launchers, window
# management, framing and close/quit.

# ==== notifications — dunst ====
# history is LIFO: repeated mod-comma pops go older; no dunstctl API
# detects an open history popup, so the bindings stay unconditional.
keyreg $Mod-grave       spawn dunstctl history-pop
keyreg $Mod-numbersign  spawn dunstctl close
keyreg $ModCtrl-grave   spawn dunstctl context
keyreg Ctrl-Shift-space spawn dunstctl close-all
keyreg Ctrl-Shift-grave spawn pause_notification_toggle

# mod-period: trigger the current notification's action (the click equivalent)
keyreg $Mod-period      spawn dunstctl action
# mod-comma: dismiss one via history-pop
keyreg $Mod-comma       spawn dunstctl history-pop
# mod-i: the notification's context actions
keyreg $Mod-i           spawn dunstctl context
# mod-m: dismiss all
keyreg $Mod-m           spawn dunstctl close-all
# mod-n: history-pop (the peek)
keyreg $Mod-n           spawn dunstctl close

# mod-c: the WM command selector (rofi palette)
keyreg $Mod-c           spawn ~/.local/bin/herbctl open

# hlwmi operator gate — TEMP DISABLED; dead bindings kept, re-enable on demand
# mod-p: SUSPEND (the pause key)
# keyreg $Mod-p           spawn ~/.local/bin/hlwm suspend
# mod-o: TOGGLE — suspend when unlocked, unsuspend when suspended
# keyreg $Mod-o           spawn ~/.local/bin/hlwm focus
keyreg $Mod-u           spawn ~/.local/bin/herbctl unfocus
# ModShift-u: RESUME if suspended, STATUS if not (TEMP DISABLED)
# keyreg $ModShift-u      spawn sh -c '~/.local/bin/hlwm status | grep -q "locked: yes" && exec ~/.local/bin/hlwm resume || exec ~/.local/bin/hlwm status'
# mod-y: the yank register
keyreg $Mod-y           spawn ~/.local/bin/herbctl yank

# ( sleep 3; ~/.local/bin/hlwm status --quiet 2>/dev/null | grep -q "locked: yes" && exec ~/.local/bin/hlwm unsuspend ) &

keyreg $Mod-semicolon 	spawn ~/.local/bin/herbctl remove --free

# Mod-q: the layered close (herbctl remove body: window -> frame -> tag cascade)
keyreg $Mod-q spawn ~/.local/bin/herbctl remove

# Mod-z: the glance-clock toggle (dclock, floating layer, bottom-right)
keyreg $Mod-z spawn ~/.local/bin/hc_time-toggle

# mod-g: the hidden-window picker (floats first; hidden/switcher menus behind)
keyreg $Mod-g               spawn ~/.local/bin/herbctl hidden

# Mod-f: the lift/un-lift float toggle (herbctl lift)
keyreg $Mod-f               spawn ~/.local/bin/herbctl lift

# ModCtrl-f: the zoom toggle for float-layer windows (corner -> maximize tag -> restore)
keyreg $ModCtrl-f          spawn ~/.local/bin/herbctl zoom

# ModShift-f: the fullscreen toggle (hlwm builtin attr, atomic)
keyreg $ModShift-f          attr clients.focus.fullscreen toggle

# Mod-s: the hc_south traversal (Mod-e's contraversal)
keyreg $Mod-s               spawn ~/.local/bin/hc_south
# Mod-x: the step-aside machine (yank)
keyreg $Mod-x               spawn ~/.local/bin/herbctl yank
# ModShift-x: yank --send — drag the focused window to the previously-used tag
keyreg $ModShift-x          spawn ~/.local/bin/herbctl yank --send
# Mod-t: second-frame terminal — split when the focused frame holds a window
keyreg $Mod-t               chain , spawn ~/.local/bin/herbctl new frame , spawn $TERMINAL
keyreg $ModShift-e          or , shift right , focus --level=frame right , chain . split right . shift right
# ModShift-e: shift the client right, else walk focus right, else split right + shift
# ModShift-s: shift the client down, else focus below, else split bottom + shift
keyreg $ModShift-s          or , shift down , focus --level=frame down , chain . split bottom . shift down
# Mod-e: hc_extract — split, tab-cycle right, explode at the last index, else cycle_frame (wraps)
keyreg $Mod-e               spawn ~/.local/bin/hc_extract
# ModCtrl-d: minimize — an empty focused frame hands to the picker; else sets minimized
keyreg $ModCtrl-d           or , and . compare tags.focus.curframe_wcount = 0 . spawn ~/.local/bin/herbctl hidden , attr clients.focus.minimized true

# ModCtrl-z: the zoom register (the float-layer toggle twin of ModCtrl-f)
keyreg $ModCtrl-z           spawn ~/.local/bin/herbctl zoom

#### LAUNCHERS ####
ROFITHEME=${HOME}/.config/rofi/launcher.rasi
APPLAUNCHER="${HOME}/.local/bin/herbctl launch"
SCREENSHOTTER="scrot"
APPSWITCHER="rofi -modi windowcd -show windowcd -theme ${ROFITHEME}"

# Mod-Return: the terminal launcher (herbctl new terminal — allocates AND focuses)
keyreg $Mod-Return          spawn ~/.local/bin/herbctl new terminal

# ModShift-t: the tagspaces (polyframes tags); ModCtrl-t carries the tile
keyreg $ModShift-t          spawn ~/.local/bin/polyframes tags

# ModCtrl-Return: tile the window into a new frame (herbctl tile)
keyreg $ModCtrl-Return     spawn ~/.local/bin/herbctl tile

keyreg $ModShift-Return      spawn $APPLAUNCHER
# ModCtrl-g: the app launcher (rofi menu — the plainest launcher key)
keyreg $ModCtrl-g           spawn $APPLAUNCHER
# ModShift-o: the launcher mirror of ModCtrl-g
keyreg $ModShift-o          spawn $APPLAUNCHER

# ModCtrl-t: tile (a ModCtrl-Return duplicate — kept until the Return pair is reviewed)
keyreg $ModCtrl-t           spawn ~/.local/bin/herbctl tile
# ModShift-g: the file browser (NEMO, detached via the WM; reuses its D-Bus instance)
keyreg $ModShift-g          spawn ~/.local/bin/hc_filemanager

# applauncher
keyreg $ModCtrl-w           or . and , compare tags.focus.curframe_wcount gt 0 , spawn $APPSWITCHER . close_or_remove         # was Mod-Tab

# CLOSE OR QUIT WM
# ModShift-q / ModCtrl-q: the targeted kill (the xkill twin pair)
keyreg $ModShift-q          spawn ~/.local/bin/herbctl xkill
keyreg $ModCtrl-q           spawn ~/.local/bin/herbctl xkill
keyreg $ModShift-r          reload

# WINDOWING
keyreg $Mod-a spawn ~/.local/bin/herbctl frame left
keyreg $ModShift-a             or . and , compare tags.focus.curframe_wcount gt 0 , chain ! split left ! focus left . spawn $APPLAUNCHER
# ModShift-b: open an unconditional split below
keyreg $ModShift-b spawn ~/.local/bin/herbctl frame bottom
# ModCtrl-b: shift down — focus the frame below, else split below + tile
keyreg $ModCtrl-b spawn ~/.local/bin/herbctl shift down

# ModShift-a: the split-left launcher (a-pair: launcher on Shift, client-shift on Ctrl)
# (duplicate registration kept above — hlwm keeps the last)
keyreg $ModShift-a             or . and , compare tags.focus.curframe_wcount gt 0 , chain ! split left ! focus left . spawn $APPLAUNCHER
# ModCtrl-a: shift left (else focus left, else split left + shift)
keyreg $ModCtrl-a spawn ~/.local/bin/herbctl shift left
keyreg $ModCtrl-e spawn ~/.local/bin/herbctl shift right

# split into direction
keyreg $Mod-v spawn ~/.local/bin/herbctl frame right --cycle
keyreg $Mod-b spawn ~/.local/bin/herbctl frame down
keyreg $ModCtrl-v spawn ~/.local/bin/herbctl frame right