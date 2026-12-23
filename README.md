# Aesthetic Monochrome Sakura

A dark, quiet Hyprland desktop for Arch Linux: slate glass, a moonlit cherry tree, and a bar that shows what is running where.

![The desktop](preview/desktop.jpg)

## Showcase

**The bar** shows the apps open in each workspace, and opens into the song and its controls while music plays.

![The bar, without and with music playing](preview/bar.jpg)

**The power menu** has moving icons, and Esc still cancels after you press.

![The power menu in motion](preview/power-menu.gif)

**Windows**, with btop, the file manager and a terminal.

![Tiled windows](preview/windows.jpg)

| Apps | Notifications |
| --- | --- |
| ![App launcher](preview/launcher.jpg) | ![Notification panel](preview/notifications.jpg) |
| **All workspaces** | **Every key, searchable** |
| ![Workspace overview](preview/overview.jpg) | ![Keybind search](preview/keys.jpg) |

The lockscreen below is only added if you don't have one yet.

![The lockscreen](preview/lockscreen.jpg)

## What you get

- **Bar** in separate glass pieces. Every workspace shows the icons of its open apps. Hover the temperature for CPU, power profile, memory and disk.
- **Music piece** with sound bars. It opens into the song title and controls while something is playing.
- **Brightness, stay awake and night light** slide out when you hover the gear.
- **Power menu** with moving icons. Actions wait a moment before they run, so Esc can still cancel.
- **Matching colours** in windows, notifications, launcher, terminal, btop, cava, GTK and Qt apps, folders and cursor.
- **Light on the graphics card:** a still wallpaper, and the power menu only runs while it is open.

## Install

You need Arch Linux, or a distribution based on it, with Hyprland 0.57 or newer. The installer updates your system and installs what is missing from the official repositories. Nothing comes from the AUR.

```sh
git clone https://github.com/pixel-Neko/Monochrome-sakura-overhaul-Hyprland.git
cd Monochrome-sakura-overhaul-Hyprland
./install.sh
```

It shows what it is going to do and asks first. When it is done, log out and choose Hyprland when you log back in.

To update later, run `git pull` and `./install.sh` again.

### What happens to your own settings

- Nothing of yours is deleted. Files that are in the way are moved to `~/.local/share/aesthetic-monochrome-sakura/backup-<date>`.
- Your lockscreen, idle settings, screens and keyboard layout stay as they are. You only get a simple lockscreen if you have none.
- Your old Hyprland keybinds are replaced. Put the ones you want to keep in `~/.config/hypr/local.lua`.

### Go back

```sh
./install.sh --uninstall
```

This moves the theme's files out and your old files back in. The packages stay installed.

## Keys

| Keys | |
| --- | --- |
| `SUPER` + `Return` | Terminal |
| `SUPER` + `D` | Apps |
| `SUPER` + `E` | Files |
| `SUPER` + `Q` | Close window |
| `SUPER` + `1` … `0` | Go to workspace, with `SHIFT` to move a window there |
| `SUPER` + `A` | Overview of all workspaces |
| `SUPER` + `W` | Choose a wallpaper from `~/Pictures/wallpapers` |
| `SUPER` + `N` | Night light |
| `SUPER` + `SHIFT` + `S` | Screenshot of an area |
| `SUPER` + `ALT` + `V` | Clipboard history |
| `CTRL` + `ALT` + `L` | Lock |
| `CTRL` + `ALT` + `P` | Power menu |
| `SUPER` + `H` | Search all keys |

## Make it yours

- **Screens, keyboard, extra keybinds:** `~/.config/hypr/local.lua`. It is read last, and updates never touch it.
- **Colours:** `~/.config/sakura/colors.css` for the bar, notifications and power menu, `~/.config/sakura/hypr-colors.lua` for window borders.
- **Scroll speed on the bar:** `speed` and `accel` at the top of `~/.config/hypr/scripts/BarScroll.sh`, for volume and brightness.
- **Weather:** the bar finds your city from your IP address through online services. To set it yourself, add `hl.env("WEATHER_PLACE", "Lisbon")` to `local.lua`. To turn it off, remove `"custom/weather"` from `"group/now"` in `~/.config/waybar/configs/Aesthetic Monochrome Sakura`.
- **Video wallpapers** work too if you install `mpvpaper` from the AUR.

## If something is off

- **The power menu opens as a plain list:** Quickshell could not start, usually just after a Qt update. It comes back once Arch has rebuilt the `quickshell` package.
- **No temperature in the bar:** change `hwmon-path-abs` in the bar layout to your sensor's folder.
- **The wallpaper or cursor is missing:** the download failed. Run `./install.sh` again.

## Licence and credits

[GPL-3.0](LICENSE). Built on [JaKooLit's Hyprland-Dots](https://github.com/JaKooLit/Hyprland-Dots) and other people's themes, all listed in [CREDITS.md](CREDITS.md).
