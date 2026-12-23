// Power menu. Started by hypr/scripts/Wlogout.sh, quits when it closes, so it costs nothing in between.
// Colours come from ~/.config/sakura/colors.css, so it follows whichever theme is on.
// Testing: POWERMENU_SCREEN=<output> shows it there without taking the keyboard, and logs actions instead of running them.
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    readonly property string testScreen: Quickshell.env("POWERMENU_SCREEN") ?? ""
    readonly property bool testing: testScreen !== ""

    // ---- colours
    FileView { id: css; path: Quickshell.env("HOME") + "/.config/sakura/colors.css"; blockLoading: true }
    readonly property var palette: {
        const found = {};
        const rule = /@define-color\s+(\w+)\s+(#[0-9a-fA-F]{6})/g, source = css.text();
        for (let m = rule.exec(source); m; m = rule.exec(source)) found[m[1]] = m[2];
        return found;
    }
    readonly property color ground: palette.bg ?? "#151517"
    readonly property color ink: palette.fg ?? "#d6d7e2"
    readonly property color quiet: palette.dim ?? "#a0a1b0"
    readonly property color accent: palette.glow ?? palette.accent ?? "#8b8dad"
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }

    // ---- actions. "stay" keeps the screen dark until the machine goes down
    property bool canHibernate: false
    readonly property var all: [
        { icon: "lock",      label: "Lock",      doing: "Locking",        key: "L", wait: 380, run: "$HOME/.config/hypr/scripts/LockScreen.sh" },
        { icon: "reboot",    label: "Reboot",    doing: "Rebooting",      key: "R", wait: 900, stay: true, run: "systemctl reboot" },
        { icon: "shutdown",  label: "Shutdown",  doing: "Shutting down",  key: "S", wait: 900, stay: true, run: "systemctl poweroff" },
        { icon: "logout",    label: "Logout",    doing: "Logging out",    key: "E", wait: 900, stay: true, run: "hyprctl dispatch 'hl.dsp.exit()'" },
        { icon: "suspend",   label: "Suspend",   doing: "Going to sleep", key: "U", wait: 700, run: "systemctl suspend" },
        { icon: "hibernate", label: "Hibernate", doing: "Hibernating",    key: "H", wait: 900, run: "systemctl hibernate" }
    ]
    readonly property var actions: all.filter(a => a.icon !== "hibernate" || canHibernate)

    Process {   // needs swap space; without it the button would do nothing
        running: true
        command: ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "CanHibernate"]
        stdout: StdioCollector { onStreamFinished: root.canHibernate = text.includes('"yes"') }
    }

    // ---- state
    property int current: -1        // highlighted card
    property int chosen: -1         // card that was pressed
    property bool open: false       // cards are in
    property bool dark: false       // machine is going down
    property real charge: 0         // ring around the chosen icon

    function choose(i) {
        if (chosen >= 0 || !open || i < 0 || i >= actions.length) return;
        current = i; chosen = i;
        charging.duration = actions[i].wait; charging.restart();
    }
    function cancel() { if (dark) { Qt.quit(); return; } charging.stop(); charge = 0; chosen = -1; }   // once dark, just give the screen back
    function close() { if (!open) return; charging.stop(); open = false; leave.start(); }
    function fire() {
        const a = actions[chosen];
        if (a.stay) { dark = true; launch(a); giveUp.start(); }
        else { open = false; leave.then = a; leave.start(); }
    }
    function launch(a) {
        if (testing) console.log("WOULD RUN:", a.run);
        else Quickshell.execDetached(["sh", "-c", a.run]);
    }
    NumberAnimation { id: charging; target: root; property: "charge"; from: 0; to: 1; easing.type: Easing.InOutSine; onFinished: root.fire() }
    Timer { id: leave; property var then: null; interval: 230; onTriggered: { if (then) root.launch(then); Qt.quit(); } }
    Timer { id: giveUp; interval: 15000; onTriggered: Qt.quit() }   // something refused to stop: give the screen back
    Timer { running: true; interval: 30; onTriggered: root.open = true }

    IpcHandler {
        target: "powermenu"
        function close(): void { root.close(); }
        function highlight(i: int): void { root.current = i; }
        function press(i: int): void { if (root.testing) root.choose(i); }
        function esc(): void { root.chosen >= 0 ? root.cancel() : root.close(); }
    }

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => s.name === (root.testing ? root.testScreen : Hyprland.focusedMonitor?.name)) ?? Quickshell.screens[0]
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "powermenu"
        WlrLayershell.keyboardFocus: root.testing ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive

        // ---- backdrop; Hyprland blurs and fades what is behind it
        Rectangle {
            anchors.fill: parent
            color: root.alpha(root.ground, root.dark ? 1 : 0.66)
            Behavior on color { ColorAnimation { duration: 700; easing.type: Easing.InOutQuad } }
        }

        // ---- a few petals drifting past, moved 30 times a second rather than at the full rate of the screen
        property real drift: 0
        Timer { running: root.open && !root.dark; repeat: true; interval: 33; onTriggered: win.drift += 0.033 }
        Repeater {
            model: 14
            Item {
                id: petal
                required property int index
                readonly property real r1: Math.abs(Math.sin(index * 12.9898) * 43758.5453) % 1
                readonly property real r2: Math.abs(Math.sin(index * 78.233 + 4) * 12543.123) % 1
                readonly property real r3: Math.abs(Math.sin(index * 37.719 + 9) * 24634.634) % 1
                readonly property real t: win.drift / (15 + r3 * 12)
                readonly property real f: (t + r2) % 1
                x: win.width * (1.12 * r1 + 0.10) - f * win.width * 0.30 + Math.sin(f * 9 + r3 * 6) * 26
                y: -30 + f * (win.height + 60)
                opacity: (root.open && !root.dark ? 1 : 0) * (0.14 + 0.24 * r3) * Math.min(1, f * 8, (1 - f) * 8)
                Behavior on opacity { NumberAnimation { duration: 420 } }
                Shape {
                    width: 14; height: 14; scale: 1.1 + petal.r2 * 1.1
                    preferredRendererType: Shape.CurveRenderer
                    transform: [
                        Rotation { origin.x: 7; origin.y: 7; angle: petal.f * 540 + petal.r1 * 360 },
                        Rotation { origin.x: 7; origin.y: 7; axis { x: 1; y: 0.4; z: 0 } angle: Math.sin(petal.f * 14 + petal.r3 * 6) * 58 }
                    ]
                    ShapePath {
                        strokeWidth: -1; fillColor: Qt.lighter(root.accent, 1.25)
                        PathSvg { path: "M7 0 C11.5 2.5 12.5 8 8.6 13 L7 11.6 L5.4 13 C1.5 8 2.5 2.5 7 0 Z" }
                    }
                }
            }
        }

        MouseArea { anchors.fill: parent; onClicked: root.chosen >= 0 ? root.cancel() : root.close() }

        // ---- the row of cards. Positions are worked out for each state and everything glides to them
        Item {
            id: row
            readonly property real u: Math.min(win.width / 1920, win.height / 1080)
            readonly property int n: root.actions.length
            readonly property real gap: 14 * u
            readonly property real base: 184 * u
            readonly property real wide: 272 * u
            readonly property real slim: base - (wide - base) / Math.max(1, n - 1)
            readonly property real tall: 252 * u
            function cardWidth(i) { return root.chosen >= 0 ? (i === root.chosen ? wide : slim) : root.current < 0 ? base : i === root.current ? wide : slim; }
            function cardX(i) {
                if (i === root.chosen) return (width - wide) / 2;      // the pressed card takes the centre
                let x = 0;
                for (let k = 0; k < i; k++) x += cardWidth(k) + gap;
                return x;
            }
            function at(px) {
                for (let i = 0; i < n; i++) if (px < cardX(i) + cardWidth(i) + gap / 2) return i;
                return n - 1;
            }
            width: n * base + (n - 1) * gap; height: tall
            anchors.centerIn: parent

            // soft light that trails behind the highlighted card
            Shape {
                id: halo
                readonly property real size: 620 * row.u
                property real cx: root.current >= 0 ? row.cardX(root.current) + row.cardWidth(root.current) / 2 : row.width / 2
                x: cx - size / 2; y: row.tall / 2 - size / 2; width: size; height: size
                opacity: root.open && root.current >= 0 && !root.dark ? (root.chosen >= 0 ? 1 : 0.75) : 0
                scale: root.chosen >= 0 ? 1.25 : 1
                Behavior on cx { SpringAnimation { spring: 2.2; damping: 0.30; mass: 1.1 } }
                Behavior on opacity { NumberAnimation { duration: 380 } }
                Behavior on scale { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
                ShapePath {
                    strokeWidth: -1
                    fillGradient: RadialGradient {
                        centerX: halo.size / 2; centerY: halo.size / 2; centerRadius: halo.size / 2; focalX: centerX; focalY: centerY
                        GradientStop { position: 0.0; color: root.alpha(root.accent, 0.34) }
                        GradientStop { position: 0.35; color: root.alpha(root.accent, 0.15) }
                        GradientStop { position: 0.7; color: root.alpha(root.accent, 0.035) }
                        GradientStop { position: 1.0; color: root.alpha(root.accent, 0) }
                    }
                    PathAngleArc { centerX: halo.size / 2; centerY: halo.size / 2; radiusX: halo.size / 2; radiusY: halo.size / 2; startAngle: 0; sweepAngle: 360 }
                }
            }

            Repeater {
                model: root.actions
                Item {
                    id: card
                    required property int index
                    required property var modelData
                    readonly property bool on: root.current === index
                    readonly property bool picked: root.chosen === index
                    readonly property bool aside: root.chosen >= 0 && !picked
                    property real enter: 0      // 0 below and hidden, 1 in place

                    width: row.cardWidth(index); height: row.tall
                    x: row.cardX(index)
                    y: (1 - enter) * 70 * row.u + (aside ? 46 * row.u : 0) - (on && !picked ? 8 * row.u : 0)
                    opacity: Math.min(1, Math.max(0, enter)) * (aside || (root.dark && !picked) ? 0 : 1)
                    scale: 0.90 + 0.10 * enter
                    Behavior on x { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }
                    Behavior on width { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }
                    Behavior on y { enabled: card.enter === 1; NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                    Behavior on opacity { enabled: card.enter === 1; NumberAnimation { duration: 240 } }

                    states: State { name: "in"; when: root.open; PropertyChanges { card.enter: 1 } }
                    transitions: [
                        Transition { to: "in"; SequentialAnimation {
                            PauseAnimation { duration: 60 + card.index * 55 }
                            NumberAnimation { property: "enter"; duration: 520; easing.type: Easing.OutBack; easing.overshoot: 1.5 } } },
                        Transition { from: "in"; SequentialAnimation {
                            PauseAnimation { duration: card.picked ? 0 : Math.abs(card.index - Math.max(0, root.current)) * 14 }
                            NumberAnimation { property: "enter"; duration: 170; easing.type: Easing.InCubic } } }
                    ]

                    Rectangle {     // glass
                        anchors.fill: parent; radius: 22 * row.u
                        color: card.on ? root.alpha(root.accent, 0.24) : root.alpha(root.ink, 0.055)
                        border { width: 1; color: card.on ? root.alpha(root.accent, 0.75) : root.alpha(root.ink, 0.13) }
                        opacity: root.dark ? 0 : 1
                        Behavior on color { ColorAnimation { duration: 220 } }
                        Behavior on border.color { ColorAnimation { duration: 220 } }
                        Behavior on opacity { NumberAnimation { duration: 500 } }
                    }
                    Text {          // its key
                        anchors { top: parent.top; right: parent.right; margins: 16 * row.u }
                        text: card.modelData.key; color: card.on ? root.ink : root.quiet
                        opacity: root.chosen >= 0 ? 0 : card.on ? 0.95 : 0.5
                        font { family: "Adwaita Sans"; pixelSize: 13 * row.u; weight: Font.DemiBold }
                        Behavior on opacity { NumberAnimation { duration: 200 } }
                    }
                    Item {          // icon, with the ring that fills before anything happens
                        id: mark
                        width: 96 * row.u; height: width
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 56 * row.u - (card.on ? 6 * row.u : 0)
                        Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
                        Shape {
                            anchors.fill: parent; opacity: card.picked ? 1 : 0
                            preferredRendererType: Shape.CurveRenderer
                            Behavior on opacity { NumberAnimation { duration: 160 } }
                            ShapePath {
                                strokeColor: root.alpha(root.ink, 0.12); strokeWidth: 3 * row.u; fillColor: "transparent"
                                PathAngleArc { centerX: mark.width / 2; centerY: mark.height / 2; radiusX: mark.width / 2 - 3; radiusY: radiusX; startAngle: -90; sweepAngle: 360 }
                            }
                            ShapePath {
                                strokeColor: root.accent; strokeWidth: 3 * row.u; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                                PathAngleArc { centerX: mark.width / 2; centerY: mark.height / 2; radiusX: mark.width / 2 - 3; radiusY: radiusX; startAngle: -90; sweepAngle: 360 * (card.picked ? root.charge : 0) }
                            }
                        }
                        Glyph {
                            anchors.centerIn: parent
                            kind: card.modelData.icon; active: card.on; ink: card.on ? root.ink : root.quiet
                            scale: row.u * (card.picked ? 1.12 : card.on ? 1.55 : 1.28)
                            Behavior on scale { NumberAnimation { duration: 340; easing.type: Easing.OutBack; easing.overshoot: 2 } }
                        }
                    }
                    Text {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 34 * row.u }
                        text: card.picked ? card.modelData.doing : card.modelData.label
                        color: card.on ? root.ink : root.quiet
                        font { family: "Adwaita Sans"; pixelSize: 17 * row.u; weight: card.on ? Font.DemiBold : Font.Normal }
                        Behavior on color { ColorAnimation { duration: 200 } }
                    }
                }
            }

            // one area for the whole row: which card is under the pointer is worked out from where cards end up,
            // so nothing flickers while they are still moving
            MouseArea {
                anchors.fill: parent; hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPositionChanged: m => { if (root.chosen < 0) root.current = row.at(m.x); }
                onExited: if (root.chosen < 0) root.current = -1
                onClicked: m => { root.chosen >= 0 ? root.cancel() : root.choose(row.at(m.x)); }
            }
        }

        Text {
            anchors { horizontalCenter: parent.horizontalCenter; top: row.bottom; topMargin: 44 * row.u }
            FileView { id: up; path: "/proc/uptime"; blockLoading: true }
            readonly property int minutes: parseInt(up.text()) / 60
            text: root.chosen >= 0 ? (root.dark ? "" : "Esc to cancel")
                : "Up " + (minutes >= 60 ? Math.floor(minutes / 60) + " h " : "") + minutes % 60 + " min"
            color: root.quiet; opacity: root.open ? 0.85 : 0
            font { family: "Adwaita Sans"; pixelSize: 14 * row.u }
            Behavior on opacity { NumberAnimation { duration: 300 } }
        }

        Item {
            focus: true
            Keys.onPressed: e => {
                const n = root.actions.length, busy = root.chosen >= 0;
                e.accepted = true;
                if (e.key === Qt.Key_Escape) busy ? root.cancel() : root.close();
                else if (busy) return;
                else if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) root.current = (root.current + 1) % n;
                else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backtab) root.current = (root.current <= 0 ? n : root.current) - 1;
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) root.choose(root.current);
                else root.choose(root.actions.findIndex(a => a.key === e.text.toUpperCase()));
            }
        }
    }
}
