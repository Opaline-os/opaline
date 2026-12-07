//@ pragma IconTheme Opaline
//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// The login screen (run by opaline-greeter under greetd), and first-time setup
// (the same thing run by setup-session as opaline-setup, the first session of
// each boot). Setup happens once per computer: after it has run (setup-finish
// leaves /var/lib/opaline/setup-done behind) this is always the login screen.
ShellRoot {
    id: root

    property bool setupRan: true
    property bool checked: false
    readonly property bool ready: Accounts.loaded && checked
    readonly property bool setup: ready && Accounts.empty && !setupRan
    readonly property bool setupSession: Quickshell.env("OPALINE_SETUP_SESSION") === "1"

    // the setup session can't log anyone in; with nothing to set up, it steps
    // aside for the real login screen. (Reads the parts, not `setup`: that
    // binding may not have caught up yet when this runs.)
    onReadyChanged: if (ready && setupSession && !(Accounts.empty && !setupRan))
        Qt.quit()

    Process {
        running: true
        command: ["test", "-e", "/var/lib/opaline/setup-done"]
        // the linter has no type info for QProcess::ExitStatus; the handler is fine
        // qmllint disable signal-handler-parameters
        onExited: code => {
            root.setupRan = code === 0;
            root.checked = true;
        }
        // qmllint enable signal-handler-parameters
    }

    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            id: win
            required property var modelData
            readonly property bool main: modelData === Quickshell.screens[0]

            screen: modelData
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            color: "#eef2f6"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "opaline-greeter"
            WlrLayershell.keyboardFocus: main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            Backdrop {
                anchors.fill: parent
            }

            Loader {
                anchors.fill: parent
                active: win.main && root.ready
                sourceComponent: root.setup ? setupPage : loginPage
            }
        }
    }

    Component {
        id: loginPage
        GreeterLogin {}
    }
    Component {
        id: setupPage
        Setup {}
    }
}
