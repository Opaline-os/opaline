import QtQuick

// What sits on the desktop and in the dock, and how windows arrange themselves.
SettingsPage {
    id: page
    title: "Desktop and dock"

    SettingsLabel {
        text: "Widgets on the desktop"
    }
    SettingsToggle {
        icon: Icons.clock
        label: "Clock"
        checked: Prefs.widgetClock
        onToggled: Prefs.widgetClock = !Prefs.widgetClock
    }
    SettingsToggle {
        icon: Icons.calendar
        label: "Date"
        checked: Prefs.widgetDate
        onToggled: Prefs.widgetDate = !Prefs.widgetDate
    }
    SettingsToggle {
        icon: Weather.status === "ok" ? Weather.icon : Icons.cloud
        label: "Weather"
        detail: Weather.city === "" ? "Type your city under Weather below" : Weather.status === "ok" ? Weather.degrees + " and " + Weather.summary.toLowerCase() + " in " + Weather.place : Weather.status === "error" ? "Couldn't find " + Weather.city + ", or the weather service is unreachable" : "Checking the sky…"
        checked: Prefs.widgetWeather
        onToggled: Prefs.widgetWeather = !Prefs.widgetWeather
    }
    Text {
        text: "Corner"
        color: Theme.ink
        font.family: Theme.font
        font.pixelSize: 13
        font.weight: Font.Bold
    }
    Segmented {
        width: page.bodyWidth
        options: [
            {
                label: "Top left",
                value: "left"
            },
            {
                label: "Top right",
                value: "right"
            }
        ]
        current: Prefs.widgetCorner
        onPicked: value => Prefs.widgetCorner = value
    }

    SettingsLabel {
        text: "In the dock"
    }
    SettingSlider {
        id: dockSlider
        width: page.bodyWidth
        icon: Icons.dock
        readonly property real shown: ShellState.dockPreview || Prefs.dockSize
        value: (shown - 0.75) / 0.75
        note: Math.abs(shown - 1) < 0.03 ? "Normal size" : shown < 1 ? (shown < 0.85 ? "Dainty" : "Smaller") : (shown > 1.35 ? "Chunky" : "Bigger")
        // snaps to normal when you land near it
        onMoved: v => {
            const size = 0.75 + v * 0.75;
            ShellState.dockPreview = Math.abs(size - 1) < 0.04 ? 1 : Math.round(size * 100) / 100;
        }
        onReleased: {
            if (ShellState.dockPreview)
                Prefs.dockSize = ShellState.dockPreview;
            ShellState.dockPreview = 0;
        }
        onIconClicked: Prefs.dockSize = 1
    }
    SettingsToggle {
        icon: Icons.clock
        label: "Time"
        checked: Prefs.dockClock
        onToggled: Prefs.dockClock = !Prefs.dockClock
    }
    SettingsToggle {
        icon: Icons.calendar
        label: "Date"
        checked: Prefs.dockDate
        onToggled: Prefs.dockDate = !Prefs.dockDate
    }
    SettingsToggle {
        icon: Icons.cloud
        label: "Weather"
        checked: Prefs.dockWeather
        onToggled: Prefs.dockWeather = !Prefs.dockWeather
    }

    SettingsLabel {
        text: "Weather"
    }
    GlassField {
        id: city
        width: page.bodyWidth
        height: 42
        radius: 12
        icon: Icons.globe
        placeholder: Weather.zoneCity ? Weather.zoneCity + " (from your time zone)" : "Your city"
        text: Prefs.weatherCity
        onAccepted: Prefs.weatherCity = city.text.trim()
        Component.onDestruction: if (city.text.trim() !== Prefs.weatherCity)
            Prefs.weatherCity = city.text.trim()
    }
    Segmented {
        width: page.bodyWidth
        options: [
            {
                label: "Automatic",
                value: "auto"
            },
            {
                label: "°C",
                value: "c"
            },
            {
                label: "°F",
                value: "f"
            }
        ]
        current: Prefs.weatherUnits
        onPicked: value => Prefs.weatherUnits = value
    }
    Text {
        width: page.bodyWidth
        wrapMode: Text.Wrap
        text: "Type a city and press Enter, or leave it empty to use your time zone. Forecasts come from Open-Meteo, which only ever sees the city name."
        color: Theme.ink3
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Medium
    }

    SettingsLabel {
        text: "Windows"
    }
    SettingsToggle {
        icon: Icons.arrange
        label: "Auto-arrange"
        detail: Prefs.autoArrange ? "New windows tile themselves into place" : "Windows float wherever you put them"
        checked: Prefs.autoArrange
        onToggled: Prefs.autoArrange = !Prefs.autoArrange
    }
    Text {
        width: page.bodyWidth
        wrapMode: Text.Wrap
        text: "Super and an arrow key snaps a window to that half of the screen; Super and Up fills it."
        color: Theme.ink3
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Medium
    }
}
