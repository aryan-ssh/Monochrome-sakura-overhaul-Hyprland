#!/usr/bin/env bash
# Restart the bar, notifications, menus and overview.
pkill -x rofi; pkill -x waybar; pkill -x qs
for _ in 1 2 3 4 5 6 7 8 9 10; do pgrep -x waybar >/dev/null || break; sleep 0.1; done
setsid -f waybar >/dev/null 2>&1
setsid -f qs -c overview >/dev/null 2>&1
if pgrep -x swaync >/dev/null; then swaync-client -R; swaync-client -rs; else setsid -f swaync >/dev/null 2>&1; fi
