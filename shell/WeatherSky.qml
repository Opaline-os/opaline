import QtQuick
import QtQuick.Shapes
import QtQuick.Effects

// The sky behind the Weather app: the right blue (or grey, or navy) for the
// weather and the hour, the sun or the moon and stars, clouds drifting past
// at different depths, fog, and lightning that lights the whole window.
Item {
    id: root

    property bool running: true
    readonly property string sky: WeatherScene.sky
    readonly property bool night: WeatherScene.night

    readonly property bool sunOut: sky === "clear" || sky === "partly"
    readonly property bool moonOut: sky === "night" || sky === "partlyNight"
    // how many clouds and how dark, by layer
    readonly property int cloudCount: ({
            clear: 0,
            night: 0,
            partly: 3,
            partlyNight: 3,
            cloudy: 7,
            fog: 3,
            drizzle: 6,
            rain: 7,
            snow: 6,
            storm: 8
        })[sky] || 0
    readonly property color cloudColor: sky === "storm" ? "#4a5566" : sky === "rain" ? "#7c8b9e" : sky === "drizzle" ? "#93a2b4" : night ? "#56637a" : sky === "snow" ? "#dde5ee" : sky === "cloudy" ? "#e3e9f0" : "#ffffff"

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0
                color: WeatherScene.top
                Behavior on color {
                    ColorAnimation {
                        duration: 1200
                    }
                }
            }
            GradientStop {
                position: 1
                color: WeatherScene.bottom
                Behavior on color {
                    ColorAnimation {
                        duration: 1200
                    }
                }
            }
        }
    }

    // --- stars, only on clear-ish nights
    Item {
        anchors.fill: parent
        opacity: root.moonOut ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: 1200
            }
        }
        Repeater {
            model: 46
            delegate: Rectangle {
                id: star
                required property int index
                readonly property real s: Math.random() < 0.2 ? 2.4 : 1.4
                x: Math.random() * root.width
                y: Math.random() * root.height * 0.6
                width: s
                height: s
                radius: s / 2
                color: "#ffffff"
                opacity: 0.4
                SequentialAnimation on opacity {
                    running: root.running && root.moonOut
                    loops: Animation.Infinite
                    PauseAnimation {
                        duration: Math.random() * 4000
                    }
                    NumberAnimation {
                        to: 0.95
                        duration: 900 + Math.random() * 1400
                        easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        to: 0.25
                        duration: 900 + Math.random() * 1400
                        easing.type: Easing.InOutSine
                    }
                }
            }
        }
    }

    // --- the sun, high on the right, with a slow turning halo
    Item {
        id: sun
        readonly property real r: 46
        // beside the big temperature, clear of the header
        x: root.width - 200
        y: 190
        opacity: root.sunOut ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: 1200
            }
        }

        Shape {
            x: -320
            y: -320
            width: 640
            height: 640
            ShapePath {
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: 320
                    centerY: 320
                    centerRadius: 320
                    focalX: 320
                    focalY: 320
                    GradientStop {
                        position: 0
                        color: Qt.rgba(1, 0.93, 0.7, 0.55)
                    }
                    GradientStop {
                        position: 0.25
                        color: Qt.rgba(1, 0.88, 0.6, 0.18)
                    }
                    GradientStop {
                        position: 1
                        color: Qt.rgba(1, 0.9, 0.7, 0)
                    }
                }
                PathSvg {
                    path: "M0 320A320 320 0 1 1 640 320A320 320 0 1 1 0 320Z"
                }
            }
        }
        // rays: long soft wedges that fade out, turning very slowly
        Item {
            opacity: 0.6
            RotationAnimation on rotation {
                running: root.running && root.sunOut
                from: 0
                to: 360
                duration: 180000
                loops: Animation.Infinite
            }
            Repeater {
                model: 9
                delegate: Shape {
                    required property int index
                    readonly property real reach: 230 + (index % 3) * 60
                    rotation: index * 40 + (index % 2) * 9
                    transformOrigin: Item.TopLeft
                    ShapePath {
                        strokeColor: "transparent"
                        fillGradient: LinearGradient {
                            x1: 0
                            y1: 0
                            x2: 0
                            y2: -reach
                            GradientStop {
                                position: 0
                                color: Qt.rgba(1, 0.98, 0.88, 0.3)
                            }
                            GradientStop {
                                position: 1
                                color: Qt.rgba(1, 0.98, 0.88, 0)
                            }
                        }
                        PathSvg {
                            path: "M-5 0L-" + (16 + index % 3 * 5) + " -" + reach + "L" + (16 + index % 3 * 5) + " -" + reach + "L5 0Z"
                        }
                    }
                }
            }
        }
        Rectangle {
            x: -sun.r
            y: -sun.r
            width: sun.r * 2
            height: sun.r * 2
            radius: sun.r
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: "#fff6cf"
                }
                GradientStop {
                    position: 1
                    color: "#ffd36b"
                }
            }
            SequentialAnimation on scale {
                running: root.running && root.sunOut
                loops: Animation.Infinite
                NumberAnimation {
                    to: 1.04
                    duration: 3200
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    to: 1
                    duration: 3200
                    easing.type: Easing.InOutSine
                }
            }
        }
        // faint glints down the diagonal, like light in a lens
        Repeater {
            model: [
                { d: 170, r: 16, a: 0.16 },
                { d: 250, r: 7, a: 0.2 },
                { d: 330, r: 26, a: 0.08 }
            ]
            delegate: Rectangle {
                required property var modelData
                x: -modelData.d * 0.85 - modelData.r
                y: modelData.d * 0.55 - modelData.r
                width: modelData.r * 2
                height: width
                radius: modelData.r
                color: Qt.rgba(1, 0.97, 0.85, modelData.a)
            }
        }
    }

    // --- the moon
    Item {
        x: root.width - 190
        y: 200
        opacity: root.moonOut ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: 1200
            }
        }
        Shape {
            x: -180
            y: -180
            width: 360
            height: 360
            ShapePath {
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: 180
                    centerY: 180
                    centerRadius: 180
                    focalX: 180
                    focalY: 180
                    GradientStop {
                        position: 0
                        color: Qt.rgba(0.85, 0.87, 1, 0.3)
                    }
                    GradientStop {
                        position: 1
                        color: Qt.rgba(0.85, 0.87, 1, 0)
                    }
                }
                PathSvg {
                    path: "M0 180A180 180 0 1 1 360 180A180 180 0 1 1 0 180Z"
                }
            }
        }
        WeatherIcon {
            x: -56
            y: -56
            size: 112
            sky: "night"
        }
    }

    // --- clouds, far ones small and slow, near ones big and quicker
    Item {
        id: clouds
        anchors.fill: parent
        Repeater {
            model: 9
            delegate: Item {
                id: cloud
                required property int index
                readonly property bool shown: index < root.cloudCount
                // depth: 0 far, 1 near
                readonly property real depth: (index % 3) / 2
                readonly property real w: 220 + depth * 240 + Math.random() * 60
                readonly property real seed: Math.random()
                property real progress: 0

                width: w
                height: w * 0.42
                // each cloud starts somewhere different along the same trip
                x: -w + ((progress + seed) % 1) * (root.width + w)
                y: (index * 53 % 180) + depth * 40 - 20
                opacity: shown ? (0.55 + depth * 0.4) : 0
                visible: opacity > 0.01
                Behavior on opacity {
                    NumberAnimation {
                        duration: 1600
                    }
                }

                NumberAnimation on progress {
                    running: root.running && cloud.visible
                    from: 0
                    to: 1
                    duration: 240000 - cloud.depth * 130000
                    loops: Animation.Infinite
                }

                Item {
                    id: puffs
                    anchors.fill: parent
                    // one layer, so the puffs merge into a cloud instead of
                    // showing through each other; soft edges when there's a GPU
                    layer.enabled: true
                    layer.effect: Theme.lite ? null : softEdges
                    Component {
                        id: softEdges
                        MultiEffect {
                            blurEnabled: true
                            blur: 0.35
                            blurMax: 24
                        }
                    }
                    Repeater {
                        // a flat base with lumps on top, different for each cloud
                        model: [
                            { x: 0.06, y: 0.46, r: 0.2 },
                            { x: 0.22, y: 0.22, r: 0.26 + cloud.seed * 0.06 },
                            { x: 0.46, y: 0.08, r: 0.3 },
                            { x: 0.66, y: 0.26 - cloud.seed * 0.1, r: 0.24 },
                            { x: 0.8, y: 0.46, r: 0.17 }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            x: modelData.x * cloud.w
                            y: modelData.y * cloud.w * 0.42
                            width: modelData.r * cloud.w
                            height: width
                            radius: width / 2
                            color: root.cloudColor
                            // a faint rim, so clouds have soft edges even without blur
                            Rectangle {
                                visible: Theme.lite
                                anchors.centerIn: parent
                                width: parent.width + 14
                                height: width
                                radius: width / 2
                                color: Qt.rgba(root.cloudColor.r, root.cloudColor.g, root.cloudColor.b, 0.35)
                                z: -1
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: parent.width + 12
                                    height: width
                                    radius: width / 2
                                    color: Qt.rgba(root.cloudColor.r, root.cloudColor.g, root.cloudColor.b, 0.15)
                                    z: -1
                                }
                            }
                            Behavior on color {
                                ColorAnimation {
                                    duration: 1200
                                }
                            }
                        }
                    }
                    Rectangle {
                        x: cloud.w * 0.08
                        y: cloud.height * 0.6
                        width: cloud.w * 0.86
                        height: cloud.height * 0.36
                        radius: height / 2
                        color: root.cloudColor
                    }
                }
            }
        }
    }

    // --- fog: wide soft bands drifting both ways
    Item {
        anchors.fill: parent
        opacity: root.sky === "fog" ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: 1500
            }
        }
        Repeater {
            model: 4
            delegate: Rectangle {
                id: band
                required property int index
                width: root.width * 1.6
                height: 120 + index * 30
                y: root.height * (0.18 + index * 0.2)
                radius: height / 2
                color: root.night ? Qt.rgba(0.75, 0.8, 0.86, 0.12) : Qt.rgba(1, 1, 1, 0.3)
                layer.enabled: !Theme.lite
                layer.effect: MultiEffect {
                    blurEnabled: true
                    blur: 1
                    blurMax: 48
                }
                SequentialAnimation on x {
                    running: root.running && band.visible
                    loops: Animation.Infinite
                    NumberAnimation {
                        from: -root.width * 0.5
                        to: -root.width * 0.05
                        duration: 26000 + band.index * 7000
                        easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        from: -root.width * 0.05
                        to: -root.width * 0.5
                        duration: 26000 + band.index * 7000
                        easing.type: Easing.InOutSine
                    }
                }
            }
        }
    }

    // --- lightning: the whole sky flickers, and a bolt hangs there for a moment
    Rectangle {
        id: flash
        anchors.fill: parent
        color: "#e8efff"
        opacity: 0
    }
    Shape {
        id: bolt
        property string path: "M0 0"
        opacity: flash.opacity * 1.3
        visible: opacity > 0.01
        anchors.fill: parent
        ShapePath {
            strokeColor: "#fbfdff"
            strokeWidth: 2.6
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.RoundCap
            PathSvg {
                path: bolt.path
            }
        }
    }
    function newBolt() {
        let x = root.width * (0.15 + Math.random() * 0.7), y = 0;
        let p = "M" + x + " " + y;
        while (y < root.height * 0.55) {
            x += (Math.random() - 0.5) * 60;
            y += 18 + Math.random() * 34;
            p += "L" + x + " " + y;
            // a little fork now and then
            if (Math.random() < 0.18) {
                const fx = x + (Math.random() - 0.5) * 90, fy = y + 30 + Math.random() * 40;
                p += "M" + fx + " " + fy + "L" + x + " " + y;
            }
        }
        bolt.path = p;
    }
    Timer {
        running: root.running && root.sky === "storm"
        interval: 5000
        repeat: true
        onTriggered: {
            interval = 3500 + Math.random() * 9000;
            root.newBolt();
            strike.restart();
        }
    }
    SequentialAnimation {
        id: strike
        NumberAnimation {
            target: flash
            property: "opacity"
            to: 0.55
            duration: 60
        }
        NumberAnimation {
            target: flash
            property: "opacity"
            to: 0.1
            duration: 90
        }
        NumberAnimation {
            target: flash
            property: "opacity"
            to: 0.45
            duration: 50
        }
        NumberAnimation {
            target: flash
            property: "opacity"
            to: 0
            duration: 700
            easing.type: Easing.OutQuad
        }
    }
}
