import QtQuick

// A page inside Settings: back arrow, title, and whatever goes under it.
// Pages that bring their own scrolling list set scrolls: false. In the
// Settings window (embedded) there's no back arrow, a bigger title, and the
// content keeps to a readable width instead of stretching across.
Item {
    id: page

    property string title
    property bool scrolls: true
    property bool embedded: false
    default property alias content: body.data
    readonly property real bodyWidth: embedded ? Math.min(width - 64, 640) : width - 40
    readonly property real margin: Math.round((width - bodyWidth) / 2)
    signal back

    Item {
        id: header
        x: page.margin
        y: page.embedded ? 30 : 20
        width: page.bodyWidth
        height: page.embedded ? 36 : 30
        Rectangle {
            id: backButton
            visible: !page.embedded
            width: 30
            height: 30
            radius: 10
            color: backHover.hovered ? Theme.wash(0.08) : "transparent"
            Glyph {
                anchors.centerIn: parent
                icon: Icons.back
                color: Theme.ink
                size: 16
            }
            HoverHandler {
                id: backHover
                cursorShape: Qt.PointingHandCursor
            }
            TapHandler {
                onTapped: page.back()
            }
        }
        Text {
            x: page.embedded ? 0 : 40
            anchors.verticalCenter: parent.verticalCenter
            text: page.title
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: page.embedded ? 24 : 18
            font.weight: Font.ExtraBold
            font.letterSpacing: page.embedded ? -0.4 : 0
        }
    }

    Flickable {
        id: scroller
        x: 0
        y: header.y + header.height + 12
        width: parent.width
        height: parent.height - y
        contentHeight: page.scrolls ? body.implicitHeight + 24 : height
        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.StopAtBounds
        interactive: page.scrolls && contentHeight > height
        clip: true

        Column {
            id: body
            x: page.margin
            width: page.bodyWidth
            height: page.scrolls ? implicitHeight : scroller.height - 20
            spacing: 12
        }
    }
}
