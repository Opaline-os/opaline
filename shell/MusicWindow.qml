import QtQuick
import Quickshell
import Quickshell.Widgets

// The Music app: everything in your Music folder by album, song or artist,
// and a player along the bottom that takes on the color of whatever's
// playing. Closing the window doesn't stop the music; the dock's now playing
// pill and the media keys still reach it.
Scope {
    id: root

    Connections {
        target: Music
        function onRaised() {
            ShellState.musicOpen = true;
        }
    }

    FloatingWindow {
        id: win
        visible: ShellState.musicOpen
        title: "Music"
        implicitWidth: 1080
        implicitHeight: 720
        minimumSize: Qt.size(840, 560)
        color: Theme.dark ? Qt.rgba(24 / 255, 29 / 255, 38 / 255, Theme.solid ? 1 : 0.9) : Qt.rgba(247 / 255, 249 / 255, 252 / 255, Theme.solid ? 1 : 0.9)

        onVisibleChanged: if (visible)
            Music.start()
        onClosed: ShellState.musicOpen = false

        // where you are: albums, album, songs, artists, artist
        property string view: "albums"
        property var album: null
        property var artist: null
        readonly property string query: search.text.trim().toLowerCase()

        function openAlbum(a) {
            album = a;
            view = "album";
        }
        function openArtist(name) {
            artist = Music.artists.find(p => p.name === name) || null;
            if (artist)
                view = "artist";
        }
        function go(v) {
            search.text = "";
            view = v;
        }

        FocusScope {
            id: keys
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                const ctrl = event.modifiers & Qt.ControlModifier;
                if (ctrl && (event.key === Qt.Key_W || event.key === Qt.Key_Q)) {
                    ShellState.musicOpen = false;
                } else if (ctrl && event.key === Qt.Key_F) {
                    search.focusField();
                } else if (ctrl && event.key === Qt.Key_Right) {
                    Music.next();
                } else if (ctrl && event.key === Qt.Key_Left) {
                    Music.prev();
                } else if (event.key === Qt.Key_Space && !search.input.activeFocus) {
                    Music.toggle();
                } else if (event.key === Qt.Key_Escape && search.text !== "") {
                    search.text = "";
                } else {
                    return;
                }
                event.accepted = true;
            }

            // --- the sidebar
            Rectangle {
                id: side
                width: 236
                height: parent.height - bar.height
                color: Theme.dark ? Qt.rgba(1, 1, 1, 0.03) : Qt.rgba(232 / 255, 238 / 255, 246 / 255, 0.55)

                Rectangle {
                    anchors.right: parent.right
                    width: 1
                    height: parent.height
                    color: Theme.line
                }

                Text {
                    x: 20
                    y: 22
                    text: "Music"
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 24
                    font.weight: Font.ExtraBold
                    font.letterSpacing: -0.5
                }

                GlassField {
                    id: search
                    x: 14
                    y: 66
                    width: parent.width - 28
                    height: 38
                    radius: 12
                    icon: Icons.search
                    placeholder: "Search your music"
                    onAccepted: if (results.songs.length)
                        Music.play(results.songs, 0)
                }

                Column {
                    x: 10
                    y: 118
                    width: parent.width - 20
                    spacing: 2
                    NavItem {
                        icon: Icons.albums
                        label: "Albums"
                        count: Music.albums.length
                        current: win.query === "" && (win.view === "albums" || win.view === "album")
                        onPicked: win.go("albums")
                    }
                    NavItem {
                        icon: Icons.songs
                        label: "Songs"
                        count: Music.tracks.length
                        current: win.query === "" && win.view === "songs"
                        onPicked: win.go("songs")
                    }
                    NavItem {
                        icon: Icons.person
                        label: "Artists"
                        count: Music.artists.length
                        current: win.query === "" && (win.view === "artists" || win.view === "artist")
                        onPicked: win.go("artists")
                    }
                }

                // where it all comes from
                Column {
                    x: 20
                    width: parent.width - 40
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 18
                    spacing: 8
                    Row {
                        spacing: 8
                        visible: Music.scanning
                        Spinner {
                            width: 14
                            height: 14
                            running: Music.scanning
                            color: Theme.ink2
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: "Reading your music…"
                            color: Theme.ink2
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                    }
                    Row {
                        spacing: 8
                        Glyph {
                            icon: Icons.folder
                            color: Theme.ink3
                            size: 15
                            weight: 2
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Music.folder ? Music.folder.replace(/^\/(var\/)?home\/[^\/]+/, "~") : "~/Music"
                            color: Theme.ink3
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            HoverHandler {
                                cursorShape: Qt.PointingHandCursor
                            }
                            TapHandler {
                                onTapped: Quickshell.execDetached(["xdg-open", Music.folder])
                            }
                        }
                    }
                }
            }

            // --- what's showing
            Item {
                id: main
                x: side.width
                width: parent.width - side.width
                height: parent.height - bar.height
                clip: true

                // albums
                GridView {
                    id: albumGrid
                    visible: win.query === "" && win.view === "albums" && Music.tracks.length > 0
                    anchors.fill: parent
                    anchors.leftMargin: 28
                    anchors.rightMargin: 16
                    bottomMargin: 24
                    readonly property int columns: Math.max(2, Math.floor((width + 4) / 196))
                    cellWidth: width / columns
                    cellHeight: cellWidth + 58
                    boundsBehavior: Flickable.StopAtBounds
                    model: Music.albums
                    header: Item {
                        width: albumGrid.width
                        height: 86
                        PageTitle {
                            y: 20
                            text: "Albums"
                            detail: Music.albums.length === 1 ? "1 album" : Music.albums.length + " albums"
                            list: Music.tracks
                        }
                    }
                    delegate: AlbumTile {
                        required property var modelData
                        album: modelData
                        width: albumGrid.cellWidth - 22
                        onOpened: win.openAlbum(modelData)
                    }
                }

                // one album
                Flickable {
                    id: albumPage
                    visible: win.query === "" && win.view === "album" && win.album !== null
                    anchors.fill: parent
                    contentHeight: albumColumn.implicitHeight + 40
                    boundsBehavior: Flickable.StopAtBounds
                    onVisibleChanged: contentY = 0

                    Column {
                        id: albumColumn
                        x: 28
                        y: 20
                        width: parent.width - 56
                        spacing: 20

                        BackLink {
                            text: "Albums"
                            onPicked: win.go("albums")
                        }
                        Row {
                            spacing: 26
                            Cover {
                                size: 210
                                art: win.album ? win.album.art : ""
                                seed: win.album ? win.album.key : ""
                                radius: 20
                            }
                            Column {
                                anchors.bottom: parent.bottom
                                spacing: 6
                                width: albumColumn.width - 236
                                Text {
                                    text: "ALBUM"
                                    color: Theme.ink3
                                    font.family: Theme.font
                                    font.pixelSize: 11
                                    font.weight: Font.ExtraBold
                                    font.letterSpacing: 1
                                }
                                Text {
                                    width: parent.width
                                    text: win.album ? win.album.title : ""
                                    elide: Text.ElideRight
                                    color: Theme.ink
                                    font.family: Theme.font
                                    font.pixelSize: 34
                                    font.weight: Font.ExtraBold
                                    font.letterSpacing: -0.8
                                }
                                Text {
                                    text: win.album ? win.album.artist : ""
                                    color: Theme.accent
                                    font.family: Theme.font
                                    font.pixelSize: 18
                                    font.weight: Font.Bold
                                    HoverHandler {
                                        cursorShape: Qt.PointingHandCursor
                                    }
                                    TapHandler {
                                        onTapped: win.openArtist(win.album.artist)
                                    }
                                }
                                Text {
                                    bottomPadding: 8
                                    text: !win.album ? "" : [win.album.year || "", win.album.tracks.length === 1 ? "1 song" : win.album.tracks.length + " songs", Music.length(win.album.tracks.reduce((s, t) => s + t.duration, 0))].filter(x => x).join(" · ")
                                    color: Theme.ink2
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                }
                                PlayButtons {
                                    list: win.album ? win.album.tracks : []
                                }
                            }
                        }
                        Column {
                            width: parent.width
                            Repeater {
                                model: win.album ? win.album.tracks : []
                                delegate: SongRow {
                                    required property var modelData
                                    required property int index
                                    width: albumColumn.width
                                    song: modelData
                                    number: modelData.number || index + 1
                                    showAlbum: false
                                    showArtist: modelData.artist !== win.album.artist
                                    onPicked: Music.play(win.album.tracks, index)
                                }
                            }
                        }
                    }
                }

                // every song, or what the search found
                ListView {
                    id: songList
                    readonly property bool searching: win.query !== ""
                    visible: (searching || win.view === "songs") && Music.tracks.length > 0
                    anchors.fill: parent
                    anchors.leftMargin: 28
                    anchors.rightMargin: 20
                    bottomMargin: 20
                    boundsBehavior: Flickable.StopAtBounds
                    model: searching ? results.songs : Music.tracks
                    delegate: SongRow {
                        required property var modelData
                        required property int index
                        width: songList.width
                        song: modelData
                        number: index + 1
                        onPicked: Music.play(songList.model, index)
                    }
                    header: Column {
                        width: songList.width
                        topPadding: 20
                        bottomPadding: 14
                        spacing: 18
                        PageTitle {
                            text: songList.searching ? "Results" : "Songs"
                            detail: songList.searching ? (results.songs.length === 1 ? "1 song" : results.songs.length + " songs") : Music.tracks.length + " songs · " + Music.length(Music.tracks.reduce((s, t) => s + t.duration, 0))
                            list: songList.searching ? results.songs : Music.tracks
                        }
                        // albums that match, above the songs
                        Row {
                            visible: songList.searching && results.albums.length > 0
                            spacing: 18
                            Repeater {
                                model: results.albums.slice(0, 5)
                                delegate: AlbumTile {
                                    required property var modelData
                                    album: modelData
                                    width: 150
                                    onOpened: {
                                        search.text = "";
                                        win.openAlbum(modelData);
                                    }
                                }
                            }
                        }
                    }
                }

                // artists
                ListView {
                    id: artistList
                    visible: win.query === "" && win.view === "artists" && Music.tracks.length > 0
                    anchors.fill: parent
                    anchors.leftMargin: 28
                    anchors.rightMargin: 20
                    bottomMargin: 20
                    boundsBehavior: Flickable.StopAtBounds
                    model: Music.artists
                    header: Item {
                        width: artistList.width
                        height: 86
                        PageTitle {
                            y: 20
                            text: "Artists"
                            detail: Music.artists.length === 1 ? "1 artist" : Music.artists.length + " artists"
                            list: Music.tracks
                        }
                    }
                    delegate: ArtistRow {
                        required property var modelData
                        width: artistList.width
                        artist: modelData
                        onPicked: win.openArtist(modelData.name)
                    }
                }

                // one artist's albums
                GridView {
                    id: artistGrid
                    visible: win.query === "" && win.view === "artist" && win.artist !== null
                    anchors.fill: parent
                    anchors.leftMargin: 28
                    anchors.rightMargin: 16
                    bottomMargin: 24
                    readonly property int columns: Math.max(2, Math.floor((width + 4) / 196))
                    cellWidth: width / columns
                    cellHeight: cellWidth + 58
                    boundsBehavior: Flickable.StopAtBounds
                    model: win.artist ? win.artist.albums : []
                    delegate: AlbumTile {
                        required property var modelData
                        album: modelData
                        width: artistGrid.cellWidth - 22
                        onOpened: win.openAlbum(modelData)
                    }
                    header: Column {
                        width: artistGrid.width
                        topPadding: 20
                        bottomPadding: 20
                        spacing: 10
                        BackLink {
                            text: "Artists"
                            onPicked: win.go("artists")
                        }
                        PageTitle {
                            text: win.artist ? win.artist.name : ""
                            detail: win.artist ? (win.artist.albums.length === 1 ? "1 album" : win.artist.albums.length + " albums") + " · " + win.artist.songs + (win.artist.songs === 1 ? " song" : " songs") : ""
                            list: win.artist ? win.artist.albums.reduce((all, a) => all.concat(a.tracks), []) : []
                        }
                    }
                }

                // --- nothing to show
                Column {
                    anchors.centerIn: parent
                    width: Math.min(400, parent.width - 60)
                    spacing: 12
                    visible: Music.tracks.length === 0 || (win.query !== "" && results.songs.length === 0 && results.albums.length === 0)

                    Cover {
                        anchors.horizontalCenter: parent.horizontalCenter
                        size: 96
                        radius: 28
                        seed: "empty"
                        visible: win.query === ""
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: win.query !== "" ? "No luck with “" + search.text.trim() + "”" : !Music.loaded || Music.scanning ? "Reading your music…" : "Nothing to play yet"
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 22
                        font.weight: Font.Bold
                        wrapMode: Text.WordWrap
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        visible: win.query === "" && Music.loaded && !Music.scanning
                        text: "Put songs in your Music folder and they'll show up here. MP3, FLAC, Ogg, Opus, M4A and WAV all work."
                        color: Theme.ink2
                        font.family: Theme.font
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        wrapMode: Text.WordWrap
                        lineHeight: 1.15
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 10
                        topPadding: 6
                        visible: win.query === "" && Music.loaded && !Music.scanning
                        PillButton {
                            text: "Open Music folder"
                            onClicked: Quickshell.execDetached(["xdg-open", Music.folder])
                        }
                        PillButton {
                            text: "Look again"
                            primary: false
                            onClicked: Music.rescan()
                        }
                    }
                }
            }

            // search across everything
            QtObject {
                id: results
                readonly property var songs: win.query === "" ? [] : Music.tracks.filter(t => (t.title + " " + t.artist + " " + t.album).toLowerCase().includes(win.query))
                readonly property var albums: win.query === "" ? [] : Music.albums.filter(a => (a.title + " " + a.artist).toLowerCase().includes(win.query))
            }

            // --- the player
            PlayerBar {
                id: bar
                anchors.bottom: parent.bottom
                width: parent.width
                onArtistPicked: name => win.openArtist(name)
                onAlbumPicked: key => {
                    const a = Music.albums.find(x => x.key === key);
                    if (a) {
                        search.text = "";
                        win.openAlbum(a);
                    }
                }
            }
        }
    }

    // --- pieces -------------------------------------------------------------

    // album art, or a soft pebble of color picked from the album's name
    component Cover: ClippingRectangle {
        id: cover
        property string art: ""
        property string seed: ""
        property real size: 160
        readonly property real hue: {
            let h = 0;
            for (let i = 0; i < seed.length; i++)
                h = (h * 31 + seed.charCodeAt(i)) % 360;
            return h / 360;
        }
        width: size
        height: size
        radius: size * 0.11
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: Qt.hsla(cover.hue, 0.62, Theme.dark ? 0.5 : 0.72, 1)
                }
                GradientStop {
                    position: 1
                    color: Qt.hsla((cover.hue + 0.08) % 1, 0.7, Theme.dark ? 0.34 : 0.56, 1)
                }
            }
        }
        Glyph {
            visible: img.status !== Image.Ready
            anchors.centerIn: parent
            icon: Icons.note
            color: Qt.rgba(1, 1, 1, 0.85)
            size: cover.size * 0.34
            weight: 2
        }
        Image {
            id: img
            anchors.fill: parent
            source: cover.art ? "file://" + cover.art : ""
            sourceSize: Qt.size(cover.size * 2, cover.size * 2)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
        }
    }

    component AlbumTile: Item {
        id: tile
        property var album: null
        signal opened
        height: width + 52

        Cover {
            id: art
            size: tile.width
            art: tile.album ? tile.album.art : ""
            seed: tile.album ? tile.album.key : ""
            scale: hover.hovered ? 1.03 : 1
            Behavior on scale {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.OutBack
                }
            }
            // a play pebble that rises in when you point at the album
            Rectangle {
                width: 42
                height: 42
                radius: 21
                x: parent.width - width - 10
                y: parent.height - height - (hover.hovered ? 10 : 2)
                opacity: hover.hovered ? 1 : 0
                color: playHover.hovered ? Qt.lighter(Theme.accent, 1.12) : Theme.accent
                Behavior on opacity {
                    NumberAnimation {
                        duration: 160
                    }
                }
                Behavior on y {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.OutCubic
                    }
                }
                Glyph {
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: 1
                    icon: Icons.play
                    color: "white"
                    size: 18
                }
                HoverHandler {
                    id: playHover
                    cursorShape: Qt.PointingHandCursor
                }
                TapHandler {
                    onTapped: Music.play(tile.album.tracks, 0)
                }
            }
        }
        Text {
            y: tile.width + 10
            width: tile.width
            text: tile.album ? tile.album.title : ""
            elide: Text.ElideRight
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: Font.Bold
        }
        Text {
            y: tile.width + 30
            width: tile.width
            text: tile.album ? tile.album.artist : ""
            elide: Text.ElideRight
            color: Theme.ink2
            font.family: Theme.font
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        HoverHandler {
            id: hover
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            onTapped: tile.opened()
        }
    }

    // a song in a list; the one playing gets the accent and a little equalizer
    component SongRow: Rectangle {
        id: row
        property var song: null
        property int number: 0
        property bool showAlbum: true
        property bool showArtist: true
        readonly property bool current: song !== null && song.id === Music.trackId
        signal picked
        height: 50
        radius: 12
        color: rowHover.hovered ? Theme.wash(0.05) : "transparent"

        Item {
            x: 8
            width: 30
            height: parent.height
            Text {
                visible: !row.current
                anchors.centerIn: parent
                text: row.number
                color: Theme.ink3
                font.family: Theme.font
                font.pixelSize: 13
                font.weight: Font.Bold
            }
            Bars {
                visible: row.current
                anchors.centerIn: parent
                moving: Music.playing
            }
        }
        Column {
            x: 48
            anchors.verticalCenter: parent.verticalCenter
            width: (row.width - 48 - 70) * (row.showAlbum ? 0.55 : 1)
            spacing: 1
            Text {
                width: parent.width
                text: row.song ? row.song.title : ""
                elide: Text.ElideRight
                color: row.current ? Theme.accent : Theme.ink
                font.family: Theme.font
                font.pixelSize: 14
                font.weight: Font.Bold
            }
            Text {
                visible: row.showArtist
                width: parent.width
                text: row.song ? row.song.artist : ""
                elide: Text.ElideRight
                color: Theme.ink2
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
        }
        Text {
            visible: row.showAlbum
            x: 48 + (row.width - 48 - 70) * 0.58
            width: (row.width - 48 - 70) * 0.4
            anchors.verticalCenter: parent.verticalCenter
            text: row.song ? row.song.album : ""
            elide: Text.ElideRight
            color: Theme.ink2
            font.family: Theme.font
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            text: row.song ? Music.clock(row.song.duration) : ""
            color: Theme.ink3
            font.family: Theme.font
            font.pixelSize: 13
            font.weight: Font.DemiBold
            font.features: {
                "tnum": 1
            }
        }
        HoverHandler {
            id: rowHover
        }
        TapHandler {
            onTapped: row.picked()
        }
    }

    component ArtistRow: Rectangle {
        id: arow
        property var artist: null
        signal picked
        height: 68
        radius: 14
        color: artistHover.hovered ? Theme.wash(0.05) : "transparent"
        Cover {
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            size: 52
            radius: 26
            art: arow.artist ? arow.artist.art : ""
            seed: arow.artist ? arow.artist.name : ""
        }
        Column {
            x: 76
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Text {
                text: arow.artist ? arow.artist.name : ""
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: 15
                font.weight: Font.Bold
            }
            Text {
                text: !arow.artist ? "" : (arow.artist.albums.length === 1 ? "1 album" : arow.artist.albums.length + " albums") + " · " + arow.artist.songs + (arow.artist.songs === 1 ? " song" : " songs")
                color: Theme.ink2
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
        }
        Glyph {
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            icon: Icons.chevron
            color: Theme.ink3
            size: 14
        }
        HoverHandler {
            id: artistHover
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            onTapped: arow.picked()
        }
    }

    component PageTitle: Row {
        id: title
        property string text: ""
        property string detail: ""
        property var list: []
        spacing: 16
        Column {
            spacing: 2
            Text {
                text: title.text
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: 26
                font.weight: Font.ExtraBold
                font.letterSpacing: -0.5
            }
            Text {
                text: title.detail
                color: Theme.ink2
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
        }
        PlayButtons {
            anchors.verticalCenter: parent.verticalCenter
            list: title.list
        }
    }

    component PlayButtons: Row {
        id: buttons
        property var list: []
        spacing: 8
        visible: list.length > 0
        PillButton {
            text: "Play"
            onClicked: {
                if (Music.shuffle)
                    Music.setShuffle(false);
                Music.play(buttons.list, 0);
            }
        }
        PillButton {
            text: "Shuffle"
            primary: false
            onClicked: Music.playShuffled(buttons.list)
        }
    }

    component BackLink: Row {
        id: back
        property string text: ""
        signal picked
        spacing: 4
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            icon: Icons.chevron
            rotation: 180
            color: Theme.accent
            size: 14
        }
        Text {
            text: back.text
            color: Theme.accent
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: Font.Bold
        }
        HoverHandler {
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            onTapped: back.picked()
        }
    }

    component NavItem: Rectangle {
        id: nav
        property var icon
        property string label: ""
        property int count: 0
        property bool current: false
        signal picked
        width: parent ? parent.width : 200
        height: 40
        radius: 11
        color: current ? Theme.alpha(Theme.accent, Theme.dark ? 0.22 : 0.12) : navHover.hovered ? Theme.wash(0.05) : "transparent"
        Glyph {
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            icon: nav.icon
            color: nav.current ? Theme.accent : Theme.ink2
            size: 17
            weight: 2
        }
        Text {
            x: 40
            anchors.verticalCenter: parent.verticalCenter
            text: nav.label
            color: nav.current ? Theme.accent : Theme.ink
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: Font.Bold
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            visible: nav.count > 0
            text: nav.count
            color: Theme.ink3
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.Bold
        }
        HoverHandler {
            id: navHover
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            onTapped: nav.picked()
        }
    }

    // three little bars that dance while it plays
    component Bars: Row {
        id: bars
        property bool moving: true
        spacing: 2
        height: 14
        Repeater {
            model: [8, 14, 10]
            delegate: Rectangle {
                id: bar
                required property int modelData
                required property int index
                width: 3
                radius: 1.5
                height: modelData
                anchors.bottom: parent.bottom
                color: Theme.accent
                SequentialAnimation on height {
                    running: bars.moving && bars.visible
                    loops: Animation.Infinite
                    alwaysRunToEnd: true
                    NumberAnimation {
                        to: 14
                        duration: 240 + bar.index * 70
                        easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        to: 4
                        duration: 280 + bar.index * 50
                        easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        to: bar.modelData
                        duration: 220
                        easing.type: Easing.InOutSine
                    }
                }
            }
        }
    }

    // a thin track you can grab anywhere
    component Scrubber: Item {
        id: scrub
        property real value: 0
        property real to: 1
        property bool active: true
        readonly property bool dragging: mouse.pressed
        property real dragValue: 0
        readonly property real shown: dragging ? dragValue : value
        signal moved(real value)
        signal released(real value)
        height: 18
        Rectangle {
            id: track
            width: parent.width
            height: mouse.containsMouse || scrub.dragging ? 6 : 4
            radius: height / 2
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.wash(0.12)
            Behavior on height {
                NumberAnimation {
                    duration: 120
                }
            }
            Rectangle {
                width: scrub.to > 0 ? Math.max(0, Math.min(1, scrub.shown / scrub.to)) * parent.width : 0
                height: parent.height
                radius: parent.radius
                color: scrub.active ? Theme.accent : Theme.wash(0.2)
            }
        }
        Rectangle {
            visible: scrub.active && (mouse.containsMouse || scrub.dragging)
            width: 14
            height: 14
            radius: 7
            x: (scrub.to > 0 ? Math.max(0, Math.min(1, scrub.shown / scrub.to)) : 0) * scrub.width - 7
            anchors.verticalCenter: parent.verticalCenter
            color: "white"
            border.color: Theme.wash(0.2)
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            anchors.margins: -4
            hoverEnabled: true
            enabled: scrub.active
            cursorShape: Qt.PointingHandCursor
            function at(x) {
                return Math.max(0, Math.min(1, (x - 4) / scrub.width)) * scrub.to;
            }
            onPressed: e => {
                scrub.dragValue = at(e.x);
                scrub.moved(scrub.dragValue);
            }
            onPositionChanged: e => {
                if (pressed) {
                    scrub.dragValue = at(e.x);
                    scrub.moved(scrub.dragValue);
                }
            }
            onReleased: e => scrub.released(at(e.x))
        }
    }

    component RoundButton: Rectangle {
        id: btn
        property var icon
        property bool on: false
        property real glyphSize: 18
        signal clicked
        width: 36
        height: 36
        radius: width / 2
        color: btnHover.hovered ? Theme.wash(0.07) : "transparent"
        scale: btnTap.pressed ? 0.9 : 1
        Behavior on scale {
            NumberAnimation {
                duration: 120
            }
        }
        Glyph {
            anchors.centerIn: parent
            icon: btn.icon
            color: btn.on ? Theme.accent : Theme.ink
            size: btn.glyphSize
            weight: 2
        }
        // a dot under it when it's switched on
        Rectangle {
            visible: btn.on
            width: 4
            height: 4
            radius: 2
            color: Theme.accent
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 1
        }
        HoverHandler {
            id: btnHover
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            id: btnTap
            onTapped: btn.clicked()
        }
    }

    component PlayerBar: Rectangle {
        id: player
        readonly property var t: Music.track
        signal artistPicked(string name)
        signal albumPicked(string key)
        height: 96
        color: Theme.dark ? Qt.rgba(1, 1, 1, 0.04) : Qt.rgba(1, 1, 1, 0.75)

        // the cover's color, glowing in from the left
        Rectangle {
            anchors.fill: parent
            opacity: player.t && player.t.tint ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 600
                }
            }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop {
                    position: 0
                    color: player.t && player.t.tint ? Theme.alpha(Qt.lighter(player.t.tint, 1), Theme.dark ? 0.42 : 0.3) : "transparent"
                }
                GradientStop {
                    position: 0.55
                    color: "transparent"
                }
            }
        }
        Rectangle {
            width: parent.width
            height: 1
            color: Theme.line
        }

        // what's playing
        Row {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14
            width: Math.min(300, (player.width - 520) / 2 - 10)
            Cover {
                size: 60
                radius: 12
                art: player.t ? player.t.art : ""
                seed: player.t ? player.t.albumKey : "nothing"
                HoverHandler {
                    cursorShape: player.t ? Qt.PointingHandCursor : Qt.ArrowCursor
                }
                TapHandler {
                    onTapped: if (player.t)
                        player.albumPicked(player.t.albumKey)
                }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 74
                spacing: 2
                Text {
                    width: parent.width
                    text: player.t ? player.t.title : "Pick something to play"
                    elide: Text.ElideRight
                    color: player.t ? Theme.ink : Theme.ink3
                    font.family: Theme.font
                    font.pixelSize: 15
                    font.weight: Font.Bold
                }
                Text {
                    width: parent.width
                    visible: player.t !== null
                    text: player.t ? player.t.artist : ""
                    elide: Text.ElideRight
                    color: Theme.ink2
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    HoverHandler {
                        cursorShape: Qt.PointingHandCursor
                    }
                    TapHandler {
                        onTapped: player.artistPicked(player.t.artist)
                    }
                }
            }
        }

        // the controls and where you are in the song
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(480, player.width - 560)
            spacing: 4
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 14
                RoundButton {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: Icons.shuffle
                    on: Music.shuffle
                    glyphSize: 17
                    onClicked: Music.setShuffle(!Music.shuffle)
                }
                RoundButton {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: Icons.prev
                    onClicked: Music.prev()
                }
                Rectangle {
                    width: 46
                    height: 46
                    radius: 23
                    color: Theme.accent
                    scale: playTap.pressed ? 0.9 : playHover.hovered ? 1.06 : 1
                    Behavior on scale {
                        NumberAnimation {
                            duration: 160
                            easing.type: Easing.OutBack
                        }
                    }
                    Glyph {
                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: Music.playing ? 0 : 1
                        icon: Music.playing ? Icons.pause : Icons.play
                        color: "white"
                        size: 20
                    }
                    HoverHandler {
                        id: playHover
                        cursorShape: Qt.PointingHandCursor
                    }
                    TapHandler {
                        id: playTap
                        onTapped: Music.toggle()
                    }
                }
                RoundButton {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: Icons.next
                    onClicked: Music.next()
                }
                RoundButton {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: Music.repeat === "one" ? Icons.repeatOne : Icons.repeat
                    on: Music.repeat !== "off"
                    glyphSize: 17
                    onClicked: Music.cycleRepeat()
                }
            }
            Row {
                width: parent.width
                spacing: 10
                Text {
                    width: 40
                    horizontalAlignment: Text.AlignRight
                    anchors.verticalCenter: parent.verticalCenter
                    text: Music.clock(seek.shown)
                    color: Theme.ink2
                    font.family: Theme.font
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    font.features: {
                        "tnum": 1
                    }
                }
                Scrubber {
                    id: seek
                    width: parent.width - 100
                    anchors.verticalCenter: parent.verticalCenter
                    active: player.t !== null
                    value: Music.position
                    to: Math.max(0.1, Music.duration)
                    onReleased: v => Music.seek(v)
                }
                Text {
                    width: 40
                    anchors.verticalCenter: parent.verticalCenter
                    text: player.t ? "-" + Music.clock(Music.duration - seek.shown) : ""
                    color: Theme.ink2
                    font.family: Theme.font
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    font.features: {
                        "tnum": 1
                    }
                }
            }
        }

        // volume
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 22
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                icon: Music.volume === 0 ? Icons.volumeMute : Icons.volume
                color: Theme.ink2
                size: 18
                weight: 2
            }
            Scrubber {
                anchors.verticalCenter: parent.verticalCenter
                width: 110
                value: Music.volume
                to: 1
                onMoved: v => Music.setVolume(v)
            }
        }
    }
}
