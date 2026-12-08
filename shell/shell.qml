//@ pragma IconTheme Opaline
//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import Quickshell
import Quickshell.Io

// opaline's desktop shell. Everything you see that isn't an app window lives here.
ShellRoot {
    Variants {
        model: Quickshell.screens

        delegate: Scope {
            id: perScreen
            required property var modelData

            Wallpaper {
                screen: perScreen.modelData
            }
            DesktopWidgets {
                screen: perScreen.modelData
            }
            TopBar {
                screen: perScreen.modelData
            }
            Dock {
                screen: perScreen.modelData
            }
        }
    }

    Timer {
        running: true
        interval: 700
        onTriggered: Sounds.greet()
    }

    // auto dark mode flips at 9 pm and 7 am; apps need telling too
    Connections {
        target: Theme
        function onDarkChanged() {
            Prefs.applyNow();
        }
    }
    // these watch things in the background, so wake them up at start
    Component.onCompleted: [Power.percent, Updates.state, NightLight.current, Weather.status]

    Toasts {}
    AppGrid {}
    SettingsPanel {}
    SettingsWindow {}
    WeatherWindow {}
    MusicWindow {}
    Switcher {}
    ClipboardPicker {}
    EmojiPicker {}
    PolkitDialog {}
    Explainer {}
    SharpScreen {}
    Lock {}

    // `qs ipc call grid toggle` and friends, for keybinds and scripts.
    IpcHandler {
        target: "grid"
        function toggle(): void {
            ShellState.settingsOpen = false;
            ShellState.gridOpen = !ShellState.gridOpen;
        }
    }
    // Quick settings is the panel; open and page are the Settings window
    IpcHandler {
        target: "settings"
        function toggle(): void {
            ShellState.gridOpen = false;
            ShellState.settingsOpen = !ShellState.settingsOpen;
        }
        function open(): void {
            Apps.launch("opaline-settings");
        }
        // straight to one page: wifi, mouse, display, power, accounts, about, ...
        function page(name: string): void {
            ShellState.openSettingsWindow(name);
        }
        function close(): void {
            ShellState.settingsOpen = false;
            ShellState.settingsWindowOpen = false;
        }
    }
    // `qs ipc call weather sky snow` shows off a sky that isn't happening
    // (clear, night, partly, partlyNight, cloudy, fog, drizzle, rain, snow,
    // storm); `sky ""` goes back to the real one
    IpcHandler {
        target: "weather"
        function open(): void {
            ShellState.weatherOpen = true;
        }
        function close(): void {
            ShellState.weatherOpen = false;
        }
        function sky(name: string): void {
            Weather.preview = name;
        }
    }
    // `qs ipc call music open ~/song.flac` plays a file from anywhere;
    // `open ""` just shows the window
    IpcHandler {
        target: "music"
        function open(path: string): void {
            ShellState.musicOpen = true;
            if (path)
                Music.openFile(path);
        }
        function close(): void {
            ShellState.musicOpen = false;
        }
        function toggle(): void {
            Music.toggle();
        }
    }
    IpcHandler {
        target: "lock"
        function lock(): void {
            ShellState.lock();
        }
        function locked(): bool {
            return ShellState.locked;
        }
    }
}
