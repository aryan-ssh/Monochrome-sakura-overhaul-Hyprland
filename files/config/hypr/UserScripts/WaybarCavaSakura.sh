#!/usr/bin/env bash
# Audio bars for Waybar, as JSON. Silence shows a flat line with class "idle", so the bar never jumps about.
conf="$(mktemp "${XDG_RUNTIME_DIR:-/tmp}/waybar-cava-sakura.XXXXXX")"
trap 'rm -f "$conf"' EXIT INT TERM
cat >"$conf" <<C
[general]
framerate = 15
bars = 14
[input]
method = pulse
source = ${CAVA_SOURCE:-auto}
[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 7
C
cava -p "$conf" | awk 'BEGIN { split("▁ ▂ ▃ ▄ ▅ ▆ ▇ █", b, " ") }
{ n = split($0, v, ";"); out = ""; sum = 0
  for (i = 1; i < n; i++) { sum += v[i]; out = out b[v[i] + 1] }
  quiet = (sum > 0) ? 0 : quiet + 1
  line = "{\"text\": \"" out "\", \"class\": \"" (quiet > 15 ? "idle" : "playing") "\"}"
  # repeat now and then even if nothing changed: once the bar is gone the write fails and this exits
  if (line != last || ++same > 30) { print line; fflush(); last = line; same = 0 } }'
