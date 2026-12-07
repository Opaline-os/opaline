import QtQuick

// The large, light clock over the lock and login screens.
Column {
    id: root

    property bool running: true

    spacing: 2

    Text {
        id: time
        anchors.horizontalCenter: parent.horizontalCenter
        color: Theme.ink
        font.family: Theme.font
        font.pixelSize: 112
        font.weight: Font.Light
        font.letterSpacing: -4
    }
    Text {
        id: date
        anchors.horizontalCenter: parent.horizontalCenter
        color: Theme.ink2
        font.family: Theme.font
        font.pixelSize: 18
        font.weight: Font.DemiBold
    }

    Timer {
        running: root.running
        repeat: true
        triggeredOnStart: true
        interval: 1000
        onTriggered: {
            const now = new Date();
            time.text = Qt.formatTime(now, Prefs.clock24h ? "HH:mm" : "h:mm");
            date.text = Qt.formatDate(now, "dddd, MMMM d");
        }
    }
}
