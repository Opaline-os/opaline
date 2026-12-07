import QtQuick
import QtQuick.Effects

// A pane of glass. The compositor blurs what's behind it (see the layer rules
// in hyprland.lua); this draws the tint, the edge light and the shadow.
//
// smoke: the dark glass of the bars. Otherwise: the light frost of windows.
Item {
    id: root

    property bool smoke: false
    property real radius: 20
    property bool shadow: true
    readonly property bool drawShadow: shadow && !Theme.lite

    readonly property real shadowBlur: smoke ? 50 : 90
    readonly property real shadowY: smoke ? 18 : 36
    readonly property real pad: shadowBlur + shadowY

    // CSS box-shadow never draws underneath the box. Qt's does, and through
    // see-through glass that reads as a dirty tint, so cut the box out of it.
    Item {
        id: shadowLayer
        visible: root.drawShadow
        x: -root.pad
        y: -root.pad
        width: root.width + root.pad * 2
        height: root.height + root.pad * 2
        layer.enabled: root.drawShadow
        layer.effect: MultiEffect {
            maskEnabled: true
            maskInverted: true
            maskSource: cutout
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        RectangularShadow {
            x: root.pad
            y: root.pad
            width: root.width
            height: root.height
            radius: root.radius
            offset: Qt.vector2d(0, root.shadowY)
            blur: root.shadowBlur
            color: root.smoke ? Qt.rgba(20 / 255, 36 / 255, 60 / 255, 0.28) : Qt.rgba(28 / 255, 62 / 255, 104 / 255, 0.16)
        }
        RectangularShadow {
            visible: !root.smoke
            x: root.pad
            y: root.pad
            width: root.width
            height: root.height
            radius: root.radius
            offset: Qt.vector2d(0, 3)
            blur: 10
            color: Qt.rgba(28 / 255, 62 / 255, 104 / 255, 0.07)
        }
    }

    Item {
        id: cutout
        visible: false
        layer.enabled: root.drawShadow
        width: shadowLayer.width
        height: shadowLayer.height
        Rectangle {
            x: root.pad
            y: root.pad
            width: root.width
            height: root.height
            radius: root.radius
            color: "white"
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        border.width: 1
        border.color: root.smoke ? Qt.rgba(1, 1, 1, 0.10) : Theme.edge(0.85)
        gradient: Gradient {
            GradientStop {
                position: 0
                color: root.smoke ? Qt.rgba(36 / 255, 44 / 255, 56 / 255, Theme.solid ? 0.97 : 0.76) : Theme.dark ? Qt.rgba(40 / 255, 48 / 255, 60 / 255, Theme.solid ? 0.98 : 0.78) : Qt.rgba(1, 1, 1, Theme.solid ? 0.98 : 0.74)
            }
            GradientStop {
                position: 1
                color: root.smoke ? Qt.rgba(24 / 255, 30 / 255, 40 / 255, Theme.solid ? 0.98 : 0.80) : Theme.dark ? Qt.rgba(28 / 255, 34 / 255, 44 / 255, Theme.solid ? 0.98 : 0.72) : Qt.rgba(250 / 255, 252 / 255, 1, Theme.solid ? 0.97 : 0.58)
            }
        }
    }

    // the 1px light catching the top edge
    Rectangle {
        x: root.radius * 0.7
        y: 1
        width: root.width - x * 2
        height: 1
        color: root.smoke || Theme.dark ? Qt.rgba(1, 1, 1, 0.14) : "white"
    }
}
