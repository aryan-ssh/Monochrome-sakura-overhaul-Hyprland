#!/usr/bin/env bash
# Aesthetic Monochrome Sakura: a dark, quiet Hyprland desktop for Arch Linux.
#   ./install.sh               install, or update an earlier install
#   ./install.sh --uninstall   put everything back as it was before
# Options: -y  do not ask    --no-packages  only install the theme files
#
# Your own files are never deleted. Whatever is in the way is moved to a dated backup folder,
# and --uninstall moves it back.
set -euo pipefail

NAME="Aesthetic Monochrome Sakura"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE="$HOME/.local/share/aesthetic-monochrome-sakura"   # backups and the list of what was added
CONF="$HOME/.config"
MIN_HYPRLAND=0.57                                        # first version that only reads hyprland.lua
NOW="$(date +%Y%m%d-%H%M%S)"

PACKAGES=(
    hyprland hypridle hyprlock hyprsunset hyprpolkitagent xdg-desktop-portal-hyprland
    waybar swaync rofi quickshell awww kitty thunar btop cava
    playerctl pamixer libpulse brightnessctl pavucontrol sound-theme-freedesktop
    cliphist wl-clipboard grim slurp swappy imagemagick
    jq bc curl libnotify libqalculate psmisc procps-ng util-linux xdg-utils xdg-user-dirs glib2 dconf gsettings-desktop-schemas
    python python-numpy python-pillow python-requests
    qt6ct kvantum papirus-icon-theme adwaita-fonts ttf-fantasque-nerd noto-fonts-emoji
)
# Two things are downloaded instead of shipped, pinned to these exact files.
WALL_URL="https://raw.githubusercontent.com/JaKooLit/Wallpaper-Bank/c5e1780c29adca428dc4ca2d970bd1a6a09f18f3/wallpapers/Dynamic-Wallpapers/Dark/Tree_dark.png"
WALL_SUM="e2b3dac524785e9de2d56970b63038d9d5d3e5521750b53efdc990edceb9d858"
CURSOR_URL="https://github.com/ful1e5/Bibata_Cursor/releases/download/v2.0.7/Bibata-Modern-Ice.tar.xz"
CURSOR_SUM="a68cae60c4dc706350e194ebc91c5fe48bc7bc9d59e119555834a2a7ee5078ef"

say()    { printf '\n\033[1m%s\033[0m\n' "$*"; }
info()   { printf '  %s\n' "$*"; }
warn()   { printf '  \033[33m%s\033[0m\n' "$*"; }
die()    { printf '\n\033[31m%s\033[0m\n' "$*" >&2; exit 1; }
ask()    { [ "$YES" = 0 ] || return 0; local a; { : < /dev/tty; } 2>/dev/null || die "Run this in a terminal, or add -y to skip the questions."; read -rp "$1 [y/N] " a </dev/tty || return 1; [[ "$a" == [yY]* ]]; }
there()  { [ -e "$1" ] || [ -L "$1" ]; }
sum()    { if [ -L "$1" ]; then readlink "$1"; else sha256sum < "$1" | cut -d' ' -f1; fi; }
has()    { [ -n "$(pacman -Qq "$@" 2>/dev/null || true)" ]; }          # any of these installed
in_session() { if [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ] || [ -S "/run/user/$(id -u)/bus" ]; then "$@"; else dbus-run-session -- "$@"; fi; }   # dconf only saves with a message bus
aside()  { mkdir -p "$(dirname "$2")"; mv -T --backup=numbered "$1" "$2"; }   # move out of the way, never over something

YES=0; WITH_PACKAGES=1; ACTION=install
for a in "$@"; do case "$a" in
    -y|--yes) YES=1 ;;
    --no-packages) WITH_PACKAGES=0 ;;
    --uninstall) ACTION=uninstall ;;
    -h|--help) sed -n '2,8s/^# \{0,1\}//p' "$0"; exit ;;
    *) die "Unknown option: $a   (see ./install.sh --help)" ;;
esac; done
[ "$(id -u)" != 0 ] || die "Run this as your normal user, not as root. It asks for your password when it needs it."

# ---------------------------------------------------------------- uninstall
if [ "$ACTION" = uninstall ]; then
    [ -f "$STATE/active" ] || die "Nothing to undo: $NAME is not installed for this user."
    BACKUP="$(cat "$STATE/active")"; removed="$STATE/removed-$NOW"
    [ -d "$BACKUP" ] || die "The backup folder is missing: $BACKUP"
    say "This puts back the files you had before $NAME."
    info "The theme's files, with any changes you made to them, are moved to"
    info "$removed"
    ask "Go ahead?" || exit 0
    while IFS= read -r rel; do
        ! there "$HOME/$rel" || aside "$HOME/$rel" "$removed/$rel"
    done < "$BACKUP/added"
    while IFS= read -r -d '' rel; do
        ! there "$HOME/$rel" || aside "$HOME/$rel" "$removed/$rel"
        aside "$BACKUP/files/$rel" "$HOME/$rel"
    done < <(cd "$BACKUP/files" && find . ! -type d -printf '%P\0')
    sort -r "$BACKUP/folders" | while IFS= read -r rel; do   # folders the install made, only if they are empty now
        [ ! -d "$HOME/$rel" ] || rmdir --ignore-fail-on-non-empty "$HOME/$rel"
    done
    if [ -f "$BACKUP/interface.dconf" ] && command -v dconf >/dev/null; then
        { in_session dconf reset -f /org/gnome/desktop/interface/ && in_session dconf load /org/gnome/desktop/interface/ < "$BACKUP/interface.dconf"; } 2>/dev/null ||
            warn "Could not restore the GTK settings. They are in $BACKUP/interface.dconf"
    fi
    mv "$STATE/active" "$removed/was-active"
    say "Done. Log out and back in to see your old desktop."
    info "The packages were left installed."
    exit
fi

# ---------------------------------------------------------------- checks
command -v pacman >/dev/null || die "This needs Arch Linux or something based on it (pacman was not found)."
[ -d "$HERE/files/config" ] || die "The files folder is missing. Run install.sh from inside the complete download."
[ "$HOME" = "$(realpath -m "$HOME")" ] || HOME="$(realpath -m "$HOME")"

missing=()
if [ "$WITH_PACKAGES" = 1 ]; then
    mapfile -t missing < <(pacman -T "${PACKAGES[@]}" || true)
    # these are only added where they do not clash with what is already there
    has pulseaudio pipewire-pulse || missing+=(pipewire-pulse wireplumber)
    has power-profiles-daemon tlp tuned-ppd auto-cpufreq || missing+=(power-profiles-daemon)
    ! has networkmanager || has network-manager-applet || missing+=(network-manager-applet)
    ! has bluez || has blueman || missing+=(blueman)
fi
if [ -f "$STATE/active" ]; then BACKUP="$(cat "$STATE/active")"; else BACKUP="$STATE/backup-$NOW"; fi

say "$NAME"
info "This will:"
if [ "${#missing[@]}" -gt 0 ]; then
    info "- update your system and install ${#missing[@]} packages (sudo pacman -Syu):"
    printf '%s ' "${missing[@]}" | fold -s -w 76 | sed 's/^/      /'; echo
fi
info "- replace the settings of Hyprland, Waybar, rofi, swaync, kitty, btop, cava, GTK and Qt"
info "- move the files it replaces to $BACKUP"
info "Your lockscreen, idle settings, screens and keyboard layout stay as they are."
for d in hypr waybar rofi swaync kitty gtk-3.0 gtk-4.0; do
    [ ! -L "$CONF/$d" ] || warn "$CONF/$d is a link to $(readlink -f "$CONF/$d"), so the files there will change."
done
ask "Install it?" || exit 0

# ---------------------------------------------------------------- packages
if [ "${#missing[@]}" -gt 0 ]; then
    say "Installing packages"
    flags=(); [ "$YES" = 0 ] || flags=(--noconfirm)
    sudo pacman -Syu --needed "${flags[@]}" "${missing[@]}" ||
        die "pacman could not finish, so none of your settings were changed. Fix the message above and run this again."
fi
version="$(Hyprland --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1 || true)"
[ -n "$version" ] || die "Hyprland is not installed."
[ "$(vercmp "$version" "$MIN_HYPRLAND")" -ge 0 ] || die "This needs Hyprland $MIN_HYPRLAND or newer, and you have $version. Update with: sudo pacman -Syu"
for c in jq python3 curl; do command -v $c >/dev/null || die "$c is needed. Run this again without --no-packages."; done

# ---------------------------------------------------------------- putting files in place, with a way back
trap 'warn "Stopped early. Run it again to continue, or use --uninstall to go back."' ERR
work="$(mktemp -d)"   # in /tmp, which the system clears by itself
mkdir -p "$BACKUP/files"; touch "$BACKUP"/{added,installed,folders}; echo "$BACKUP" > "$STATE/active"
declare -A known=() added=()
while IFS=$'\t' read -r h rel; do known["$rel"]="$h"; done < "$BACKUP/installed"
while IFS= read -r rel; do added["$rel"]=1; done < "$BACKUP/added"
PICTURES="$(xdg-user-dir PICTURES 2>/dev/null || true)"; new_pictures=0
[[ "$PICTURES" == "$HOME"/?* ]] || { PICTURES="$HOME/Pictures"; new_pictures=1; }   # not set up yet, or outside home

folder() {   # make a folder in home, remembering which ones are new
    [ -d "$HOME/$1" ] || { [[ "$1" != */* ]] || folder "${1%/*}"; mkdir "$HOME/$1"; echo "$1" >> "$BACKUP/folders"; }
}
put() {   # $1 = new file, $2 = where it goes, relative to the home folder
    local src="$1" rel="$2" to="$HOME/$2" now
    folder "$(dirname "$rel")"
    if there "$to"; then
        if [ -n "${known[$rel]:-}" ]; then                  # from an earlier install: keep your edits
            now="$(sum "$to")"
            [ "$now" = "${known[$rel]}" ] || [ "$now" = "$(sum "$src")" ] || aside "$to" "$STATE/your-edits-$NOW/$rel"
        elif [ -z "${added[$rel]:-}" ] && ! there "$BACKUP/files/$rel"; then
            aside "$to" "$BACKUP/files/$rel"                # yours
        fi
    elif [ -z "${added[$rel]:-}" ] && ! there "$BACKUP/files/$rel"; then
        echo "$rel" >> "$BACKUP/added"; added["$rel"]=1
    fi
    cp -P --preserve=mode "$src" "$(dirname "$to")/.ams-new"; mv -fT "$(dirname "$to")/.ams-new" "$to"
    known["$rel"]="$(sum "$to")"
}
put_new() { there "$HOME/$2" || put "$1" "$2"; }            # only if you have none
tree() {    # $1 = folder here, $2 = folder in home
    local f; while IFS= read -r -d '' f; do put "$1/$f" "$2/$f"; done < <(cd "$1" && find . ! -type d -printf '%P\0')
}
record() { local r; for r in "${!known[@]}"; do printf '%s\t%s\n' "${known[$r]}" "$r"; done > "$BACKUP/installed.new"; mv -f "$BACKUP/installed.new" "$BACKUP/installed"; }
fetch()  { curl -fsSL --connect-timeout 10 --retry 2 -o "$3" "$1" && [ "$(sum "$3")" = "$2" ]; }

say "Putting the theme in place"
[ -f "$BACKUP/interface.dconf" ] || dconf dump /org/gnome/desktop/interface/ > "$BACKUP/interface.dconf" 2>/dev/null || true
cp -a "$HERE/files" "$work/files"; F="$work/files/config"

# fit it to this computer
temp='"thermal-zone": 0'
for d in /sys/devices/platform/coretemp.0/hwmon /sys/devices/pci0000:00/0000:00:18.3/hwmon; do   # Intel, AMD
    if [ -d "$d" ]; then temp="\"hwmon-path-abs\": \"$d\", \"input-filename\": \"temp1_input\""; break; fi
done
sed -i "s#@TEMPERATURE@#$temp#" "$F/waybar/configs/$NAME"
sed -i "s#@HOME@#$HOME#" "$F/qt6ct/qt6ct.conf"
sed -i "s#@PICTURES@#$PICTURES#" "$F/hypr/hyprlock.conf"
if [ -f "$CONF/kdeglobals" ]; then   # change the colours, keep the rest of your KDE settings
    python3 - "$CONF/kdeglobals" "$F/kdeglobals" <<'PY'
import re, sys
def parts(p): return [s for s in re.split(r"(?m)^(?=\[)", open(p, encoding="utf-8", errors="surrogateescape").read()) if s.strip()]
def keys(s): return dict(l.split("=", 1) for l in s.split("\n")[1:] if "=" in l)
new = {s.split("\n")[0]: s for s in parts(sys.argv[2])}; out = []
for s in parts(sys.argv[1]):
    head = s.split("\n")[0]
    if head in new:
        merged = keys(s) | keys(new.pop(head)); merged.pop("ColorSchemeHash", None)
        s = head + "\n" + "".join(f"{k}={v}\n" for k, v in merged.items())
    out.append(s.strip() + "\n")
open(sys.argv[2], "w", encoding="utf-8", errors="surrogateescape").write("\n".join(out + [s.strip() + "\n" for s in new.values()]))
PY
fi

# local.lua: your screens, keyboard and graphics card, taken from the running session when there is one
{
    echo "-- Yours. Read after everything else, and never overwritten by the installer."
    echo "-- Examples:  hl.monitor({ output = \"DP-1\", mode = \"2560x1440@144\", position = \"0x0\", scale = 1 })"
    echo "--            hl.bind(\"SUPER + F1\", hl.dsp.exec_cmd(\"firefox\"))"
    if hyprctl version >/dev/null 2>&1; then
        hyprctl monitors -j | jq -r '.[] | "hl.monitor({ output = \(.name | tojson), mode = \"\(.width)x\(.height)@\(.refreshRate)\", position = \"\(.x)x\(.y)\", scale = \(.scale), transform = \(.transform) })"' || true
        option() { hyprctl getoption "$1" -j 2>/dev/null | jq -r '.str // empty' 2>/dev/null | grep -v '^\[\[EMPTY\]\]$' || true; }
        layout="$(option input:kb_layout)"; variant="$(option input:kb_variant)"; options="$(option input:kb_options)"
    else
        x11() { localectl status 2>/dev/null | sed -n "s/^ *X11 $1: //p" || true; }
        layout="$(x11 Layout)"; variant="$(x11 Variant)"; options="$(x11 Options)"
    fi
    printf 'hl.config({ input = { kb_layout = "%s", kb_variant = "%s", kb_options = "%s" } })\n' "${layout:-us}" "$variant" "$options"
    if [ "$(cat /sys/class/drm/card*/device/vendor 2>/dev/null | sort -u || true)" = 0x10de ]; then
        echo '-- NVIDIA is the only graphics card here'
        echo 'for k, v in pairs({ LIBVA_DRIVER_NAME = "nvidia", __GLX_VENDOR_LIBRARY_NAME = "nvidia", NVD_BACKEND = "direct" }) do hl.env(k, v) end'
    fi
} > "$work/local.lua"
put_new "$work/local.lua" .config/hypr/local.lua

personal=(hypr/hyprlock.conf hypr/hypridle.conf hypr/UserConfigs/01-UserDefaults.conf swappy/config)   # only if you have none
mkdir "$work/personal"
for f in "${personal[@]}"; do aside "$F/$f" "$work/personal/$f"; put_new "$work/personal/$f" ".config/$f"; done
if [ "$new_pictures" = 1 ]; then    # screenshots and the wallpaper menu look it up there
    { grep -v '^XDG_PICTURES_DIR=' "$CONF/user-dirs.dirs" 2>/dev/null || true; echo 'XDG_PICTURES_DIR="$HOME/Pictures"'; } > "$work/user-dirs.dirs"
    put "$work/user-dirs.dirs" .config/user-dirs.dirs
fi
tree "$F" .config
tree "$work/files/themes" .themes
tree "$work/files/icons" .local/share/icons
tree "$work/files/color-schemes" .local/share/color-schemes
ln -s "$CONF/waybar/configs/$NAME" "$work/bar";         put "$work/bar" .config/waybar/config
ln -s "$CONF/waybar/style/$NAME.css" "$work/bar.css";   put "$work/bar.css" .config/waybar/style.css
record

# ---------------------------------------------------------------- cursor and wallpaper
have_cursor=0; for d in "$HOME/.icons" "$HOME/.local/share/icons" /usr/share/icons; do [ ! -d "$d/Bibata-Modern-Ice" ] || have_cursor=1; done
if [ "$have_cursor" = 0 ]; then
    if fetch "$CURSOR_URL" "$CURSOR_SUM" "$work/cursor.tar.xz"; then
        mkdir "$work/cursor"; tar -xJf "$work/cursor.tar.xz" -C "$work/cursor"; tree "$work/cursor" .local/share/icons; info "Bibata cursor added"
    else warn "Could not download the Bibata cursor. Run this again later to add it."; fi
fi
wall="$PICTURES/wallpapers/Tree_night.png"
if [ ! -f "$wall" ]; then
    if fetch "$WALL_URL" "$WALL_SUM" "$work/tree.png" && python3 "$HERE/wallpaper/make-night.py" "$work/tree.png" "$work/night.png"; then
        put "$work/night.png" "${wall#"$HOME"/}"; info "Wallpaper made: $wall"
    else warn "Could not get the wallpaper. Run this again later, or pick another picture with SUPER+W."; fi
fi
if [ -f "$wall" ]; then echo "$wall" > "$work/choice"; put_new "$work/choice" .config/sakura/live-wallpaper; fi
folder "${PICTURES#"$HOME"/}/Screenshots"
record

# ---------------------------------------------------------------- GTK
in_session dconf load /org/gnome/desktop/interface/ <<'UI' 2>/dev/null || true
[/]
color-scheme='prefer-dark'
accent-color='slate'
gtk-theme='Sakura-Blue-Dark'
icon-theme='Papirus-Sakura-Blue'
cursor-theme='Bibata-Modern-Ice'
cursor-size=24
UI
[ "$(dconf read /org/gnome/desktop/interface/gtk-theme 2>/dev/null)" = "'Sakura-Blue-Dark'" ] || warn "Some GTK settings could not be set. Run this again from inside your desktop."

say "Done. Log out, and choose Hyprland when you log back in."
info "SUPER+Return terminal    SUPER+D apps    SUPER+W wallpaper    CTRL+ALT+P power menu"
info "SUPER+H lists every key. Your own settings go in ~/.config/hypr/local.lua"
info "Your old files: $BACKUP/files"
info "To go back: ./install.sh --uninstall"
[ ! -d "$STATE/your-edits-$NOW" ] || info "Theme files you had edited: $STATE/your-edits-$NOW"
