import QtQuick

// A row that opens a page of its own: icon, name, what it's set to, arrow.
Rectangle {
    id: row

    property var icon
    property string label
    property string value: ""
    property int badge: 0
    signal clicked

    width: parent ? parent.width : 300
    height: 48
    radius: 14
    color: Theme.surface(hover.hovered ? 0.85 : 0.7)
    border.color: Theme.edge(0.9)
    scale: tap.pressed ? 0.98 : 1
    Behavior on scale {
        SpringAnimation {
            spring: 6
            damping: 0.4
        }
    }

    Glyph {
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        icon: row.icon
        color: Theme.ink
        size: 18
    }
    Text {
        x: 44
        anchors.verticalCenter: parent.verticalCenter
        text: row.label
        color: Theme.ink
        font.family: Theme.font
        font.pixelSize: 13
        font.weight: Font.Bold
    }
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        Rectangle {
            visible: row.badge > 0
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(20, badgeText.implicitWidth + 12)
            height: 20
            radius: 10
            color: Theme.accent
            Text {
                id: badgeText
                anchors.centerIn: parent
                text: row.badge > 99 ? "99+" : row.badge
                color: "white"
                font.family: Theme.font
                font.pixelSize: 11
                font.weight: Font.ExtraBold
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: row.value
            color: Theme.ink2
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            icon: Icons.chevron
            size: 14
            color: Theme.ink3
        }
    }
    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        id: tap
        onTapped: row.clicked()
    }
}
