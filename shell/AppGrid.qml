import QtQuick
import Quickshell
import Quickshell.Wayland

// Every app, spread out. Opens from the mark in the dock or the Super key.
// Start typing to filter; Enter opens the first match.
PanelWindow {
    id: win

    property real shown: ShellState.gridOpen ? 1 : 0
    Behavior on shown {
        NumberAnimation {
            duration: 240
            easing.type: Easing.OutCubic
        }
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    visible: shown > 0.001
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "opaline-grid"
    WlrLayershell.keyboardFocus: ShellState.gridOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property var apps: {
        const q = search.text.trim().toLowerCase();
        const all = DesktopEntries.applications.values.filter(e => !e.noDisplay);
        const hits = q === "" ? all : all.filter(e => (Apps.nameFor(e.id, e) + " " + e.name + " " + e.genericName + " " + e.keywords + " " + e.id).toLowerCase().includes(q));
        return hits.sort((a, b) => Apps.nameFor(a.id, a).localeCompare(Apps.nameFor(b.id, b)));
    }

    function launch(entry) {
        entry.execute();
        ShellState.gridOpen = false;
    }

    onVisibleChanged: if (visible) {
        search.text = "";
        search.forceActiveFocus();
    }

    // frosted veil over everything
    Rectangle {
        anchors.fill: parent
        opacity: win.shown
        color: Qt.rgba(238 / 255, 242 / 255, 246 / 255, Theme.solid ? 0.96 : 0.55)
        TapHandler {
            onTapped: ShellState.gridOpen = false
        }
    }

    Item {
        anchors.fill: parent
        opacity: win.shown
        scale: 1.04 - 0.04 * win.shown

        Glass {
            id: field
            width: 520
            height: 50
            radius: 16
            anchors.horizontalCenter: parent.horizontalCenter
            y: 110

            Glyph {
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                icon: Icons.search
                color: Theme.ink2
                size: 18
            }
            TextInput {
                id: search
                x: 48
                width: parent.width - 66
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.ink
                selectionColor: Theme.alpha(Theme.accent, 0.3)
                font.family: Theme.font
                font.pixelSize: 16
                font.weight: Font.DemiBold
                Keys.onEscapePressed: ShellState.gridOpen = false
                Keys.onReturnPressed: if (win.apps.length > 0)
                    win.launch(win.apps[0])
                Keys.onDownPressed: grid.forceActiveFocus()

                Text {
                    visible: search.text === ""
                    text: "Search apps"
                    color: Theme.ink3
                    font: search.font
                }
            }
        }

        GridView {
            id: grid
            readonly property int columns: Math.max(3, Math.min(7, Math.floor((win.width - 240) / cellWidth)))
            width: columns * cellWidth
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: field.bottom
            anchors.topMargin: 44
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 110
            cellWidth: 148
            cellHeight: 136
            clip: true
            model: win.apps
            keyNavigationEnabled: true
            boundsBehavior: Flickable.StopAtBounds
            Keys.onReturnPressed: win.launch(win.apps[currentIndex])
            Keys.onEscapePressed: ShellState.gridOpen = false

            delegate: Item {
                id: cell
                required property var modelData
                required property int index
                width: grid.cellWidth
                height: grid.cellHeight

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 6
                    radius: 18
                    color: hover.hovered || (grid.activeFocus && grid.currentIndex === cell.index) ? Theme.surface(0.6) : "transparent"
                    border.color: hover.hovered ? Theme.edge(0.9) : "transparent"
                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }
                    }
                }
                Image {
                    id: icon
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 18
                    width: 64
                    height: 64
                    sourceSize: Qt.size(128, 128)
                    source: Apps.iconFor(cell.modelData.icon)
                    scale: tap.pressed ? 0.9 : 1
                    Behavior on scale {
                        SpringAnimation {
                            spring: 5
                            damping: 0.32
                        }
                    }
                }
                Text {
                    anchors.top: icon.bottom
                    anchors.topMargin: 10
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width - 20
                    horizontalAlignment: Text.AlignHCenter
                    text: Apps.nameFor(cell.modelData.id, cell.modelData)
                    elide: Text.ElideRight
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }
                HoverHandler {
                    id: hover
                }
                TapHandler {
                    id: tap
                    onTapped: win.launch(cell.modelData)
                }
            }
        }

        Text {
            visible: win.apps.length === 0
            anchors.centerIn: parent
            text: "Nothing called “" + search.text + "” here. Try fewer letters?"
            color: Theme.ink2
            font.family: Theme.font
            font.pixelSize: 15
            font.weight: Font.DemiBold
        }
    }
}
