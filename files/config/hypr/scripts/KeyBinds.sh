#!/usr/bin/env bash
# Search every keybind that is active right now, asked from Hyprland itself.
pkill -x rofi && exit
hyprctl binds -j | jq -r '
  def mods: . as $m | [[64, "SUPER"], [4, "CTRL"], [8, "ALT"], [1, "SHIFT"]] | map(select(($m / .[0] | floor) % 2 == 1) | .[1]);
  def name: {"mouse:272": "left drag", "mouse:273": "right drag", "mouse_down": "scroll down", "mouse_up": "scroll up"}[.] // .;
  .[] | select(.has_description)
  | (if .keycode >= 10 and .keycode <= 19 then ((.keycode - 9) % 10 | tostring) else (.key | name) end) as $key
  | ((.modmask | mods) + [$key] | join(" + ")) + "   →   " + .description' |
  rofi -dmenu -i -config "$HOME/.config/rofi/config-keybinds.rasi" -mesg "Type to search. This list is only for looking things up." >/dev/null
