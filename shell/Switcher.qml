import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Alt+Tab. Windows in the order you last used them; a quick tap flips to the
// one before, holding Alt shows them all. Let go of Alt to switch.
Scope {
    id: root

    // most recently used first; kept here because the toplevel list has no order
    property var recent: []
    readonly property var windows: {
        const all = ToplevelManager.toplevels.values;
        const known = recent.filter(t => all.includes(t));
        return known.concat(all.filter(t => !known.includes(t)));
    }
    property bool open: false
    property bool shown: false
    property int index: 0

    Connections {
        target: ToplevelManager
        function onActiveToplevelChanged() {
            const t = ToplevelManager.activeToplevel;
            if (t)
                root.recent = [t].concat(root.recent.filter(w => w !== t && ToplevelManager.toplevels.values.includes(w)));
        }
    }

    function step(by) {
        if (windows.length < 2)
            return;
        if (!open) {
            open = true;
            index = 0;
            reveal.restart();
            giveUp.restart();
        }
        index = (index + by + windows.length) % windows.length;
        giveUp.restart();
    }
    function commit() {
        if (!open)
            return;
        const t = windows[index];
        close();
        if (t)
            t.activate();
    }
    function close() {
        open = false;
        shown = false;
        reveal.stop();
        giveUp.stop();
    }

    // a quick tap never draws anything; only a held Alt shows the strip
    Timer {
        id: reveal
        interval: 160
        onTriggered: root.shown = root.open
    }
    // if the Alt release somehow never reaches us, don't hang around forever
    Timer {
        id: giveUp
        interval: 8000
        onTriggered: root.commit()
    }

    IpcHandler {
        target: "switcher"
        function next(): void {
            root.step(1);
        }
        function prev(): void {
            root.step(-1);
        }
        function commit(): void {
            root.commit();
        }
        function cancel(): void {
            root.close();
        }
    }

    PanelWindow {
        visible: root.open
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "opaline-switcher"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Item {
            anchors.fill: parent
            focus: true
            Keys.onReleased: event => {
                if (event.key === Qt.Key_Alt || event.key === Qt.Key_Meta || !(event.modifiers & Qt.AltModifier))
                    root.commit();
            }
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape)
                    root.close();
                else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Right)
                    root.step(1);
                else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Left)
                    root.step(-1);
                else if (event.key === Qt.Key_Return)
                    root.commit();
                event.accepted = true;
            }
        }

        Item {
            id: strip
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, cards.implicitWidth + 32)
            height: 168
            opacity: root.shown ? 1 : 0
            scale: root.shown ? 1 : 0.96
            Behavior on opacity {
                NumberAnimation {
                    duration: 120
                }
            }
            Behavior on scale {
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }

            Glass {
                anchors.fill: parent
                radius: 28
            }

            ListView {
                id: cards
                anchors.fill: parent
                anchors.margins: 16
                implicitWidth: root.windows.length * 140 + Math.max(0, root.windows.length - 1) * 8
                orientation: ListView.Horizontal
                spacing: 8
                clip: true
                interactive: false
                model: root.windows
                currentIndex: root.index
                highlightMoveDuration: 140
                preferredHighlightBegin: width / 2 - 70
                preferredHighlightEnd: width / 2 + 70
                highlightRangeMode: ListView.ApplyRange

                delegate: Rectangle {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property bool current: index === root.index
                    readonly property var entry: Apps.entryFor(modelData.appId)
                    width: 140
                    height: cards.height
                    radius: 18
                    color: current ? Theme.alpha(Theme.accent, 0.16) : cardHover.hovered ? Theme.surface(0.5) : "transparent"
                    border.width: current ? 2 : 0
                    border.color: Theme.alpha(Theme.accent, 0.6)

                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 22
                        width: 56
                        height: 56
                        sourceSize: Qt.size(112, 112)
                        source: Apps.iconFor(card.entry ? card.entry.icon : card.modelData.appId)
                    }
                    Column {
                        x: 10
                        y: 92
                        width: parent.width - 20
                        spacing: 2
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: Apps.nameFor(card.modelData.appId, card.entry)
                            color: Theme.ink
                            font.family: Theme.font
                            font.pixelSize: 13
                            font.weight: Font.ExtraBold
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: card.modelData.title
                            color: Theme.ink2
                            font.family: Theme.font
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }
                    }
                    HoverHandler {
                        id: cardHover
                    }
                    TapHandler {
                        onTapped: {
                            root.index = card.index;
                            root.commit();
                        }
                    }
                }
            }
        }
    }
}
