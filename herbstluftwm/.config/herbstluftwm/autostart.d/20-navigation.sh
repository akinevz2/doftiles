# navigation.sh — herbst_nav/nav/focus: window/tag focus, cycling, tag
# spaces, window movement and frame navigation.

# was $ModAlt-Tab → now Alt+Shift+`
# ModCtrl-c: the rotate complement (ModCtrl-r) — --smart reverses
# the rotate condition: rotate trees >= 3 frames (the exact complement
# of the auto-mode <3 threshold), cycle BACKWARDS below it (frames
# when >1, windows on a single frame). herbctl >= 1.3.0.
keyreg $ModCtrl-c spawn ~/.local/bin/herbctl rotate --smart

keyreg $Mod-w spawn ~/.local/bin/herbctl jump forward
# Mod-w: the PRIME jump-forward machine — leave the floating layer,
# then intra-frame cycle +1, inter-frame navigation (frame up), the
# bare cycle_frame fallback last. Focus-only, never layout
# modification.

# ModShift-w: mirror of Mod-w's register — the shift-up ladder: first
# tries shifting the window up (--level=all); when there is
# nothing above, with >1 window in the focused frame it cycles -1,
# otherwise it tries cycle_frame, then falls through to rotating the
# frame tree.
keyreg $ModShift-w spawn ~/.local/bin/herbctl shift up

keyreg $ModShift-s spawn ~/.local/bin/herbctl shift down

keyreg $ModShift-d spawn ~/.local/bin/herbctl jump dedeck

keyreg $Mod-d spawn ~/.local/bin/herbctl jump deck

# FOCUS — swapped (2026-12): hjkl now traverses ALL frames/layers
# (the --level=all focus); arrows navigate VISIBLE objects first
# (external-only frame swaps win over intra-frame cycling —
# default_direction_external_only makes the bare `focus <dir>` jump
# frames only; the --level=all fallback cycles within the frame only
# when no frame lies in the direction). Directions unchanged on both sets.
keyreg $Mod-h                   focus --level=all left

keyreg $Mod-j                   focus --level=all down

keyreg $Mod-k                   focus --level=all up

keyreg $Mod-l                   focus --level=all right

keyreg $Mod-Left                or . focus left . focus --level=all left

keyreg $Mod-Down                or . focus down . focus --level=all down

keyreg $Mod-Up                  or . focus up . focus --level=all up

keyreg $Mod-Right               or . focus right . focus --level=all right

# SHIFT windows — Alt+Ctrl+arrows and Alt+Ctrl+hjkl
# (hjkl slot freed up by dropping the old focus aliases)
keyreg $ModCtrl-h               shift --level=all left

keyreg $ModCtrl-j               shift --level=all down

keyreg $ModCtrl-k               shift --level=all up

keyreg $ModCtrl-l               shift --level=all right

keyreg $ModCtrl-Left            or . shift --level=frame left . shift --level=all left

keyreg $ModCtrl-Down            or . shift --level=frame down . shift --level=all down

keyreg $ModCtrl-Up              or . shift --level=frame up . shift --level=all up

keyreg $ModCtrl-Right           or . shift --level=frame right . shift --level=all right

# tagspace (hlwm tag) cycling — the brackets hop to the next/prev
# POPULATED tag (empty tags are skipped; tags visible on another
# monitor stay skipped, the old --skip-visible semantics). The walker
# is `herbctl jump prev|next` (the hc_tag-cycle reference
# implementation, ported); use_index would step through empty tags too.
keyreg $Mod-bracketleft     spawn ~/.local/bin/herbctl jump prev
keyreg $Mod-bracketright    spawn ~/.local/bin/herbctl jump next

# window cycling — moved to the shifted brackets
keyreg $ModShift-bracketleft    cycle_monitor --skip-invisible -1
keyreg $ModShift-bracketright   cycle_monitor --skip-invisible +1

# move the focused window to the previous/next tag by index
# (move_index takes the same -1/+1 relative index as use_index)
keyreg $ModCtrl-bracketleft     use_index -1
keyreg $ModCtrl-bracketright    use_index +1

# the INDEX TAGS: Mod-1..9,0 the NAMED tag palette (hc_find-index —
# `herbctl open -w "herbctl" "find "`: the find verb's objects
# complete, a typed tag name creates-or-jumps it); ModShift-1..9,0 TAG
# the focused window to that index WITHOUT moving the view
# (hc_uptag-index); ModCtrl-1..9,0 MOVE the window there AND follow
# the focus (hc_move-index — move_index; use_index, no allocation);
# the uptag's MISSING-index case falls to the create-by-name flow
# (`herbctl open -w herbctl find <index>t-`, the tag-prefilled word
# machine). The dispatch is runtime (herbstclient reads the tag list
# each press): the tag list is never frozen at autostart time.
index_keys_i=0
for index_key in 1 2 3 4 5 6 7 8 9 0; do
    keyreg "$Mod-$index_key" spawn ~/.local/bin/hc_find-index "$((index_keys_i + 1))"
    keyreg "$ModShift-$index_key" spawn ~/.local/bin/hc_uptag-index "$((index_keys_i + 1))"
    keyreg "$ModCtrl-$index_key" spawn ~/.local/bin/hc_move-index "$((index_keys_i + 1))"
    index_keys_i=$((index_keys_i + 1))
done

# the corrected-invariant backward cycle (the former herbctl-nav-cycle
# get-south register): a single root child or a max frame PREFERS
# cycle over cycle_frame (the backward layered machine); multiple
# root children on a non-max frame PREFERS cycle_frame over cycle.
# (The explode machine was overloaded into Mod-e.)
# The floating branch: `attr tags.focus.floating_focused true` focuses
# the floating layer AND doubles as the "are there (non-minimized)
# floats" conditional — it fails on an empty floating layer, falling
# through to the alternatives (the failure is quieted in the
# hc_send-error-daemon's QUIET_MATCH).
keyreg $ModShift-w spawn ~/.local/bin/herbctl jump south

# ModShift-r: rotate the tree (>3 frames) or cycle frames forward; on
# a single frame it cycles windows in the opposite direction of
# ModShift-w.
keyreg $ModCtrl-r spawn ~/.local/bin/herbctl rotate

keyreg $Mod-e spawn ~/.local/bin/herbctl jump backward
# Mod-e: the OVERLOADED explode — explodeFrame's prime implementation
# on non-max frames AND on a solo frame (a solo max frame explodes:
# the second frame spawns); a max tag with MULTIPLE frames traverses
# (cycle_frame -1).

# RESIZING

keyreg $ModShift-h          resize left +$resizestep
keyreg $ModShift-j          resize down +$resizestep
keyreg $ModShift-k          resize up +$resizestep
keyreg $ModShift-l          resize right +$resizestep
keyreg $ModShift-Left       resize left +$nudgestep
keyreg $ModShift-Down       resize down +$nudgestep
keyreg $ModShift-Up         resize up +$nudgestep
keyreg $ModShift-Right      resize right +$nudgestep

herb set default_direction_external_only 1

# the comma/period family: fine frame resize (shift) and floating
# window shift (ctrl) — a TILED focused window LIFTS OFF first (the
# Mod-x float, `herbctl focus`), then the action runs; the shift
# register falls to the nudgestep width shrink on an edge-refused
# shift (hc_float-resize / hc_float-shift)
keyreg $ModShift-comma       spawn ~/.local/bin/hc_float-resize left $resizestep
keyreg $ModShift-period      spawn ~/.local/bin/hc_float-resize right $resizestep
keyreg $ModCtrl-comma      spawn ~/.local/bin/hc_float-shift right $resizestep
keyreg $ModCtrl-period     spawn ~/.local/bin/hc_float-shift left $resizestep
