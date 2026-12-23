#!/usr/bin/env python3
"""Title of the focused window for Waybar. Shorter while the music controls are open, so the clock never moves.
Prints an empty line when no window is focused, which hides the piece. SIGUSR1 = music opened or closed."""
import html, json, os, re, select, signal, socket, sys, time

RUN = os.environ.get("XDG_RUNTIME_DIR", "/tmp")
HYPR = f"{RUN}/hypr/{os.environ['HYPRLAND_INSTANCE_SIGNATURE']}"
LONG, SHORT = 40, 20
EVENTS = ("activewindow", "windowtitle", "closewindow", "workspace", "activespecial", "focusedmon")
APP = re.compile(r"\s+[-—–]\s+(Brave|Mozilla Firefox|Google Chrome|Chromium|Visual Studio Code)$")


def ask(cmd):
    with socket.socket(socket.AF_UNIX) as s:
        s.connect(f"{HYPR}/.socket.sock")
        s.sendall(cmd.encode())
        return b"".join(iter(lambda: s.recv(8192), b"")).decode(errors="replace")


def draw():
    try:
        win = json.loads(ask("j/activewindow") or "{}")
    except (OSError, ValueError):
        win = {}
    title = APP.sub("", (win.get("title") or win.get("class") or "").strip())
    try:
        with open(f"{RUN}/waybar-media") as f:
            music = f.readline().strip() in ("playing", "paused")
    except OSError:
        music = False
    n = SHORT if music else LONG
    text = title if len(title) <= n else title[:n - 1].rstrip(" -–—|·,") + "…"
    print(json.dumps({"text": html.escape(text), "tooltip": html.escape(title)}, ensure_ascii=False), flush=True)


signal.signal(signal.SIGPIPE, signal.SIG_DFL)
wake_r, wake_w = os.pipe()
os.set_blocking(wake_w, False)
signal.set_wakeup_fd(wake_w)
signal.signal(signal.SIGUSR1, lambda *_: None)
events = socket.socket(socket.AF_UNIX)
events.connect(f"{HYPR}/.socket2.sock")
draw()
parent = os.getppid()
while True:
    ready, _, _ = select.select([events, wake_r], [], [], 30)
    if os.getppid() != parent:
        sys.exit()
    if wake_r in ready:
        os.read(wake_r, 64)
        draw()
    if events in ready:
        data = events.recv(65536)
        if not data:
            sys.exit()
        time.sleep(0.03)   # let a burst settle, then draw once
        if any(line.startswith(EVENTS) for line in data.decode(errors="replace").splitlines()):
            draw()
