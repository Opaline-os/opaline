import QtQuick
import Quickshell

// The Weather app. The window is the sky: it rains on the cards when it's
// raining (and the drops splash on them), snow piles up on them, clouds drift
// past behind them and the sun sits up in the corner when it's out.
Scope {
    id: root

    FloatingWindow {
        id: win
        visible: ShellState.weatherOpen
        title: "Weather"
        implicitWidth: 980
        implicitHeight: 760
        minimumSize: Qt.size(760, 560)
        color: WeatherScene.bottom

        onClosed: ShellState.weatherOpen = false

        FocusScope {
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                if ((event.key === Qt.Key_W || event.key === Qt.Key_Q) && (event.modifiers & Qt.ControlModifier)) {
                    ShellState.weatherOpen = false;
                    event.accepted = true;
                } else if (event.key === Qt.Key_R && (event.modifiers & Qt.ControlModifier)) {
                    Weather.refresh();
                    event.accepted = true;
                }
            }

            WeatherSky {
                id: sky
                anchors.fill: parent
                running: win.visible
            }
            WeatherFx {
                anchors.fill: parent
                front: false
                running: win.visible
            }

            Flickable {
                id: page
                anchors.fill: parent
                contentHeight: body.implicitHeight + 64
                boundsBehavior: Flickable.StopAtBounds
                visible: Weather.status === "ok"

                Column {
                    id: body
                    x: 40
                    y: 28
                    width: page.width - 80
                    spacing: 22

                    // --- where, and when it last looked
                    Item {
                        width: parent.width
                        height: 40

                        Row {
                            id: placeRow
                            visible: !cityEdit.visible
                            spacing: 8
                            anchors.verticalCenter: parent.verticalCenter
                            Glyph {
                                anchors.verticalCenter: parent.verticalCenter
                                icon: Icons.pin
                                color: WeatherScene.ink
                                size: 18
                                weight: 2
                            }
                            Text {
                                text: Weather.place || Weather.city
                                color: WeatherScene.ink
                                font.family: Theme.font
                                font.pixelSize: 20
                                font.weight: Font.Bold
                            }
                            Glyph {
                                anchors.verticalCenter: parent.verticalCenter
                                icon: Icons.chevron
                                rotation: 90
                                color: WeatherScene.ink2
                                size: 14
                                opacity: placeHover.hovered ? 1 : 0.6
                            }
                            HoverHandler {
                                id: placeHover
                                cursorShape: Qt.PointingHandCursor
                            }
                            TapHandler {
                                onTapped: cityEdit.begin()
                            }
                        }
                        CityField {
                            id: cityEdit
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Row {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 10
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Updated " + Qt.formatTime(Weather.updated, Prefs.clock24h ? "HH:mm" : "h:mm AP")
                                color: WeatherScene.ink2
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                            Rectangle {
                                width: 34
                                height: 34
                                radius: 17
                                color: refreshHover.hovered ? WeatherScene.rim : "transparent"
                                border.color: WeatherScene.rim
                                Glyph {
                                    anchors.centerIn: parent
                                    icon: Icons.restart
                                    color: WeatherScene.ink
                                    size: 16
                                    weight: 2
                                }
                                HoverHandler {
                                    id: refreshHover
                                    cursorShape: Qt.PointingHandCursor
                                }
                                TapHandler {
                                    onTapped: Weather.refresh()
                                }
                            }
                        }
                    }

                    // --- right now
                    Row {
                        spacing: 26
                        height: 168

                        WeatherIcon {
                            id: hero
                            anchors.verticalCenter: parent.verticalCenter
                            size: 156
                            sky: Weather.sky
                            live: win.visible
                            WeatherLedge {
                                width: hero.size
                                curve: x => hero.surfaceAt(x)
                                curveKey: hero.sky
                                catchChance: 0.9
                            }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Text {
                                id: bigTemp
                                text: Weather.degrees
                                color: WeatherScene.ink
                                font.family: Theme.font
                                font.pixelSize: 104
                                font.weight: Font.Bold
                                font.letterSpacing: -4
                                lineHeight: 0.9
                                // rain lands on top of the digits
                                WeatherLedge {
                                    x: 6
                                    y: bigTemp.font.pixelSize * 0.27
                                    width: bigTemp.contentWidth - 30
                                    catchChance: 0.7
                                }
                            }
                            Text {
                                text: Weather.words
                                color: WeatherScene.ink
                                font.family: Theme.font
                                font.pixelSize: 22
                                font.weight: Font.Bold
                            }
                            Text {
                                topPadding: 2
                                text: "High " + Weather.high + "° · Low " + Weather.low + "°"
                                color: WeatherScene.ink2
                                font.family: Theme.font
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                            }
                        }
                    }

                    // --- the next 24 hours
                    Card {
                        width: parent.width
                        height: 158
                        title: "Next 24 hours"

                        ListView {
                            id: hourList
                            x: 10
                            y: 40
                            width: parent.width - 20
                            height: 112
                            orientation: ListView.Horizontal
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            model: Weather.hours
                            delegate: Item {
                                id: hour
                                required property var modelData
                                width: 68
                                height: hourList.height

                                Column {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    spacing: 6
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: hour.modelData.label
                                        color: hour.modelData.label === "Now" ? WeatherScene.ink : WeatherScene.ink2
                                        font.family: Theme.font
                                        font.pixelSize: 13
                                        font.weight: Font.Bold
                                    }
                                    WeatherIcon {
                                        id: hourIcon
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        size: 42
                                        sky: Weather.skyFor(hour.modelData.code, hour.modelData.day)
                                        WeatherLedge {
                                            width: hourIcon.size
                                            curve: x => hourIcon.surfaceAt(x)
                                            curveKey: hourIcon.sky
                                            viewport: hourList
                                            catchChance: 0.85
                                        }
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: hour.modelData.temp + "°"
                                        color: WeatherScene.ink
                                        font.family: Theme.font
                                        font.pixelSize: 17
                                        font.weight: Font.Bold
                                    }
                                    RainChance {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        chance: hour.modelData.rain
                                    }
                                }
                            }
                        }
                    }

                    // --- the week, and the details
                    Row {
                        width: parent.width
                        spacing: 18

                        Card {
                            id: week
                            width: (parent.width - 18) * 0.5
                            height: 64 + Weather.days.length * 46
                            title: "This week"

                            readonly property int coldest: Math.min.apply(null, Weather.days.map(d => d.low))
                            readonly property int warmest: Math.max.apply(null, Weather.days.map(d => d.high))

                            Column {
                                x: 18
                                y: 44
                                width: parent.width - 36
                                Repeater {
                                    model: Weather.days
                                    delegate: Item {
                                        id: dayRow
                                        required property var modelData
                                        required property int index
                                        width: parent.width
                                        height: 46

                                        Rectangle {
                                            visible: dayRow.index > 0
                                            width: parent.width
                                            height: 1
                                            color: WeatherScene.rim
                                            opacity: 0.6
                                        }
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 58
                                            text: dayRow.modelData.label
                                            color: WeatherScene.ink
                                            font.family: Theme.font
                                            font.pixelSize: 15
                                            font.weight: Font.Bold
                                        }
                                        WeatherIcon {
                                            id: dayIcon
                                            x: 58
                                            anchors.verticalCenter: parent.verticalCenter
                                            size: 32
                                            sky: Weather.skyFor(dayRow.modelData.code, true)
                                            WeatherLedge {
                                                width: dayIcon.size
                                                curve: x => dayIcon.surfaceAt(x)
                                                curveKey: dayIcon.sky
                                                catchChance: 0.8
                                            }
                                        }
                                        RainChance {
                                            x: 94
                                            anchors.verticalCenter: parent.verticalCenter
                                            chance: dayRow.modelData.rain
                                        }
                                        TempRange {
                                            x: 136
                                            width: parent.width - 136
                                            anchors.verticalCenter: parent.verticalCenter
                                            low: dayRow.modelData.low
                                            high: dayRow.modelData.high
                                            coldest: week.coldest
                                            warmest: week.warmest
                                            now: dayRow.index === 0 ? Weather.temperature : NaN
                                        }
                                    }
                                }
                            }
                        }

                        Grid {
                            id: tiles
                            columns: 2
                            spacing: 18
                            width: (parent.width - 18) * 0.5
                            readonly property real tileWidth: (width - spacing) / 2
                            readonly property real tileHeight: (week.height - spacing * 2) / 3

                            Tile {
                                width: tiles.tileWidth
                                height: tiles.tileHeight
                                title: "Feels like"
                                value: Weather.feels + "°"
                                note: Weather.feels <= Weather.temperature - 3 ? "Wind chill. Colder than it looks." : Weather.feels >= Weather.temperature + 3 ? "Muggy. Feels warmer than it is." : "About what it says."
                            }
                            Tile {
                                width: tiles.tileWidth
                                height: tiles.tileHeight
                                title: "Humidity"
                                value: Weather.humidity + "%"
                                note: Weather.humidity >= 80 ? "Sticky out there." : Weather.humidity <= 30 ? "Dry. Lip balm weather." : "Comfortable."
                            }
                            Tile {
                                width: tiles.tileWidth
                                height: tiles.tileHeight
                                title: "Wind"
                                value: Weather.wind + " " + Weather.windUnit
                                note: Weather.wind < 3 ? "Barely a breeze." : "From the " + root.compass(Weather.windFrom) + "."
                                Glyph {
                                    visible: Weather.wind >= 3
                                    x: parent.width - 34
                                    y: 14
                                    icon: Icons.arrowUp
                                    // it points where the wind is blowing to
                                    rotation: Weather.windFrom + 180
                                    color: WeatherScene.ink
                                    size: 18
                                    weight: 2.2
                                }
                            }
                            Tile {
                                width: tiles.tileWidth
                                height: tiles.tileHeight
                                title: "UV index"
                                value: Math.round(Weather.uv) + " · " + root.uvWord(Weather.uv)
                                note: Weather.uv >= 6 ? "Sunscreen, seriously." : Weather.uv >= 3 ? "Sunglasses wouldn't hurt." : "Nothing to worry about."
                            }
                            Tile {
                                width: tiles.tileWidth
                                height: tiles.tileHeight
                                title: "Sunrise and sunset"
                                value: Weather.sunrise
                                note: "Sets at " + Weather.sunset + "."
                            }
                            Tile {
                                width: tiles.tileWidth
                                height: tiles.tileHeight
                                title: "Chance of rain"
                                value: Weather.rainChance + "%"
                                note: Weather.rainChance >= 60 ? "Take the umbrella." : Weather.rainChance >= 30 ? "Maybe pack the umbrella." : "Probably staying dry."
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignRight
                        text: "Weather data by Open-Meteo"
                        color: WeatherScene.ink2
                        opacity: 0.8
                        font.family: Theme.font
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                }
            }

            WeatherFx {
                anchors.fill: parent
                front: true
                running: win.visible
            }

            // --- before there's any weather to show
            Column {
                visible: Weather.status !== "ok"
                anchors.centerIn: parent
                width: Math.min(420, parent.width - 80)
                spacing: 14

                WeatherIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: 120
                    sky: Weather.city === "" ? "partly" : Weather.status === "error" ? "storm" : "cloudy"
                    live: win.visible
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: Weather.city === "" ? "Where's home?" : Weather.status === "error" ? "Can't reach the weather" : "Looking at the sky…"
                    color: WeatherScene.ink
                    font.family: Theme.font
                    font.pixelSize: 26
                    font.weight: Font.Bold
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: Weather.city === "" ? "Type a city and Opaline will keep an eye on the sky there." : Weather.status === "error" ? "Couldn't get the weather for " + Weather.city + ". Check the spelling, or the internet; Opaline tries again in a couple of minutes." : "Asking about " + Weather.city + "."
                    color: WeatherScene.ink2
                    font.family: Theme.font
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }
                CityField {
                    id: firstCity
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: Weather.city === "" || Weather.status === "error"
                    always: true
                }
            }
        }
    }

    function compass(deg) {
        const names = ["north", "northeast", "east", "southeast", "south", "southwest", "west", "northwest"];
        return names[Math.round(((deg % 360) + 360) % 360 / 45) % 8];
    }
    function uvWord(uv) {
        return uv < 3 ? "Low" : uv < 6 ? "Moderate" : uv < 8 ? "High" : uv < 11 ? "Very high" : "Extreme";
    }

    // a frosted card with a small title, that rain lands on
    component Card: Rectangle {
        id: card
        property string title: ""
        radius: 22
        color: WeatherScene.glass
        border.color: WeatherScene.rim
        border.width: 1
        Text {
            x: 18
            y: 14
            text: card.title
            color: WeatherScene.ink2
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.ExtraBold
            font.capitalization: Font.AllUppercase
            font.letterSpacing: 0.8
        }
        WeatherLedge {
            width: card.width
            radius: card.radius
            catchChance: 0.5
        }
    }

    component Tile: Card {
        id: tile
        property string value: ""
        property string note: ""
        Text {
            x: 18
            y: 38
            width: tile.width - 36
            text: tile.value
            elide: Text.ElideRight
            color: WeatherScene.ink
            font.family: Theme.font
            font.pixelSize: 24
            font.weight: Font.Bold
        }
        Text {
            x: 18
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 14
            width: tile.width - 36
            text: tile.note
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            color: WeatherScene.ink2
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
    }

    // a little drop and the chance of rain, when it's worth mentioning
    component RainChance: Row {
        id: chanceRow
        property int chance: 0
        spacing: 2
        height: 16
        opacity: chance >= 20 ? 1 : 0
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            icon: Icons.drop
            color: WeatherScene.wet
            size: 12
            weight: 2.4
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: chanceRow.chance + "%"
            color: WeatherScene.ink
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.Bold
        }
    }

    // low to high for one day, on the week's scale, cold blue to warm orange
    component TempRange: Item {
        id: range
        property int low: 0
        property int high: 0
        property int coldest: 0
        property int warmest: 1
        property real now: NaN
        readonly property real span: Math.max(1, warmest - coldest)
        height: 22

        function tint(t) {
            const c = Weather.fahrenheit ? (t - 32) * 5 / 9 : t;
            // degrees C, then red, green, blue
            const stops = [[-10, 154, 184, 255], [2, 111, 208, 238], [12, 127, 220, 154], [22, 255, 207, 90], [32, 255, 122, 80]];
            let a = stops[0], b = stops[0], k = 0;
            for (let i = 1; i < stops.length; i++) {
                a = stops[i - 1];
                b = stops[i];
                if (c <= b[0])
                    break;
            }
            k = Math.max(0, Math.min(1, (c - a[0]) / (b[0] - a[0])));
            return Qt.rgba((a[1] + (b[1] - a[1]) * k) / 255, (a[2] + (b[2] - a[2]) * k) / 255, (a[3] + (b[3] - a[3]) * k) / 255, 1);
        }

        Text {
            id: lowText
            anchors.verticalCenter: parent.verticalCenter
            width: 34
            horizontalAlignment: Text.AlignRight
            text: range.low + "°"
            color: WeatherScene.ink2
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: Font.Bold
        }
        Rectangle {
            id: track
            x: 44
            width: parent.width - 44 - 44
            height: 6
            radius: 3
            anchors.verticalCenter: parent.verticalCenter
            color: Qt.rgba(WeatherScene.ink.r, WeatherScene.ink.g, WeatherScene.ink.b, 0.14)
            Rectangle {
                x: (range.low - range.coldest) / range.span * track.width
                width: Math.max(6, (range.high - range.low) / range.span * track.width)
                height: parent.height
                radius: 3
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0
                        color: range.tint(range.low)
                    }
                    GradientStop {
                        position: 1
                        color: range.tint(range.high)
                    }
                }
            }
            // where it is right now, on today's bar
            Rectangle {
                visible: !isNaN(range.now)
                x: Math.max(0, Math.min(track.width, (range.now - range.coldest) / range.span * track.width)) - 5
                y: -2
                width: 10
                height: 10
                radius: 5
                color: "white"
                border.color: Qt.rgba(0, 0, 0, 0.15)
            }
        }
        Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 34
            horizontalAlignment: Text.AlignRight
            text: range.high + "°"
            color: WeatherScene.ink
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: Font.Bold
        }
    }

    // a city, typed in place; saves to Settings so the widget and dock follow
    component CityField: Rectangle {
        id: field
        property bool always: false
        function begin() {
            input.text = Prefs.weatherCity || Weather.place || "";
            editing = true;
            input.forceActiveFocus();
            input.selectAll();
        }
        function done(save) {
            if (save && input.text.trim() !== "")
                Prefs.weatherCity = input.text.trim();
            editing = false;
        }
        property bool editing: false
        visible: always || editing
        width: 300
        height: 42
        radius: 21
        color: WeatherScene.glass
        border.color: input.activeFocus ? WeatherScene.ink : WeatherScene.rim
        Glyph {
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            icon: Icons.search
            color: WeatherScene.ink2
            size: 16
        }
        TextInput {
            id: input
            x: 40
            width: parent.width - 54
            anchors.verticalCenter: parent.verticalCenter
            color: WeatherScene.ink
            selectionColor: Theme.accent
            font.family: Theme.font
            font.pixelSize: 16
            font.weight: Font.DemiBold
            clip: true
            Keys.onReturnPressed: field.done(true)
            Keys.onEnterPressed: field.done(true)
            Keys.onEscapePressed: field.done(false)
            onActiveFocusChanged: if (!activeFocus && !field.always)
                field.done(false)
            Text {
                visible: input.text === ""
                text: "A city, like Lisbon"
                color: WeatherScene.ink2
                font: input.font
            }
        }
    }
}
