import QtQuick
import QtQuick.Shapes

// The top edge of something in the Weather app (a card, an icon, the big
// temperature) that rain splashes on and snow piles up on. Put one inside the
// thing, as wide as it; `y` is where its top surface is.
//
// The snow is drawn here, as a lumpy cap that grows with every flake that
// lands and melts away once it stops snowing.
Item {
    id: root

    // how likely a drop or flake that crosses this edge lands on it, rather
    // than falling past in front of it
    property real catchChance: 0.55
    // rounded corners the snow shouldn't hang over
    property real radius: 0
    // something that clips this ledge, like a sideways-scrolling list: no
    // landing on the bits of it you can't see
    property Item viewport: null

    // 0 to 1: how much snow has piled up
    property real depth: 0
    readonly property real maxHeight: Math.min(15, 1.5 + width * 0.065)

    height: 0

    // An optional shape for the surface: a function of x giving how far
    // below `y` the surface is there, or NaN where there's nothing (the
    // curve of a cloud icon). Without one, the ledge is flat.
    property var curve: null
    // change this when the curve's shape changes (an icon's weather, say)
    property var curveKey: null

    // each ledge gets its own lumps, so the snow doesn't look stamped on
    readonly property var lumps: {
        const n = Math.max(3, Math.round(width / 34));
        const out = [];
        for (let i = 0; i < n; i++)
            out.push(0.55 + Math.random() * 0.45);
        return out;
    }
    // where along the ledge there's anything to land on
    readonly property var span: {
        curveKey;
        if (!curve || width <= 0)
            return [0, width];
        let a = NaN, b = NaN;
        for (let x = 0; x <= width; x += 1) {
            if (!isNaN(curve(x))) {
                if (isNaN(a))
                    a = x;
                b = x;
            }
        }
        return isNaN(a) ? [0, 0] : [a, b];
    }

    // how far below `y` the surface is at x (NaN: nothing there)
    function baseAt(x) {
        if (x < 0 || x > width)
            return NaN;
        return curve ? curve(x) : 0;
    }

    // how much snow is sitting at x
    function snowAt(x) {
        const w = span[1] - span[0];
        if (depth <= 0 || w <= 0)
            return 0;
        const t = Math.max(0, Math.min(1, (x - span[0]) / w));
        const lump = lumps[Math.min(lumps.length - 1, Math.floor(t * lumps.length))];
        // thin at the ends, so it sits on things rather than overhanging them
        const ends = Math.min(1, Math.min(t, 1 - t) * (curve ? 4 : 10));
        return depth * maxHeight * lump * ends;
    }

    function land(amount) {
        depth = Math.min(1, depth + amount * 26 / Math.max(40, span[1] - span[0]));
    }

    Component.onCompleted: WeatherScene.add(root)
    Component.onDestruction: WeatherScene.remove(root)

    // melts slowly once the snow stops
    Timer {
        running: root.depth > 0 && !WeatherScene.snowing
        interval: 250
        repeat: true
        onTriggered: root.depth = Math.max(0, root.depth - 0.012)
    }

    Shape {
        visible: root.depth > 0.01
        y: -root.maxHeight
        width: root.width
        height: root.maxHeight + 2
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: Qt.rgba(0.72, 0.82, 0.93, 0.7)
            strokeWidth: 0.8
            joinStyle: ShapePath.RoundJoin
            fillGradient: LinearGradient {
                x1: 0
                y1: 0
                x2: 0
                y2: root.maxHeight * 1.4
                GradientStop {
                    position: 0
                    color: "#ffffff"
                }
                GradientStop {
                    position: 1
                    color: "#e3eef9"
                }
            }
            PathSvg {
                // along the top of the snow, then back along the surface
                path: {
                    root.depth;
                    const h = root.maxHeight, a = root.span[0], b = root.span[1];
                    if (b - a < 2)
                        return "M0 0";
                    const steps = Math.max(8, Math.min(48, Math.round((b - a) / 4)));
                    const xs = [];
                    for (let i = 0; i <= steps; i++)
                        xs.push(a + (b - a) * i / steps);
                    const base = x => {
                        const v = root.baseAt(x);
                        return isNaN(v) ? 0 : v;
                    };
                    let p = "";
                    xs.forEach((x, i) => {
                        p += (i ? "L" : "M") + x.toFixed(1) + " " + (h + base(x) - root.snowAt(x)).toFixed(1);
                    });
                    for (let i = xs.length - 1; i >= 0; i--)
                        p += "L" + xs[i].toFixed(1) + " " + (h + base(xs[i]) + 0.6).toFixed(1);
                    return p + "Z";
                }
            }
        }
    }
}
