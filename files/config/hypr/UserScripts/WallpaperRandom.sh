#!/usr/bin/env bash
# /* ---- 💫 https://github.com/JaKooLit 💫 ---- */  ##
# Script for Random Wallpaper ( CTRL ALT W)

PICTURES_DIR="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")"
wallDIR="$PICTURES_DIR/wallpapers"

mapfile -d '' PICS < <(find -L "$wallDIR" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" -o -iname "*.bmp" -o -iname "*.tiff" -o -iname "*.gif" \) -print0)
[ "${#PICS[@]}" -gt 0 ] || exit 1

# Shows and remembers it, without recolouring the lockscreen or the theme
"$HOME/.config/hypr/UserScripts/LiveWallpaper.sh" set "${PICS[RANDOM % ${#PICS[@]}]}"
