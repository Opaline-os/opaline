import QtQuick
import QtQuick.Shapes

// Opaline's own weather pictures: filled and softly lit, no outlines. The sun
// wears a broken orbit instead of rays, clouds are a stack of pebbles (like
// the window buttons), rain falls in capsules and snow in little ringed pips.
// Drawn on a 64×64 grid and scaled, so they're crisp at any size.
//
// `sky` takes Weather.sky names: clear, night, partly, partlyNight, cloudy,
// fog, drizzle, rain, snow, storm. `live` lets the hero one move a little.
Item {
    id: root

    property string sky: "clear"
    property real size: 48
    property bool live: false
    // a faint edge around white clouds, for pale skies and light cards
    property bool outlined: WeatherScene.bright

    // The top of the picture at x (in pixels), so rain lands on the cloud's
    // actual curve rather than on a flat line. NaN where there's nothing.
    function surfaceAt(x) {
        const g = x * 64 / size;
        let best = NaN;
        const disc = (cx, cy, r) => {
            const dx = g - cx;
            if (Math.abs(dx) >= r)
                return;
            const y = cy - Math.sqrt(r * r - dx * dx);
            if (isNaN(best) || y < best)
                best = y;
        };
        if (hasCloud) {
            const ox = partial ? 5 : 0;
            disc(22 + ox, 36 + cloudY, 10);
            disc(34 + ox, 28 + cloudY, 13);
            disc(45 + ox, 36 + cloudY, 10);
        }
        if (hasSun)
            partial ? disc(23, 24, 11.5) : disc(32, 32, 14);
        if (hasMoon)
            partial ? disc(24, 24, 12.6) : disc(32, 32, 15);
        return best * size / 64;
    }

    readonly property bool hasSun: sky === "clear" || sky === "partly"
    readonly property bool hasMoon: sky === "night" || sky === "partlyNight"
    readonly property bool hasCloud: !(sky === "clear" || sky === "night")
    readonly property bool partial: sky === "partly" || sky === "partlyNight"
    readonly property bool falls: sky === "drizzle" || sky === "rain" || sky === "snow" || sky === "storm"
    readonly property bool heavy: sky === "storm"
    // the cloud sits lower when nothing falls out of it, and to the side of a peeking sun
    readonly property real cloudY: partial ? 9 : falls || sky === "fog" ? -3 : 3
    readonly property real cloudTop: 15 + cloudY

    implicitWidth: size
    implicitHeight: size

    Item {
        width: 64
        height: 64
        scale: root.size / 64
        transformOrigin: Item.TopLeft

        // --- the sun: a warm disc with a broken orbit around it
        Item {
            visible: root.hasSun
            width: 64
            height: 64
            x: root.partial ? -9 : 0
            y: root.partial ? -8 : 0
            scale: root.partial ? 0.82 : 1

            Shape {
                anchors.fill: parent
                ShapePath {
                    strokeColor: "transparent"
                    fillGradient: LinearGradient {
                        x1: 20
                        y1: 18
                        x2: 44
                        y2: 46
                        GradientStop {
                            position: 0
                            color: "#ffe17a"
                        }
                        GradientStop {
                            position: 1
                            color: "#ff9a3d"
                        }
                    }
                    PathSvg {
                        path: "M18 32A14 14 0 1 1 46 32A14 14 0 1 1 18 32Z"
                    }
                }
                // a little opal sheen
                ShapePath {
                    strokeColor: "transparent"
                    fillColor: Qt.rgba(1, 1, 1, 0.42)
                    PathSvg {
                        path: "M23 27A5 3.6 -35 1 1 31 22A5 3.6 -35 1 1 23 27Z"
                    }
                }
            }
            Shape {
                id: ring
                anchors.fill: parent
                RotationAnimation on rotation {
                    running: root.live && root.visible
                    from: 0
                    to: 360
                    duration: 40000
                    loops: Animation.Infinite
                }
                ShapePath {
                    strokeColor: "#ffc04a"
                    strokeWidth: 3.2
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathSvg {
                        path: "M42.5 13.81A21 21 0 0 1 52.68 35.65M42.5 50.19A21 21 0 0 1 18.5 48.09M11 32A21 21 0 0 1 24.82 12.27"
                    }
                }
            }
        }

        // --- the moon: a crescent and one sparkle
        Shape {
            visible: root.hasMoon
            width: 64
            height: 64
            x: root.partial ? -8 : 0
            y: root.partial ? -8 : 0
            scale: root.partial ? 0.84 : 1
            ShapePath {
                strokeColor: "transparent"
                fillGradient: LinearGradient {
                    x1: 18
                    y1: 18
                    x2: 46
                    y2: 46
                    GradientStop {
                        position: 0
                        color: "#f4f1ff"
                    }
                    GradientStop {
                        position: 1
                        color: "#b8b4f2"
                    }
                }
                PathSvg {
                    path: "M31.02 17.03A15 15 0 1 0 46.64 35.25A12 12 0 0 1 31.02 17.03Z"
                }
            }
            ShapePath {
                strokeColor: "transparent"
                fillColor: "#fff3c4"
                PathSvg {
                    path: "M48 9Q48.7 14.3 54 15Q48.7 15.7 48 21Q47.3 15.7 42 15Q47.3 14.3 48 9Z"
                }
            }
        }

        // --- the cloud: three pebbles melted into one, flat underneath
        Shape {
            visible: root.hasCloud
            width: 64
            height: 64
            x: root.partial ? 5 : 0
            y: root.cloudY
            ShapePath {
                strokeColor: root.outlined ? Qt.rgba(0.42, 0.5, 0.6, 0.45) : "transparent"
                strokeWidth: 1.2
                fillGradient: LinearGradient {
                    x1: 0
                    y1: 14
                    x2: 0
                    y2: 47
                    GradientStop {
                        position: 0
                        color: root.sky === "storm" ? "#a6b2c2" : root.sky === "rain" ? "#e4ebf3" : "#ffffff"
                    }
                    GradientStop {
                        position: 1
                        color: root.sky === "storm" ? "#6c7a8e" : root.sky === "rain" ? "#a9b8c9" : root.sky === "partlyNight" ? "#b9c2d8" : "#cfdceb"
                    }
                }
                PathSvg {
                    path: "M22 46A10 10 0 0 1 21.1 26A13 13 0 0 1 46.9 26.2A10 10 0 0 1 45 46Z"
                }
            }
            // the lit edge along the top pebble
            ShapePath {
                strokeColor: Qt.rgba(1, 1, 1, root.sky === "storm" ? 0.35 : 0.8)
                strokeWidth: 1.6
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathSvg {
                    path: "M25.5 21A13 13 0 0 1 38 16.2"
                }
            }
        }

        // --- what falls out of it
        Item {
            id: fall
            visible: root.falls || root.sky === "fog"
            width: 64
            height: 64
            property real drift: 0

            SequentialAnimation on drift {
                running: root.live && fall.visible
                loops: Animation.Infinite
                NumberAnimation {
                    from: 0
                    to: 1
                    duration: root.sky === "snow" ? 2600 : 900
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    from: 1
                    to: 0
                    duration: root.sky === "snow" ? 2600 : 900
                    easing.type: Easing.InOutSine
                }
            }

            // rain: slanted capsules
            Shape {
                visible: root.sky === "rain" || root.sky === "storm"
                anchors.fill: parent
                y: fall.drift * 2
                opacity: 1 - fall.drift * 0.25
                ShapePath {
                    strokeColor: "#4f9dff"
                    strokeWidth: 3.6
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathSvg {
                        path: root.heavy ? "M21 49l-2.2 6M43 49l-2.2 6" : "M23 49l-2.6 7M33.5 50l-2.6 7M44 49l-2.6 7"
                    }
                }
            }
            // drizzle: just dots
            Shape {
                visible: root.sky === "drizzle"
                anchors.fill: parent
                y: fall.drift * 2
                ShapePath {
                    strokeColor: "#5aa6ff"
                    strokeWidth: 3.8
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathSvg {
                        path: "M23 51l-0.1 0.3M33 55l-0.1 0.3M43 51l-0.1 0.3M28 58l-0.1 0.3M38 58l-0.1 0.3"
                    }
                }
            }
            // snow: ringed pips that sway
            Shape {
                visible: root.sky === "snow"
                anchors.fill: parent
                x: fall.drift * 2 - 1
                ShapePath {
                    strokeColor: "#9cc6f2"
                    strokeWidth: 1.4
                    fillColor: "#ffffff"
                    PathSvg {
                        path: "M20.5 52a2.6 2.6 0 1 0 5.2 0a2.6 2.6 0 1 0 -5.2 0M30.4 57a2.6 2.6 0 1 0 5.2 0a2.6 2.6 0 1 0 -5.2 0M40.3 52a2.6 2.6 0 1 0 5.2 0a2.6 2.6 0 1 0 -5.2 0"
                    }
                }
            }
            // storm: a chunky bolt
            Shape {
                visible: root.sky === "storm"
                anchors.fill: parent
                opacity: root.live ? 0.75 + fall.drift * 0.25 : 1
                ShapePath {
                    strokeColor: "#f59e0b"
                    strokeWidth: 1
                    joinStyle: ShapePath.RoundJoin
                    fillGradient: LinearGradient {
                        x1: 0
                        y1: 40
                        x2: 0
                        y2: 61
                        GradientStop {
                            position: 0
                            color: "#ffe066"
                        }
                        GradientStop {
                            position: 1
                            color: "#ffb020"
                        }
                    }
                    PathSvg {
                        path: "M35 40L27 52H33L30 61L41 48H35L38 40Z"
                    }
                }
            }
            // fog: soft bars under a lifted cloud
            Shape {
                visible: root.sky === "fog"
                anchors.fill: parent
                x: fall.drift * 3 - 1.5
                ShapePath {
                    strokeColor: "#c3cfdc"
                    strokeWidth: 3.8
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathSvg {
                        path: "M12 51H40M24 58H52"
                    }
                }
            }
        }
    }
}
