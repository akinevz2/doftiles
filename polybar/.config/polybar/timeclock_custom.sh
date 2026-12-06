#!/bin/sh
# This script handles timeclock clicks for Polybar.

# Left click: print current time (HH:MM)
case "$1" in
    left)
        date +%H:%M
        ;;
    # Right click: execute hc_time-toggle
    right)
        ~/.local/bin/hc_time-toggle
        ;;
esac