import QtQuick

// Light or dark, the accent colour, the glass, and the wallpaper.
SettingsPage {
    id: page
    title: "Appearance"

    readonly property string backgrounds: "/usr/share/backgrounds/opaline/"

    SettingsLabel {
        text: "Look"
    }
    Segmented {
        width: page.bodyWidth
        options: [
            {
                label: "Light",
                value: "light"
            },
            {
                label: "Dark",
                value: "dark"
            },
            {
                label: "Auto",
                value: "auto"
            }
        ]
        current: Prefs.appearance
        onPicked: value => Prefs.appearance = value
    }
    Text {
        width: page.bodyWidth
        wrapMode: Text.Wrap
        text: Prefs.appearance === "auto" ? "Dark from 9 in the evening until 7 in the morning." : Prefs.appearance === "dark" ? "Easy on the eyes, all day." : "Bright and frosty."
        color: Theme.ink2
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Medium
    }
    SettingsToggle {
        icon: Icons.drop
        label: "Reduce transparency"
        detail: "Solid panels and windows instead of frosted glass"
        checked: Prefs.reduceTransparency
        onToggled: Prefs.reduceTransparency = !Prefs.reduceTransparency
    }

    SettingsLabel {
        text: "Accent color"
    }
    AccentPicker {
        width: page.bodyWidth
    }

    SettingsLabel {
        text: "Wallpaper"
    }
    PicturePicker {
        width: page.bodyWidth
        tileWidth: (page.bodyWidth - 30) / 4
        tileHeight: tileWidth * 9 / 16
        current: Prefs.wallpaper
        builtIn: [["swell", "Swell"], ["coral", "Coral"], ["mint", "Mint"], ["graphite", "Graphite"]].map(w => ({
                    path: page.backgrounds + w[0] + ".png",
                    preview: page.backgrounds + w[0] + (Theme.dark ? "-dark" : "") + ".png",
                    label: w[1]
                }))
        onPicked: path => Prefs.wallpaper = path
    }
}
