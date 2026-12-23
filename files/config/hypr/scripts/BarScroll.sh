#!/usr/bin/env bash
# Scrolling on the bar's volume and brightness: BarScroll.sh volume|brightness up|down
# A swipe sends many scroll events at once. They are added up and applied together, with acceleration:
# slow scrolling moves in small steps, and the faster you scroll, the more every event counts.
speed=130   # overall speed in percent: 70 is slower, 150 is faster
accel=100   # how much a fast swipe adds, in percent: 0 turns acceleration off

case "$1 $2" in
  "volume up"|"brightness up") sign=+ ;;
  "volume down"|"brightness down") sign=- ;;
  *) echo "usage: BarScroll.sh volume|brightness up|down" >&2; exit 2 ;;
esac
queue="${XDG_RUNTIME_DIR:-/tmp}/bar-scroll-$1"
printf %s "$sign" >> "$queue"
exec 9>"$queue.lock"
flock -n 9 || exit 0      # another copy is already working through the queue
icons="$HOME/.config/swaync/icons"

while [ -s "$queue" ]; do
  mv -f "$queue" "$queue.now"; events=$(<"$queue.now")
  ups=${events//-/}; n=$((2 * ${#ups} - ${#events}))
  now=${EPOCHREALTIME/[.,]/}; last=0; [ -f "$queue.last" ] && read -r last < "$queue.last"; echo "$now" > "$queue.last"
  ((n == 0)) && continue
  ms=$(((now - last) / 1000)); ((ms < 1)) && ms=1
  rate=$((${#events} * 1000 / ms))              # events per second
  gain=150; ((rate > 25)) && gain=$((150 + (rate - 25) * accel / 50)); ((gain > 250)) && gain=250    # 150 = 1.5% per event
  change=$(((${n#-} * gain * speed + 5000) / 10000)); ((change < 1)) && change=1
  ((n < 0)) && change=-$change

  if [ "$1" = volume ]; then
    if ((change > 0)); then
      [ "$(pamixer --get-mute)" = true ] && pamixer -u
      room=$((100 - $(pamixer --get-volume)))    # stops at 100 so a hard swipe is never a shock; the volume keys go higher
      ((change > room)) && change=$room
      ((change > 0)) && pamixer -i $change
    else
      pamixer --allow-boost -d $((-change))
    fi
    new=$(pamixer --get-volume); icon=volume-high
    ((new <= 60)) && icon=volume-mid; ((new <= 30)) && icon=volume-low; ((new == 0)) && icon=volume-mute
    notify-send -e -u low -h string:x-canonical-private-synchronous:volume_notif -h boolean:SWAYNC_BYPASS_DND:true \
      -h int:value:"$new" -i "$icons/$icon.png" "Volume" "$new%" 9>&-
  else
    level=$(brightnessctl -m | cut -d, -f4 | tr -d %); new=$((level + change))
    ((new < 5)) && new=5; ((new > 100)) && new=100
    [ "$new" = "$level" ] || brightnessctl -q set "$new%"
    notify-send -e -u low -h string:x-canonical-private-synchronous:brightness_notif \
      -h int:value:"$new" -i "$icons/brightness-$(((new + 19) / 20 * 20)).png" "Brightness" "$new%" 9>&-
  fi
  sleep 0.04
done
