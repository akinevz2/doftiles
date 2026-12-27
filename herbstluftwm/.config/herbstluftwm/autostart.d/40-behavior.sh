# behavior.sh — the WM behavior settings, tag semantics and the app
# RULES. Runs after the keybind fragments; `unlock` stays in the
# SERVICES fragment (it is the last thing the panel/session chain
# needs).

### TAGS ###
herb set swap_monitors_to_get_tag 0

# start with ONE tag (the stock "default"); further tags appear on
# demand (app rules, the create-a-tag palette, or use_index --reserve flows)

# WM BEHAVIOR
herb set snap_distance 10
herb set snap_gap 5

herb set mouse_recenter_gap 5
herb set focus_follows_mouse off
herb set focus_stealing_prevention on
herb set focus_crosses_monitor_boundaries off
herb set gapless_grid on
herb set pseudotile_center_threshold 25
herb set update_dragged_clients off

# MOUSE (restored from the pre-split autostart — dropped in d4de0b43's
# fragment split: Mod+Button3 resize etc. hlwm binds these natively,
# they just need the mousebind declarations back)
herb mouseunbind --all
herb mousebind $Mod-Button1 move
herb mousebind $Mod-Button2 zoom
herb mousebind $Mod-Button3 resize
# scroll wheel: cycle windows within current frame (up = next, down = previous)
herb mousebind $Mod-Button4 call cycle -1
herb mousebind $Mod-Button5 call cycle +1

# RULES
herb unrule -F
herb rule focus=on
herb rule windowtype~'_NET_WM_WINDOW_TYPE_(DIALOG|UTILITY|SPLASH)' floating=on
herb rule class~'[Yy]ad' floating=on
herb rule windowtype='_NET_WM_WINDOW_TYPE_DIALOG' focus=on
# the graphical ASKPROMPT (sudo -A — dots-askpass' window): the prompt
# surfaces under the composite WM — float, focus. The URGENT hint is NOT
# rule-settable in hlwm (0.9.5: the rule refuses urgent=on — the whole
# once-rule would fail); the post-attach urgent setter is the dots' own
# mechanism (herbstutil hook watcher / the askpass itself).
herb rule title~'Authentication required' floating=on focus=on
herb rule windowtype~'_NET_WM_WINDOW_TYPE_(NOTIFICATION|DOCK|DESKTOP)' manage=off focus=off

herb rule class='pavucontrol' tag=volume
herb rule class='pulsemixer' tag=volume
herb rule class='Nemo' tag=files
herb rule class='spotify' tag=music
herb rule class='firefox' windowtype='_NET_WM_WINDOW_TYPE_NORMAL' tag=browser
herb rule title='Task Manager' tag=task
herb rule title='Config Manager' tag=config

herb set default_frame_layout grid
