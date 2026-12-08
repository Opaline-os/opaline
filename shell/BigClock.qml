import QtQuick

// The large, light clock over the lock and login screens.
Column {
    id: root

    // a line under the date, like "Good evening, Sam"
    property string hello: ""

    spacing: 2

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8

        Text {
            id: time
            text: Clock.time
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: 112
            font.weight: Font.Light
            font.letterSpacing: -4
        }
        // AM or PM, small and sitting on the baseline
        Text {
            visible: Clock.ampm !== ""
            anchors.baseline: time.baseline
            text: Clock.ampm
            color: Theme.ink2
            font.family: Theme.font
            font.pixelSize: 28
            font.weight: Font.DemiBold
            font.letterSpacing: 1
        }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Clock.longDate
        color: Theme.ink2
        font.family: Theme.font
        font.pixelSize: 18
        font.weight: Font.DemiBold
    }
    Text {
        visible: root.hello !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        topPadding: 10
        text: root.hello
        color: Theme.ink3
        font.family: Theme.font
        font.pixelSize: 15
        font.weight: Font.DemiBold
    }
}
