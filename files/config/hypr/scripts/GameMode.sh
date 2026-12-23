#!/usr/bin/env bash
# /* ---- 💫 https://github.com/JaKooLit 💫 ---- */  ##
# Game Mode. Turning off all animations

notif="$HOME/.config/swaync/images/ja.png"
SCRIPTSDIR="$HOME/.config/hypr/scripts"


HYPRGAMEMODE=$(hyprctl getoption animations:enabled | awk 'NR==1{print $2}')
if [ "$HYPRGAMEMODE" = 1 ] || [ "$HYPRGAMEMODE" = true ] ; then
    hyprctl eval '
        hl.config({
            animations = { enabled = false },
            decoration = { rounding = 0, shadow = { enabled = false }, blur = { enabled = false } },
            general = { gaps_in = 0, gaps_out = 0, border_size = 1 },
        })
        hl.window_rule({ match = { class = ".*" }, opacity = "1 override 1 override 1 override" })
    '
    "$HOME/.config/hypr/UserScripts/LiveWallpaper.sh" stop
    awww kill 
    notify-send -e -u low -i "$notif" " Gamemode:" " enabled"
    sleep 0.1
    exit
else
	"$HOME/.config/hypr/UserScripts/LiveWallpaper.sh" start
	sleep 0.1
	sleep 0.5
  hyprctl reload
	${SCRIPTSDIR}/Refresh.sh	 
    notify-send -e -u normal -i "$notif" " Gamemode:" " disabled"
    exit
fi
hyprctl reload
