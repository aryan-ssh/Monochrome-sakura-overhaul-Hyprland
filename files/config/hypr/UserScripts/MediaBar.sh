#!/usr/bin/env bash
# Music part of the Waybar cava piece.
#   follow            prints the song title while something plays (nothing otherwise, which hides it)
#   icon prev|play|next   prints a button, or nothing while the player is folded away
#   do <playerctl command>   acts on the player being shown
# "follow" writes the state file and signals Waybar, so the buttons only run when something changes.
state="${XDG_RUNTIME_DIR:-/tmp}/waybar-media"
linger=8   # seconds the controls stay after a pause

pick() {   # first playing player; the browser extension knows the real song title, so it goes first
    local p best=""
    while read -r p; do
        [ "$(playerctl -p "$p" status 2>/dev/null)" = Playing ] || continue
        [ "$p" = plasma-browser-integration ] && { echo "$p"; return; }
        best="${best:-$p}"
    done < <(playerctl -l 2>/dev/null)
    echo "$best"
}
draw() {   # $1 player, $2 playing|paused|hidden
    local out='{"text": "", "class": "hidden"}'
    [ "$2" = hidden ] || out="$(playerctl -p "$1" metadata --format $'{{title}}\t{{artist}}' 2>/dev/null | head -1 |
        jq -cR --arg c "$2" 'split("\t") | {text: ((.[0] // "") | if . == "" then "Playing" else . end | @html), class: $c,
            tooltip: ([.[0], .[1]] | map(select(. != null and . != "")) | join("\n") | @html)}')"
    [ "$2 $1 $out" = "$last" ] && return
    last="$2 $1 $out"
    printf '%s\n' "$2" "$1" > "$state"
    echo "$out"
    pkill -RTMIN+9 -x waybar; pkill -USR1 -f 'UserScripts/WindowTitle[.]py'
}
case "$1" in
follow)
    player=""; hide_at=0
    exec 3< <(exec setpriv --pdeathsig TERM playerctl -a -F metadata --format '{{playerInstance}} {{status}} {{title}}' 2>/dev/null)
    draw "" hidden
    while :; do
        now="$(pick)"
        if [ -n "$now" ]; then player="$now"; hide_at=0; draw "$player" playing
        elif [ -n "$player" ]; then
            [ "$hide_at" = 0 ] && hide_at=$((SECONDS + linger))
            if [ "$SECONDS" -lt "$hide_at" ] && [ "$(playerctl -p "$player" status 2>/dev/null)" = Paused ]
            then draw "$player" paused; else draw "$player" hidden; player=""; hide_at=0; fi
        fi
        # wait for the next change; wake up on our own to fold away, or to notice Waybar has gone
        if [ "$hide_at" != 0 ]; then wait=1; else wait=30; fi
        if read -r -t "$wait" -u 3 _; then while read -r -t 0.08 -u 3 _; do :; done
        elif [ $? -le 128 ]; then sleep 2; exec "$0" follow; fi
        [ "$PPID" = "$(ps -o ppid= -p $$ | tr -d ' ')" ] || exit
    done ;;
icon)
    read -r s < "$state" 2>/dev/null
    case "${s:-hidden} $2" in
        hidden*) echo ;;
        *prev) echo 󰒮 ;; *next) echo 󰒭 ;; playing*) echo 󰏤 ;; paused*) echo 󰐊 ;;
    esac ;;
do) p="$(sed -n 2p "$state" 2>/dev/null)"; playerctl ${p:+-p "$p"} "$2" ;;
*) echo "usage: ${0##*/} follow | icon prev|play|next | do <command>" >&2; exit 2 ;;
esac
