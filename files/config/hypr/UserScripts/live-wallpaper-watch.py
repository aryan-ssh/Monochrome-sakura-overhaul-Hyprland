#!/usr/bin/env python3
"""Keeps the live wallpaper cheap: it only moves while you can see it.

  desktop in view     about 20 fps
  tiled windows       paused (only the thin gaps would show it)
  fullscreen window   paused
Started by LiveWallpaper.sh; exits when mpvpaper does. SIGUSR1 = re-check now.
"""
import json, os, select, signal, socket, sys, time

RUN = os.environ.get("XDG_RUNTIME_DIR", "/tmp")
MPV, HELD = f"{RUN}/live-wallpaper.sock", f"{RUN}/live-wallpaper.paused"
HYPR = f"{RUN}/hypr/{os.environ['HYPRLAND_INSTANCE_SIGNATURE']}"
RELEVANT = ("workspace", "focusedmon", "openwindow", "closewindow", "movewindow",
            "fullscreen", "changefloatingmode", "activespecial", "monitor")


def connect(path, tries=1):
    for n in range(tries):
        s = socket.socket(socket.AF_UNIX)
        try:
            s.connect(path)
            return s
        except OSError:
            s.close()
            if n + 1 < tries:
                time.sleep(0.2)
    sys.exit(0)


def hypr(query):
    s = connect(f"{HYPR}/.socket.sock")
    s.sendall(f"j/{query}".encode())
    data = b""
    while chunk := s.recv(65536):
        data += chunk
    s.close()
    return json.loads(data)


def video_rate():
    """Frame rate of the video, asked once it has loaded."""
    for n in range(60):
        mpv.sendall(b'{"command": ["get_property", "container-fps"], "request_id": 7}\n')
        data = b""
        while b'"request_id":7' not in data.replace(b" ", b""):
            chunk = mpv.recv(65536)
            if not chunk:
                sys.exit(0)
            data += chunk
        for line in data.splitlines():
            try:
                reply = json.loads(line)
            except ValueError:
                continue
            if reply.get("request_id") == 7 and reply.get("data"):
                return reply["data"]
        time.sleep(0.1)
    return 30


def wanted():
    """(paused, divider) for what is on screen right now: show every n-th frame."""
    if os.path.exists(HELD):
        return True, None
    shown = {m[k].get("name") for m in hypr("monitors") for k in ("activeWorkspace", "specialWorkspace")} - {"", None}
    windows = [c for c in hypr("clients") if c["workspace"].get("name") in shown and c["mapped"] and not c["hidden"]]
    if any(c["fullscreen"] >= 2 or not c["floating"] for c in windows):
        return True, None
    return False, max(1, round(rate / 20))


mpv = connect(MPV, tries=50)
rate = video_rate()
current = [None, None]


def send(prop, value):
    mpv.sendall((json.dumps({"command": ["set_property", prop, value]}) + "\n").encode())


def apply(*_):
    paused, every = wanted()
    if every and every != current[1]:
        send("vf", "" if every == 1 else f"fps={rate / every:g}")
        current[1] = every
    if paused != current[0]:
        send("pause", paused)
        current[0] = paused


signal.signal(signal.SIGUSR1, apply)
events = connect(f"{HYPR}/.socket2.sock")
apply()
buffer = b""
while True:
    ready, _, _ = select.select([events, mpv], [], [], 20)
    if mpv in ready and not mpv.recv(65536):
        sys.exit(0)
    if events in ready:
        chunk = events.recv(65536)
        if not chunk:
            sys.exit(0)
        buffer += chunk
        *lines, buffer = buffer.split(b"\n")
        if not any(l.startswith(tuple(r.encode() for r in RELEVANT)) for l in lines):
            continue
        time.sleep(0.15)                                       # let animations and bursts settle
    apply()
