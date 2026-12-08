import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: Theme.dark ? "#0e1520" : "#eef2f6"
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "opaline-wallpaper"

    // Opaline's own wallpapers each have a night version (swell-dark.png and
    // so on) that dark mode fades over to. Anyone else's picture gets dusk
    // laid over it instead.
    readonly property var builtIn: /^(\/usr\/share\/backgrounds\/opaline\/[a-z]+)\.png$/.exec(Prefs.wallpaper)
    readonly property string nightSource: builtIn ? builtIn[1] + "-dark.png" : ""

    Image {
        anchors.fill: parent
        source: "file://" + Prefs.wallpaper
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(win.width * 2, win.height * 2)
        asynchronous: true
        smooth: true
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 600
                easing.type: Easing.OutCubic
            }
        }
    }

    Image {
        id: night
        anchors.fill: parent
        source: win.nightSource ? "file://" + win.nightSource : ""
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(win.width * 2, win.height * 2)
        asynchronous: true
        smooth: true
        opacity: Theme.dark && status === Image.Ready ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 1200
                easing.type: Easing.InOutQuad
            }
        }
    }

    // someone else's picture: dusk settles over it instead
    Rectangle {
        anchors.fill: parent
        opacity: Theme.dark && night.status !== Image.Ready ? 1 : 0
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.rgba(10 / 255, 16 / 255, 30 / 255, 0.66)
            }
            GradientStop {
                position: 1
                color: Qt.rgba(18 / 255, 24 / 255, 42 / 255, 0.5)
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: 900
                easing.type: Easing.InOutQuad
            }
        }
    }
}
