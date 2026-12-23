// Line icons, 48x48. Each has its own small movement while its card is highlighted.
import QtQuick
import QtQuick.Shapes

Item {
    id: g
    property string kind
    property bool active: false
    property color ink: "white"
    readonly property real w: 2.4
    width: 48; height: 48
    Behavior on ink { ColorAnimation { duration: 200 } }

    component Line: Shape {
        id: line
        property string d
        width: 48; height: 48
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: g.ink; strokeWidth: g.w; fillColor: "transparent"
            capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathSvg { path: line.d }
        }
    }

    Loader {
        anchors.fill: parent
        sourceComponent: ({ lock: lock, reboot: reboot, shutdown: power, logout: logout, suspend: moon, hibernate: zzz })[g.kind]
    }

    Component { id: lock; Item {        // the shackle snaps shut
        Line { d: "M15 22 V15.5 a9 9 0 0 1 18 0 V22"
            y: g.active ? 0 : -4.5
            Behavior on y { NumberAnimation { duration: 460; easing.type: Easing.OutBounce } } }
        Line { d: "M15 22 H33 a5 5 0 0 1 5 5 V36 a5 5 0 0 1 -5 5 H15 a5 5 0 0 1 -5 -5 V27 a5 5 0 0 1 5 -5 Z" }
        Line { d: "M24 29.5 V33.5" }
    } }
    Component { id: reboot; Item {      // one full turn
        Line { id: arrow
            d: "M33.6 12.5 A15 15 0 1 1 15.4 11.7 M7.4 11 L15.4 11.7 L13.3 19.4"
            transformOrigin: Item.Center
            rotation: g.active ? 360 : 0
            Behavior on rotation { enabled: g.active; NumberAnimation { duration: 850; easing.type: Easing.InOutBack; easing.overshoot: 1.1 } } }
    } }
    Component { id: power; Item {       // the ring draws itself, the bar drops in
        id: p
        property real sweep: 290
        SequentialAnimation { running: g.active
            PropertyAction { target: p; property: "sweep"; value: 0 }
            NumberAnimation { target: p; property: "sweep"; to: 290; duration: 620; easing.type: Easing.InOutCubic }
            onStopped: p.sweep = 290 }
        Shape { width: 48; height: 48; preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: g.ink; strokeWidth: g.w; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 24; centerY: 26; radiusX: 15.5; radiusY: 15.5; startAngle: -55; sweepAngle: p.sweep } } }
        Line { id: bar; d: "M24 8 V23"
            SequentialAnimation { running: g.active
                PropertyAction { target: bar; property: "y"; value: -7 }
                PauseAnimation { duration: 260 }
                NumberAnimation { target: bar; property: "y"; to: 0; duration: 420; easing.type: Easing.OutBounce }
                onStopped: bar.y = 0 } }
    } }
    Component { id: logout; Item {      // the arrow keeps heading for the door
        Line { d: "M21 8 H14 a5 5 0 0 0 -5 5 V35 a5 5 0 0 0 5 5 H21" }
        Line { id: go; d: "M20 24 H40 M32.5 16.5 L40 24 L32.5 31.5"
            SequentialAnimation { running: g.active; loops: Animation.Infinite
                NumberAnimation { target: go; property: "x"; to: 5; duration: 420; easing.type: Easing.InOutSine }
                NumberAnimation { target: go; property: "x"; to: 0; duration: 520; easing.type: Easing.InOutSine }
                onStopped: go.x = 0 } }
    } }
    Component { id: moon; Item {        // rocks to rest while two stars come out
        Line { d: "M39.5 28 A16 16 0 1 1 20 8.5 A12.6 12.6 0 0 0 39.5 28 Z"
            transformOrigin: Item.Center; rotation: g.active ? 0 : -16
            Behavior on rotation { NumberAnimation { duration: 900; easing.type: Easing.OutElastic; easing.amplitude: 1; easing.period: 0.6 } } }
        Repeater { model: [[33, 11, 3.6, 120], [41, 18.5, 2.4, 300]]
            Shape { id: star
                required property var modelData
                readonly property real r: modelData[2]
                x: modelData[0] - r; y: modelData[1] - r; width: 2 * r; height: 2 * r
                scale: 0; preferredRendererType: Shape.CurveRenderer
                states: State { name: "out"; when: g.active; PropertyChanges { star.scale: 1; star.rotation: 90 } }
                transitions: [ Transition { to: "out"; SequentialAnimation { PauseAnimation { duration: star.modelData[3] }
                    NumberAnimation { properties: "scale,rotation"; duration: 480; easing.type: Easing.OutBack } } },
                    Transition { NumberAnimation { properties: "scale,rotation"; duration: 160 } } ]
                ShapePath { strokeWidth: -1; fillColor: g.ink
                    PathSvg { path: `M${star.r} 0 Q${star.r} ${star.r} ${2 * star.r} ${star.r} Q${star.r} ${star.r} ${star.r} ${2 * star.r} Q${star.r} ${star.r} 0 ${star.r} Q${star.r} ${star.r} ${star.r} 0 Z` } } } }
    } }
    Component { id: zzz; Item {         // the z's float up one after another
        Repeater { model: ["M8 31 H16 L8 40 H16", "M19 20 H28 L19 30 H28", "M31 8 H41 L31 19 H41"]
            Line { id: z
                required property int index
                required property string modelData
                d: modelData
                SequentialAnimation { running: g.active; loops: Animation.Infinite
                    PauseAnimation { duration: z.index * 180 }
                    NumberAnimation { target: z; property: "y"; to: -4; duration: 420; easing.type: Easing.OutSine }
                    NumberAnimation { target: z; property: "y"; to: 0; duration: 520; easing.type: Easing.InOutSine }
                    PauseAnimation { duration: 500 - z.index * 180 + 20 }
                    onStopped: z.y = 0 } } }
    } }
}
