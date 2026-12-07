//@ pragma IconTheme Opaline
//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import Quickshell
import Quickshell.Wayland

// The installer, on the live USB. It floats over the real desktop so you can
// see what you're getting; "Try it first" puts it away until you open
// "Install Opaline" from the app grid.
ShellRoot {
    PanelWindow {
        id: win

        screen: Quickshell.screens[0]
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "opaline-installer"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        // soften the desktop behind the card
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.93, 0.95, 0.97, Theme.lite ? 0.9 : 0.55)
            opacity: installer.shown
        }

        Installer {
            id: installer
            anchors.fill: parent
            onDismissed: Qt.quit()
        }
    }
}
