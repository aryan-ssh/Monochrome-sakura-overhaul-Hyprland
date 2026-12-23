#!/usr/bin/env bash
# Power menu (quickshell/powermenu). Pressing the key again closes it.
# If Quickshell is missing or breaks after an update, a plain list opens instead.
qs -c powermenu ipc call powermenu close >/dev/null 2>&1 && exit
if command -v qs >/dev/null; then
    qs -c powermenu >/dev/null 2>&1
    case $? in 0|130|137|143) exit ;; esac   # closed normally, or stopped from outside
fi
case "$(printf '%s\n' Lock Reboot Shutdown Logout Suspend | rofi -dmenu -i -p Power)" in
    Lock) "$HOME/.config/hypr/scripts/LockScreen.sh" ;;
    Reboot) systemctl reboot ;;
    Shutdown) systemctl poweroff ;;
    Logout) hyprctl dispatch 'hl.dsp.exit()' ;;
    Suspend) systemctl suspend ;;
esac
