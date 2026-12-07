import QtQuick
import Quickshell.Services.Pipewire

// Where sound goes, how loud, the microphone, and the little UI sounds.
SettingsPage {
    id: page
    title: "Sound"

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var outputs: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var inputs: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio && n.name.indexOf(".monitor") < 0)

    PwObjectTracker {
        objects: [page.sink, page.source]
    }

    function nameOf(node) {
        return node.description || node.nickname || node.name;
    }

    SettingsLabel {
        text: "Output"
    }
    SettingSlider {
        width: page.bodyWidth
        enabled: !!(page.sink && page.sink.audio)
        icon: page.sink && page.sink.audio && page.sink.audio.muted ? Icons.volumeMute : Icons.volume
        value: page.sink && page.sink.audio ? page.sink.audio.volume : 0
        note: enabled ? "" : "No speakers found"
        onMoved: v => {
            page.sink.audio.muted = false;
            page.sink.audio.volume = v;
        }
        onReleased: Sounds.play("audio-volume-change")
        onIconClicked: page.sink.audio.muted = !page.sink.audio.muted
    }
    Repeater {
        model: page.outputs.length > 1 ? page.outputs : []
        delegate: DeviceRow {
            required property var modelData
            width: page.bodyWidth
            icon: Icons.volume
            label: page.nameOf(modelData)
            picked: page.sink === modelData
            onClicked: Pipewire.preferredDefaultAudioSink = modelData
        }
    }

    SettingsLabel {
        text: "Microphone"
    }
    SettingSlider {
        width: page.bodyWidth
        enabled: !!(page.source && page.source.audio)
        icon: Icons.note
        value: page.source && page.source.audio ? page.source.audio.volume : 0
        note: enabled ? (page.source.audio.muted ? "Muted" : "") : "No microphone found"
        onMoved: v => {
            page.source.audio.muted = false;
            page.source.audio.volume = v;
        }
        onIconClicked: page.source.audio.muted = !page.source.audio.muted
    }
    Repeater {
        model: page.inputs.length > 1 ? page.inputs : []
        delegate: DeviceRow {
            required property var modelData
            width: page.bodyWidth
            icon: Icons.note
            label: page.nameOf(modelData)
            picked: page.source === modelData
            onClicked: Pipewire.preferredDefaultAudioSource = modelData
        }
    }

    SettingsLabel {
        text: "Opaline's own sounds"
    }
    SettingsToggle {
        icon: Icons.bell
        label: "UI sounds"
        detail: "Login chime, notifications, the bubble pop"
        checked: Prefs.uiSounds
        onToggled: {
            Prefs.uiSounds = !Prefs.uiSounds;
            Sounds.play("bell");
        }
    }

    component DeviceRow: Rectangle {
        id: row
        property var icon
        property string label
        property bool picked
        signal clicked

        height: 44
        radius: 12
        color: picked ? Theme.alpha(Theme.accent, Theme.dark ? 0.28 : 0.12) : rowHover.hovered ? Theme.surface(0.85) : Theme.surface(0.6)
        border.color: picked ? Theme.alpha(Theme.accent, 0.4) : Theme.edge(0.9)
        Glyph {
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            icon: row.icon
            color: Theme.ink2
            size: 16
        }
        Text {
            x: 42
            width: parent.width - 42 - 40
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: row.label
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: 13
            font.weight: row.picked ? Font.Bold : Font.DemiBold
        }
        Glyph {
            visible: row.picked
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            icon: Icons.check
            color: Theme.accent
            size: 16
            weight: 2.6
        }
        HoverHandler {
            id: rowHover
        }
        TapHandler {
            onTapped: row.clicked()
        }
    }
}
