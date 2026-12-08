pragma Singleton
import QtQuick
import Quickshell

// What's open right now. Bound to by the dock, keybinds, and IPC.
Singleton {
    id: root

    property bool gridOpen: false
    property bool settingsOpen: false
    // which page of Settings is showing ("" is the main one)
    property string settingsPage: ""
    property bool locked: false
    // the Settings window, and which of its pages is showing
    property bool settingsWindowOpen: false
    property string windowPage: "wifi"
    // Opaline's own apps, which are windows of the shell too
    property bool weatherOpen: false
    property bool musicOpen: false
    // the dock size while its slider is being dragged (0 when it isn't), so
    // the dock grows under your hand without saving on every pixel
    property real dockPreview: 0

    function lock() {
        gridOpen = false;
        settingsOpen = false;
        locked = true;
    }

    function openSettings(page) {
        gridOpen = false;
        settingsPage = page || "";
        settingsOpen = true;
    }

    function openSettingsWindow(page) {
        gridOpen = false;
        settingsOpen = false;
        if (page)
            windowPage = page;
        settingsWindowOpen = true;
    }

    // back to the main page once the bubble has finished closing
    onSettingsOpenChanged: if (!settingsOpen) resetPage.restart()
    Timer {
        id: resetPage
        interval: 450
        onTriggered: if (!root.settingsOpen) root.settingsPage = ""
    }
}
