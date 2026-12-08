import QtQuick
import QtQuick.Shapes

// A line icon drawn from SVG path data on a 24×24 grid, so it stays crisp at
// any size and takes any color. Paths live in Icons.qml.
Item {
    id: root

    property var icon: Icons.wifi
    property color color: Theme.ink
    property real size: 16
    property real weight: 2.2

    implicitWidth: size
    implicitHeight: size

    Shape {
        width: 24
        height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.icon && root.icon.stroke ? root.color : "transparent"
            strokeWidth: root.weight
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg {
                path: (root.icon && root.icon.stroke) || "M0 0"
            }
        }
        ShapePath {
            strokeColor: "transparent"
            fillColor: root.icon && root.icon.fill ? root.color : "transparent"
            PathSvg {
                path: (root.icon && root.icon.fill) || "M0 0"
            }
        }
    }
}
