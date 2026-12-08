import QtQuick
import Quickshell

// Settings, the whole thing, as a real window: every page down the side,
// a search box that finds them, and the page on the right. Quick settings
// (the panel you pull from the right edge) has the everyday switches.
Scope {
    id: root

    // every page, in sidebar order; keywords are what search also matches
    readonly property var sections: [
        {
            title: "Connections",
            pages: [
                { key: "wifi", label: "Wi-Fi", icon: Icons.wifi, file: "SettingsWifi.qml", words: "wireless network internet hotspot" },
                { key: "bluetooth", label: "Bluetooth", icon: Icons.bluetooth, file: "SettingsBluetooth.qml", words: "headphones speaker pair devices" }
            ]
        },
        {
            title: "Make it yours",
            pages: [
                { key: "appearance", label: "Appearance", icon: Icons.palette, file: "SettingsAppearance.qml", words: "dark light mode night accent color colour wallpaper background transparency theme" },
                { key: "desktop", label: "Desktop and dock", icon: Icons.widgets, file: "SettingsDesktop.qml", words: "widgets clock date weather taskbar dock size bigger smaller arrange tile windows buttons minimize maximize close left right" },
                { key: "display", label: "Displays", icon: Icons.display, file: "SettingsDisplay.qml", words: "screen monitor resolution scale size zoom blurry sharp 4k retina night light warm orange blue" },
                { key: "sound", label: "Sound", icon: Icons.volume, file: "SettingsSound.qml", words: "volume speakers microphone output input audio ui sounds" },
                { key: "notifications", label: "Notifications", icon: Icons.bell, file: "SettingsNotifications.qml", words: "do not disturb alerts history" }
            ]
        },
        {
            title: "Devices",
            pages: [
                { key: "mouse", label: "Mouse and touchpad", icon: Icons.mouse, file: "SettingsMouse.qml", words: "pointer cursor arrow size bigger smaller speed scroll smooth natural trackpad tap click left handed" },
                { key: "keyboard", label: "Keyboard", icon: Icons.keyboard, file: "SettingsKeyboard.qml", words: "layout repeat typing language" },
                { key: "power", label: "Power", icon: Icons.bolt, file: "SettingsPower.qml", words: "battery sleep lock saver performance" },
                { key: "printers", label: "Printers", icon: Icons.printer, file: "SettingsPrinters.qml", words: "print scanner" }
            ]
        },
        {
            title: "System",
            pages: [
                { key: "accounts", label: "Accounts", icon: Icons.people, file: "SettingsAccounts.qml", words: "users people password picture avatar admin" },
                { key: "datetime", label: "Date and time", icon: Icons.clock, file: "SettingsDateTime.qml", words: "time zone clock 24 hour calendar" },
                { key: "updates", label: "Updates", icon: Icons.download, file: "SettingsUpdates.qml", words: "upgrade monday version software" },
                { key: "shortcuts", label: "Keyboard shortcuts", icon: Icons.keyboard, file: "SettingsShortcuts.qml", words: "keys hotkeys super" },
                { key: "advanced", label: "Advanced", icon: Icons.sliders, file: "SettingsAdvanced.qml", words: "boot messages startup log reset error crash problem explain ai" },
                { key: "about", label: "About this computer", icon: Icons.info, file: "SettingsAbout.qml", words: "version hardware memory storage name opaline" }
            ]
        }
    ]
    readonly property var allPages: sections.reduce((all, s) => all.concat(s.pages), [])
    readonly property var current: allPages.find(p => p.key === ShellState.windowPage) || allPages[0]

    FloatingWindow {
        id: win
        visible: ShellState.settingsWindowOpen
        title: "Settings"
        implicitWidth: 920
        implicitHeight: 660
        minimumSize: Qt.size(720, 480)
        color: Theme.dark ? Qt.rgba(28 / 255, 34 / 255, 44 / 255, Theme.solid ? 1 : 0.84) : Qt.rgba(248 / 255, 250 / 255, 253 / 255, Theme.solid ? 1 : 0.82)

        onClosed: ShellState.settingsWindowOpen = false

        FocusScope {
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                // Ctrl+F jumps to search, like everywhere else
                if (event.key === Qt.Key_F && (event.modifiers & Qt.ControlModifier)) {
                    search.focusField();
                    event.accepted = true;
                } else if (event.key === Qt.Key_W && (event.modifiers & Qt.ControlModifier)) {
                    ShellState.settingsWindowOpen = false;
                    event.accepted = true;
                }
            }

            // the sidebar
            Rectangle {
                id: side
                width: 248
                height: parent.height
                color: Theme.dark ? Qt.rgba(1, 1, 1, 0.035) : Qt.rgba(232 / 255, 238 / 255, 246 / 255, 0.55)

                Rectangle {
                    anchors.right: parent.right
                    width: 1
                    height: parent.height
                    color: Theme.line
                }

                GlassField {
                    id: search
                    x: 14
                    y: 16
                    width: parent.width - 28
                    icon: Icons.search
                    height: 40
                    radius: 12
                    placeholder: "Search settings"
                    // Enter opens the first page found
                    onAccepted: if (list.hits.length)
                        ShellState.windowPage = list.hits[0].key
                }

                Flickable {
                    id: list
                    readonly property string query: search.text.trim().toLowerCase()
                    readonly property var hits: query === "" ? root.allPages : root.allPages.filter(p => (p.label + " " + p.words).toLowerCase().includes(list.query))
                    // by key: QML hands out fresh copies of these objects, so compare names, not objects
                    readonly property var hitKeys: hits.map(p => p.key)

                    x: 10
                    y: search.y + search.height + 10
                    width: parent.width - 20
                    height: parent.height - y - 10
                    contentHeight: column.implicitHeight + 10
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    Column {
                        id: column
                        width: parent.width
                        spacing: 2

                        Repeater {
                            model: root.sections
                            delegate: Column {
                                id: group
                                required property var modelData
                                readonly property var shown: modelData.pages.filter(p => list.hitKeys.includes(p.key))
                                width: column.width
                                visible: shown.length > 0
                                spacing: 2

                                Text {
                                    leftPadding: 10
                                    topPadding: 12
                                    bottomPadding: 4
                                    text: group.modelData.title
                                    color: Theme.ink3
                                    font.family: Theme.font
                                    font.pixelSize: 11
                                    font.weight: Font.Bold
                                    font.letterSpacing: 0.4
                                }
                                Repeater {
                                    model: group.shown
                                    delegate: Rectangle {
                                        id: item
                                        required property var modelData
                                        readonly property bool picked: root.current.key === modelData.key
                                        width: group.width
                                        height: 36
                                        radius: 10
                                        color: picked ? Theme.alpha(Theme.accent, Theme.dark ? 0.32 : 0.16) : itemHover.hovered ? Theme.wash(0.06) : "transparent"
                                        Behavior on color {
                                            ColorAnimation {
                                                duration: 120
                                            }
                                        }
                                        Glyph {
                                            x: 12
                                            anchors.verticalCenter: parent.verticalCenter
                                            icon: item.modelData.icon
                                            color: item.picked ? (Theme.dark ? Theme.accentOnDark : Theme.accent) : Theme.ink2
                                            size: 17
                                        }
                                        Text {
                                            x: 40
                                            width: parent.width - 48
                                            anchors.verticalCenter: parent.verticalCenter
                                            elide: Text.ElideRight
                                            text: item.modelData.label
                                            color: Theme.ink
                                            font.family: Theme.font
                                            font.pixelSize: 13
                                            font.weight: item.picked ? Font.Bold : Font.DemiBold
                                        }
                                        HoverHandler {
                                            id: itemHover
                                        }
                                        TapHandler {
                                            onTapped: ShellState.windowPage = item.modelData.key
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            visible: list.hits.length === 0
                            width: column.width
                            topPadding: 24
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.Wrap
                            text: "Nothing called that.\nTry \"dark\", \"scroll\" or \"battery\"."
                            color: Theme.ink3
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                    }
                }
            }

            // the page
            Loader {
                id: page
                x: side.width
                width: parent.width - side.width
                height: parent.height
                source: root.current.file
                onLoaded: {
                    item.embedded = true;
                    fade.restart();
                }
                NumberAnimation {
                    id: fade
                    target: page.item
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }
        }
    }
}
