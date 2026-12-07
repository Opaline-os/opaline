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
    color: "#eef2f6"
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "opaline-wallpaper"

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

    // dark mode: dusk settles over the same wallpaper instead of swapping it
    Rectangle {
        anchors.fill: parent
        opacity: Theme.dark ? 1 : 0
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
