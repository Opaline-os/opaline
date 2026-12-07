import QtQuick

// The logo's two panes spinning apart and drifting back in: the boot screen's
// animation (opaline.script, same timing and proportions), so setup and the
// installer pick up right where boot left off. Set snapped and they finish
// their turn, come home and click together flush, like the end of boot.
Item {
    id: root

    property real size: 96
    property bool running: visible
    property bool snapped: false

    // logo units (shell/assets/mark.svg's 192-unit frame) to pixels
    readonly property real unit: size / 192
    readonly property real drift: size * 0.75
    readonly property real driftX: Math.cos(0.22)
    readonly property real driftY: Math.sin(0.22)

    // room for the panes at their furthest, still turning
    implicitWidth: size * 2.6
    implicitHeight: size * 1.6
    width: implicitWidth
    height: implicitHeight

    // 0..1 through one drift out and back
    property real t: 0
    NumberAnimation on t {
        running: root.running && !root.snapped
        from: 0
        to: 1
        duration: 2600
        loops: Animation.Infinite
    }

    // what's on screen: how far apart (0..1), how far round (degrees), how
    // closed up past the logo's own gap (0..1), and the click's dip
    property real out: 0
    property real turn: 0
    property real close: 0
    property real click: 1

    onTChanged: {
        if (snapped)
            return;
        out = (1 - Math.cos(2 * Math.PI * t)) / 2;
        // slow at the ends, quick in the middle, a full turn per drift
        turn = 360 * (t - Math.sin(2 * Math.PI * t) / (2 * Math.PI));
    }

    onSnappedChanged: {
        if (snapped) {
            finish.restart();
        } else {
            finish.stop();
            close = 0;
            click = 1;
        }
    }
    Component.onCompleted: if (snapped) finish.start()

    SequentialAnimation {
        id: finish
        ParallelAnimation {
            NumberAnimation { target: root; property: "out"; to: 0; duration: 440; easing.type: Easing.OutCubic }
            NumberAnimation { target: root; property: "turn"; to: 360; duration: 440; easing.type: Easing.OutCubic }
        }
        // speeding up into it, like a magnet
        NumberAnimation { target: root; property: "close"; to: 1; duration: 180; easing.type: Easing.InQuad }
        NumberAnimation { target: root; property: "click"; to: 0.82; duration: 80 }
        NumberAnimation { target: root; property: "click"; to: 1; duration: 80 }
    }

    component Pane: Image {
        property real centerX
        property real centerY
        property real direction
        width: 184 * root.unit
        height: width
        sourceSize: Qt.size(width * 2, height * 2)
        x: root.width / 2 + centerX * root.unit + direction * (root.drift * root.out * root.driftX - 10 * root.unit * root.close) - width / 2
        y: root.height / 2 + centerY * root.unit + direction * (root.drift * root.out * root.driftY - 9.5 * root.unit * root.close) - height / 2
        rotation: -direction * root.turn
        opacity: root.click
        smooth: true
        antialiasing: true
    }

    // each pane's image is centered on the pane; these are those centers
    // relative to the logo's, in logo units
    Pane {
        source: "assets/pane-b.svg"
        centerX: 144.5 - 128
        centerY: 167 - 128
        direction: 1
    }
    Pane {
        source: "assets/pane-a.svg"
        centerX: 113 - 128
        centerY: 103.5 - 128
        direction: -1
    }
}
