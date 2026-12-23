#!/usr/bin/env bash
# Wallpaper: start | stop | toggle (pause/resume a video) | restart | set <picture or video>
# A picture is simply shown, with nothing left running. Videos need mpvpaper (in the AUR).
# The last one used is remembered. A still of it sits underneath (awww), so there is never a black flash.
dir="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/wallpapers"
theme="$HOME/.config/sakura"
choice="$theme/live-wallpaper"
sock="${XDG_RUNTIME_DIR:-/tmp}/live-wallpaper.sock"
held="${XDG_RUNTIME_DIR:-/tmp}/live-wallpaper.paused"

stop_video() {   # mpvpaper sometimes hangs while closing, so give it a second and then force it
    pkill -f live-wallpaper-watch.py; pkill -x mpvpaper
    local i; for i in 1 2 3 4 5 6 7 8 9 10; do pgrep -x mpvpaper >/dev/null || break; sleep 0.1; done
    pkill -KILL -x mpvpaper; rm -f "$sock" "$held"
}
start() {   # $1 = video; without it, the remembered one
    local video="${1:-$(cat "$choice" 2>/dev/null)}"
    [ -f "$video" ] || video="$dir/Tree_night.png"
    [ -f "$video" ] || { notify-send "Wallpaper" "Not found: $video"; exit 1; }
    printf '%s\n' "$video" > "$choice"
    case "${video,,}" in *.jpg|*.jpeg|*.png|*.webp|*.gif|*.bmp|*.tiff)
        pgrep -x awww-daemon >/dev/null || { setsid -f awww-daemon >/dev/null 2>&1; sleep 0.6; }
        awww img "$video" --transition-type fade --transition-duration 1 >/dev/null 2>&1
        stop_video; return ;;
    esac

    command -v mpvpaper >/dev/null || { notify-send "Wallpaper" "Video wallpapers need mpvpaper (in the AUR)"; exit 1; }
    local still="$theme/stills/$(basename "${video%.*}").png"
    if [ ! "$still" -nt "$video" ]; then
        mkdir -p "$theme/stills"; ffmpeg -v error -y -i "$video" -frames:v 1 "$still"
    fi
    pgrep -x awww-daemon >/dev/null || { awww-daemon >/dev/null 2>&1 & sleep 0.6; }
    [ -f "$still" ] && awww img "$still" --transition-type none >/dev/null 2>&1

    stop_video
    setsid -f mpvpaper -o "no-audio loop-file=inf hwdec=auto-safe panscan=1.0 profile=fast load-scripts=no osc=no osd-level=0 input-ipc-server=$sock" \
        '*' "$video" >/dev/null 2>&1
    setsid -f "$HOME/.config/hypr/UserScripts/live-wallpaper-watch.py" >/dev/null 2>&1
}
case "${1:-start}" in
    start|restart) start "$LIVE_WALLPAPER" ;;
    set) start "$2" ;;
    stop) stop_video ;;
    toggle)
        if ! pgrep -x mpvpaper >/dev/null; then start; exit; fi
        if [ -e "$held" ]; then rm -f "$held"; else : > "$held"; fi
        pkill -USR1 -f live-wallpaper-watch.py ;;
    *) echo "usage: ${0##*/} start|stop|toggle|restart|set <file>" >&2; exit 2 ;;
esac
