import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire

// Settings. Grab the right edge of the screen and pull: a bubble of glass
// swells out from where you grabbed, follows your hand, and settles into the
// panel when you let go (or springs back if you didn't pull far enough).
Scope {
    id: root

    // 0 = tucked away, 1 = fully open; a touch past 1 while you over-pull
    property real progress: 0
    // where along the edge the bubble grows from
    property real pullY: 500
    property bool dragging: false
    property var screen: Quickshell.screens[0]

    readonly property real panelWidth: 380

    Connections {
        target: ShellState
        function onSettingsOpenChanged() {
            if (ShellState.settingsOpen)
                Sounds.play("opaline-bubble");
        }
    }

    function settle(open) {
        if (ShellState.settingsOpen !== open)
            ShellState.settingsOpen = open;
        spring.to = open ? 1 : 0;
        spring.restart();
    }

    Connections {
        target: ShellState
        function onSettingsOpenChanged() {
            if (root.dragging)
                return;
            if (ShellState.settingsOpen && root.progress < 0.05)
                root.pullY = panel.height * 0.62;
            spring.to = ShellState.settingsOpen ? 1 : 0;
            spring.restart();
        }
    }

    SpringAnimation {
        id: spring
        target: root
        property: "progress"
        spring: 2.6
        damping: 0.2
        epsilon: 0.0015
    }

    // A few pixels along every screen's right edge that you can grab.
    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            id: edge
            required property var modelData
            screen: modelData

            anchors {
                top: true
                bottom: true
                right: true
            }
            implicitWidth: 3
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            visible: !ShellState.settingsOpen || root.dragging
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "opaline-edge"

            MouseArea {
                id: grab
                anchors.fill: parent
                hoverEnabled: true

                property real lastX: 0
                property real lastT: 0
                property real velocity: 0

                onEntered: if (!ShellState.settingsOpen)
                    peek.restart()
                onExited: {
                    peek.stop();
                    if (!pressed && !ShellState.settingsOpen && root.progress < 0.2)
                        root.settle(false);
                }
                onPressed: mouse => {
                    peek.stop();
                    spring.stop();
                    root.screen = edge.modelData;
                    root.dragging = true;
                    root.pullY = mouse.y;
                    lastX = mouse.x;
                    lastT = Date.now();
                    velocity = 0;
                }
                onPositionChanged: mouse => {
                    if (!pressed)
                        return;
                    const now = Date.now();
                    const dt = Math.max(1, now - lastT);
                    velocity = 0.6 * velocity + 0.4 * ((lastX - mouse.x) / dt);
                    lastX = mouse.x;
                    lastT = now;
                    const raw = -mouse.x / root.panelWidth;
                    // past fully open it resists, like stretching something elastic
                    root.progress = raw <= 1 ? Math.max(0, raw) : 1 + (1 - Math.exp(-(raw - 1) * 2)) * 0.12;
                    root.pullY = mouse.y;
                }
                onReleased: {
                    root.dragging = false;
                    // a quick flick opens it even if it's barely out
                    root.settle(root.progress > 0.32 || velocity > 0.6);
                }
            }

            // rest on the edge for a beat and a sliver peeks out, so you know it's there
            Timer {
                id: peek
                interval: 260
                onTriggered: {
                    root.screen = edge.modelData;
                    root.pullY = grab.mouseY;
                    spring.to = 0.05;
                    spring.restart();
                }
            }
        }
    }

    PanelWindow {
        id: panel
        screen: root.screen

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        visible: root.progress > 0.002 || root.dragging
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "opaline-settings"
        WlrLayershell.keyboardFocus: ShellState.settingsOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        mask: Region {
            item: ShellState.settingsOpen && !root.dragging ? outside : bubbleBounds
        }

        // where the panel sits once it's settled
        readonly property real x1: width - 16
        readonly property real x0: x1 - root.panelWidth
        readonly property real y0: 14
        readonly property real y1: height - 88

        readonly property var outline: Bubble.outline(width, height, x0, y0, x1, y1, 26, root.progress, root.pullY)
        readonly property var shadowOutline: outline.map(p => Qt.point(p.x, p.y + 26))
        readonly property rect bounds: Bubble.bounds(outline)

        // a click anywhere outside the panel tucks it away
        MouseArea {
            id: outside
            anchors.fill: parent
            onClicked: root.settle(false)
        }
        Item {
            id: bubbleBounds
            x: panel.bounds.x
            y: panel.bounds.y
            width: panel.bounds.width
            height: panel.bounds.height
        }

        // soft shadow, with the bubble cut out of it so the glass stays clean
        Shape {
            id: shadow
            anchors.fill: parent
            visible: !Theme.lite
            preferredRendererType: Shape.CurveRenderer
            layer.enabled: !Theme.lite
            layer.effect: MultiEffect {
                blurEnabled: true
                blur: 1.0
                blurMax: 64
                maskEnabled: true
                maskInverted: true
                maskSource: cut
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }
            ShapePath {
                strokeColor: "transparent"
                fillColor: Qt.rgba(28 / 255, 62 / 255, 104 / 255, 0.2 * Math.min(1, root.progress * 3))
                PathPolyline {
                    path: panel.shadowOutline
                }
            }
        }
        Shape {
            id: cut
            anchors.fill: parent
            visible: false
            layer.enabled: !Theme.lite
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"
                fillColor: "white"
                PathPolyline {
                    path: panel.outline
                }
            }
        }

        // the glass itself
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Theme.edge(0.85)
                strokeWidth: 1
                fillGradient: LinearGradient {
                    x1: 0
                    y1: panel.y0
                    x2: 0
                    y2: panel.y1
                    GradientStop {
                        position: 0
                        color: Theme.dark ? Qt.rgba(40 / 255, 48 / 255, 60 / 255, Theme.solid ? 0.98 : 0.78) : Qt.rgba(1, 1, 1, Theme.solid ? 0.98 : 0.74)
                    }
                    GradientStop {
                        position: 1
                        color: Theme.dark ? Qt.rgba(28 / 255, 34 / 255, 44 / 255, Theme.solid ? 0.98 : 0.72) : Qt.rgba(250 / 255, 252 / 255, 1, Theme.solid ? 0.97 : 0.58)
                    }
                }
                PathPolyline {
                    path: panel.outline
                }
            }
        }

        SettingsContent {
            readonly property real shown: Bubble.smooth(0.78, 1.0, root.progress)
            x: panel.x0
            y: panel.y0
            width: root.panelWidth
            height: panel.y1 - panel.y0
            opacity: shown
            scale: 0.97 + 0.03 * shown
            transformOrigin: Item.Right
            enabled: ShellState.settingsOpen
            onCloseRequested: root.settle(false)
        }
    }
}
