import QtQuick

// The rain and snow in the Weather app. Two of these run: one behind the
// cards (`front: false`, a fine faint curtain) and one in front, where every
// drop knows where the ledges are (WeatherLedge) and splashes when it hits
// one, and snowflakes settle and pile up.
//
// It's a small simulation stepped once a frame, not canned animations, so
// drops hit cards and icons where they actually are, scrolling included.
Item {
    id: fx

    property bool running: false
    property bool front: true

    readonly property string sky: WeatherScene.sky
    readonly property bool rain: WeatherScene.raining
    readonly property bool snow: WeatherScene.snowing
    readonly property bool storm: sky === "storm"
    readonly property bool drizzle: sky === "drizzle"
    // software rendering gets a lighter shower
    readonly property real thin: Theme.lite ? 0.55 : 1

    readonly property int dropTarget: !rain ? 0 : Math.round((drizzle ? 34 : storm ? 92 : 66) * thin * (front ? 1 : 1.3))
    readonly property int flakeTarget: !snow ? 0 : Math.round(70 * thin * (front ? 1 : 1.2))
    // drops lean with the wind: sideways speed per unit of falling speed
    readonly property real wind: storm ? -0.3 : drizzle ? -0.06 : -0.14
    readonly property real gravity: 1500

    readonly property int maxDrops: 130
    readonly property int maxFlakes: 100
    readonly property int maxSplashes: 36

    property var drops: []
    property var flakes: []
    property int nextSplash: 0

    function rand(a, b) {
        return a + Math.random() * (b - a);
    }

    // where every visible ledge is this frame, in our coordinates
    function surfaces() {
        const out = [];
        for (const l of WeatherScene.ledges) {
            if (!l.visible || l.width <= 1)
                continue;
            const p = l.mapToItem(fx, 0, 0);
            let x1 = p.x, x2 = p.x + l.width;
            if (l.viewport) {
                const v = l.viewport.mapToItem(fx, 0, 0);
                if (p.y < v.y - 2 || p.y > v.y + l.viewport.height)
                    continue;
                x1 = Math.max(x1, v.x);
                x2 = Math.min(x2, v.x + l.viewport.width);
            }
            if (x2 - x1 < 2 || p.y < 0 || p.y > fx.height)
                continue;
            out.push({
                ledge: l,
                x0: p.x,
                x1: x1,
                x2: x2,
                y: p.y
            });
        }
        return out;
    }

    // --- rain

    function newDrop(d, anywhere) {
        const speed = drizzle ? rand(520, 640) : storm ? rand(1150, 1450) : rand(900, 1150);
        d.vy = speed * (front ? 1 : 0.8);
        d.vx = d.vy * fx.wind * rand(0.9, 1.1);
        // start far enough right that the slant still covers the left edge
        d.x = rand(0, fx.width + fx.height * -fx.wind);
        d.y = anywhere ? rand(-fx.height * 0.3, fx.height) : rand(-90, -10);
        d.alive = true;
    }

    function stepRain(dt, surf) {
        let alive = 0;
        for (let i = 0; i < drops.length; i++) {
            const d = drops[i];
            const item = dropItems.itemAt(i);
            if (!item)
                continue;
            if (!d.alive) {
                // fill up to the target a couple at a time, so rain eases in
                if (alive < dropTarget && Math.random() < 0.35) {
                    newDrop(d, false);
                } else {
                    item.visible = false;
                    continue;
                }
            }
            alive++;
            const ny = d.y + d.vy * dt;
            const nx = d.x + d.vx * dt;
            let hit = null;
            if (front) {
                for (const s of surf) {
                    if (nx < s.x1 || nx > s.x2)
                        continue;
                    const ty = s.y + s.ledge.baseAt(nx - s.x0);
                    if (isNaN(ty) || !(d.y < ty && ny >= ty))
                        continue;
                    const xs = d.x + (nx - d.x) * (ty - d.y) / (ny - d.y);
                    if ((!hit || ty < hit.y) && Math.random() < s.ledge.catchChance)
                        hit = { x: xs, y: ty };
                }
            }
            if (hit) {
                splash(hit.x, hit.y, drizzle ? 0.6 : storm ? 1.15 : 1);
            } else if (ny > fx.height) {
                if (front && Math.random() < 0.5)
                    splash(nx, fx.height - 2, 0.7);
            } else {
                d.x = nx;
                d.y = ny;
                item.x = nx;
                item.y = ny - item.height;
                item.visible = true;
                continue;
            }
            // landed: back to the top, or rest if the rain is easing off
            alive--;
            if (alive < dropTarget) {
                newDrop(d, false);
                alive++;
            } else {
                d.alive = false;
            }
            item.visible = false;
        }
    }

    function splash(x, y, size) {
        const s = splashItems.itemAt(nextSplash);
        nextSplash = (nextSplash + 1) % maxSplashes;
        if (s)
            s.start(x, y, size);
    }

    // --- snow

    function newFlake(f, anywhere) {
        f.size = rand(2.2, front ? 5.6 : 3.4);
        // bigger flakes are nearer, so they fall faster
        f.vy = (22 + f.size * 11) * (front ? 1 : 0.75) * rand(0.85, 1.15);
        f.amp = rand(6, 20);
        f.freq = rand(0.5, 1.3);
        f.phase = rand(0, Math.PI * 2);
        f.x = rand(-20, fx.width + 20);
        f.y = anywhere ? rand(-fx.height * 0.2, fx.height) : rand(-40, -8);
        f.landed = null;
        f.alive = true;
    }

    function stepSnow(dt, surf) {
        let alive = 0;
        for (let i = 0; i < flakes.length; i++) {
            const f = flakes[i];
            const item = flakeItems.itemAt(i);
            if (!item)
                continue;
            if (!f.alive) {
                if (alive < flakeTarget && Math.random() < 0.2) {
                    newFlake(f, false);
                } else {
                    item.visible = false;
                    continue;
                }
            }
            alive++;
            item.width = f.size;

            if (f.landed) {
                // sitting on a ledge (which may scroll), fading into the pile
                const l = f.landed.ledge;
                f.landed.t += dt;
                if (!l || !l.visible || f.landed.t > 2.4) {
                    alive--;
                    if (alive < flakeTarget) {
                        newFlake(f, false);
                        alive++;
                    } else {
                        f.alive = false;
                        item.visible = false;
                    }
                    continue;
                }
                const base = l.baseAt(f.landed.lx);
                const p = l.mapToItem(fx, f.landed.lx, (isNaN(base) ? 0 : base) - l.snowAt(f.landed.lx));
                item.x = p.x - f.size / 2;
                item.y = p.y - f.size * 0.8;
                item.opacity = 0.95 * (1 - f.landed.t / 2.4);
                continue;
            }

            f.phase += f.freq * dt;
            const dx = f.amp * Math.sin(f.phase);
            const ny = f.y + f.vy * dt;
            const px = f.x + dx;
            let hit = null;
            if (front) {
                for (const s of surf) {
                    if (px < s.x1 || px > s.x2)
                        continue;
                    const lx = px - s.x0;
                    const top = s.y + s.ledge.baseAt(lx) - s.ledge.snowAt(lx);
                    if (isNaN(top))
                        continue;
                    if (f.y < top && ny >= top && (!hit || top < hit.top) && Math.random() < Math.min(0.95, s.ledge.catchChance * 1.25))
                        hit = { ledge: s.ledge, lx: lx, top: top };
                }
            }
            if (hit) {
                hit.ledge.land(f.size / 4);
                f.landed = { ledge: hit.ledge, lx: hit.lx, t: 0 };
                continue;
            }
            if (ny > fx.height + 10) {
                newFlake(f, false);
                continue;
            }
            f.y = ny;
            item.x = px - f.size / 2;
            item.y = ny - f.size / 2;
            item.opacity = front ? 0.95 : 0.55;
            item.visible = true;
        }
    }

    function reset() {
        drops = [];
        for (let i = 0; i < maxDrops; i++) {
            const d = { alive: false };
            if (i < dropTarget)
                newDrop(d, true);
            drops.push(d);
        }
        flakes = [];
        for (let i = 0; i < maxFlakes; i++) {
            const f = { alive: false, size: 3 };
            if (i < flakeTarget)
                newFlake(f, true);
            flakes.push(f);
        }
    }

    Component.onCompleted: reset()
    onRunningChanged: if (running)
        reset()
    onWidthChanged: if (running && width > 0 && drops.length === 0)
        reset()

    FrameAnimation {
        running: fx.running && fx.width > 0
        onTriggered: {
            // a hiccup shouldn't teleport drops through cards
            const dt = Math.min(frameTime, 1 / 30);
            const surf = fx.front && (fx.dropTarget > 0 || fx.flakeTarget > 0 || fx.drops.some(d => d.alive) || fx.flakes.some(f => f.alive)) ? fx.surfaces() : [];
            fx.stepRain(dt, surf);
            fx.stepSnow(dt, surf);
        }
    }

    Repeater {
        id: dropItems
        model: fx.maxDrops
        delegate: Rectangle {
            visible: false
            width: fx.front ? (fx.storm ? 1.8 : 1.5) : 1
            height: fx.drizzle ? 9 : fx.front ? 22 : 15
            radius: width / 2
            antialiasing: true
            transformOrigin: Item.Bottom
            rotation: -Math.atan(fx.wind) * 180 / Math.PI
            opacity: fx.front ? 0.75 : 0.32
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: Qt.rgba(1, 1, 1, 0)
                }
                GradientStop {
                    position: 1
                    color: Qt.rgba(0.92, 0.96, 1, 1)
                }
            }
        }
    }

    Repeater {
        id: flakeItems
        model: fx.maxFlakes
        delegate: Rectangle {
            visible: false
            width: 3
            height: width
            radius: width / 2
            color: "#ffffff"
            // flakes would vanish against a pale sky without a hint of edge
            border.width: WeatherScene.bright ? 0.6 : 0
            border.color: Qt.rgba(0.55, 0.64, 0.75, 0.55)
            antialiasing: true
        }
    }

    Repeater {
        id: splashItems
        model: fx.front ? fx.maxSplashes : 0
        delegate: Item {
            id: sp
            property real t: 1
            property real life: 0.42
            property real size: 1
            // where each droplet is thrown: sideways and up, in px/s
            property var kicks: []
            readonly property real k: t / life

            function start(px, py, s) {
                x = px;
                y = py;
                size = s;
                life = 0.32 + s * 0.12;
                const n = 5;
                const out = [];
                for (let i = 0; i < n; i++) {
                    const side = (i / (n - 1)) * 2 - 1;
                    out.push({
                        vx: (side * 95 + fx.rand(-25, 25)) * s + fx.wind * 120,
                        vy: fx.rand(90, 190) * s * (1 - Math.abs(side) * 0.35)
                    });
                }
                kicks = out;
                t = 0;
                run.restart();
            }

            visible: t < life
            NumberAnimation on t {
                id: run
                running: false
                from: 0
                to: sp.life
                duration: sp.life * 1000
            }

            // the flat ring where it hit
            Rectangle {
                readonly property real w: (5 + sp.k * 22) * sp.size
                x: -w / 2
                y: -height / 2
                width: w
                height: Math.max(2, w * 0.32)
                radius: height / 2
                color: Qt.rgba(1, 1, 1, 0.07)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.45)
                opacity: (1 - sp.k) * (1 - sp.k)
                antialiasing: true
            }
            // the moment of impact
            Rectangle {
                readonly property real r: 3.2 * sp.size * Math.max(0, 1 - sp.k * 4)
                x: -r
                y: -r
                width: r * 2
                height: r * 2
                radius: r
                color: Qt.rgba(1, 1, 1, 0.85)
                antialiasing: true
            }
            // the crown of droplets thrown up, falling back on real arcs
            Repeater {
                model: sp.kicks.length
                delegate: Rectangle {
                    required property int index
                    readonly property var kick: sp.kicks[index]
                    readonly property real s: (index % 2 ? 2 : 2.6) * Math.sqrt(sp.size)
                    x: kick.vx * sp.t - s / 2
                    y: -kick.vy * sp.t + 0.5 * fx.gravity * sp.t * sp.t - s
                    width: s
                    height: s
                    radius: s / 2
                    color: "#f2f8ff"
                    opacity: 0.9 * (1 - sp.k * sp.k)
                    visible: y < 1
                    antialiasing: true
                }
            }
        }
    }
}
