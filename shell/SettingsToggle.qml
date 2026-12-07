import QtQuick

// A settings row with a switch on the end, and an optional second line.
Rectangle {
    id: row

    property var icon
    property string label
    property string detail: ""
    property bool checked
    signal toggled

    width: parent ? parent.width : 300
    height: detail ? 60 : 48
    radius: 14
    color: Theme.surface(0.7)
    border.color: Theme.edge(0.9)
    opacity: enabled ? 1 : 0.5

    Glyph {
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        icon: row.icon
        color: Theme.ink
        size: 18
    }
    Column {
        x: 44
        width: parent.width - 44 - 70
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: row.label
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: 13
            font.weight: Font.Bold
        }
        Text {
            width: parent.width
            visible: row.detail !== ""
            elide: Text.ElideRight
            text: row.detail
            color: Theme.ink2
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.Medium
        }
    }
    Toggle {
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        checked: row.checked
        onToggled: if (row.enabled) row.toggled()
    }
}
