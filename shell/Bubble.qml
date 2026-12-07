pragma Singleton
import QtQuick
import Quickshell

// The shape math behind the settings bubble.
//
// Early in the pull the outline is an ellipse centred just past the screen
// edge, so you see a round bulge. As it grows it morphs, point by point, into
// the panel's rounded rectangle. A few soft ripples ride along mid-morph so it
// reads as liquid, not as a box sliding in.
Singleton {
    id: root

    readonly property int points: 140

    function smooth(edge0, edge1, x) {
        const t = Math.max(0, Math.min(1, (x - edge0) / (edge1 - edge0)));
        return t * t * (3 - 2 * t);
    }

    // A point at fraction s (0..1) around a rounded rectangle, starting at the
    // middle of the left edge and going clockwise, so it lines up with the ellipse.
    function roundedRectPoint(x0, y0, x1, y1, r, s) {
        const w = x1 - x0, h = y1 - y0;
        const sw = Math.max(0, w - 2 * r), sh = Math.max(0, h - 2 * r);
        const arc = Math.PI * r / 2;
        const segs = [
            [0, x0, y0 + h / 2, x0, y0 + r, sh / 2],
            [1, x0 + r, y0 + r, Math.PI, 1.5 * Math.PI, arc],
            [0, x0 + r, y0, x1 - r, y0, sw],
            [1, x1 - r, y0 + r, 1.5 * Math.PI, 2 * Math.PI, arc],
            [0, x1, y0 + r, x1, y1 - r, sh],
            [1, x1 - r, y1 - r, 0, 0.5 * Math.PI, arc],
            [0, x1 - r, y1, x0 + r, y1, sw],
            [1, x0 + r, y1 - r, 0.5 * Math.PI, Math.PI, arc],
            [0, x0, y1 - r, x0, y0 + h / 2, sh / 2]
        ];
        const total = 2 * sw + 2 * sh + 4 * arc;
        let d = s * total;
        for (let i = 0; i < segs.length; i++) {
            const g = segs[i];
            const len = g[5];
            if (d <= len || i === segs.length - 1) {
                const f = len > 0 ? Math.min(1, d / len) : 0;
                if (g[0] === 0)
                    return Qt.point(g[1] + (g[3] - g[1]) * f, g[2] + (g[4] - g[2]) * f);
                const a = g[3] + (g[4] - g[3]) * f;
                return Qt.point(g[1] + r * Math.cos(a), g[2] + r * Math.sin(a));
            }
            d -= len;
        }
        return Qt.point(x0, y0);
    }

    function outline(W, H, x0, y0, x1, y1, radius, progress, pullY) {
        const p = Math.max(0, progress);
        const reachP = Math.min(p, 1);
        const t = smooth(0.1, 0.92, reachP);
        const over = Math.max(0, p - 1);
        const w = x1 - x0;

        // the bulge
        const rx = reachP * w * 0.95 + 4;
        const ry = Math.min((y1 - y0) / 2, rx * 1.05 + 36);
        const cx = W + 4;
        const cy = Math.max(y0 + ry, Math.min(y1 - ry, pullY));

        // the panel, stretched a little to the left while over-pulled
        const px0 = x0 - over * w * 0.6;

        const mx = cx + ((px0 + x1) / 2 - cx) * t;
        const my = cy + ((y0 + y1) / 2 - cy) * t;
        const ripple = t * (1 - t) * 22;

        const out = [];
        for (let i = 0; i <= root.points; i++) {
            const s = i / root.points;
            const a = Math.PI + s * 2 * Math.PI;
            const ex = cx + rx * Math.cos(a);
            const ey = cy + ry * Math.sin(a);
            const rp = roundedRectPoint(px0, y0, x1, y1, radius, s);
            let x = ex + (rp.x - ex) * t;
            let y = ey + (rp.y - ey) * t;
            if (ripple > 0.01) {
                const dx = x - mx, dy = y - my;
                const len = Math.max(1, Math.sqrt(dx * dx + dy * dy));
                const k = ripple * Math.sin(a * 3 + p * 8);
                x += dx / len * k;
                y += dy / len * k;
            }
            out.push(Qt.point(x, y));
        }
        return out;
    }

    function bounds(pts) {
        let minX = 1e9, minY = 1e9, maxX = -1e9, maxY = -1e9;
        for (const q of pts) {
            minX = Math.min(minX, q.x);
            minY = Math.min(minY, q.y);
            maxX = Math.max(maxX, q.x);
            maxY = Math.max(maxY, q.y);
        }
        return Qt.rect(minX, minY, Math.max(0, maxX - minX), Math.max(0, maxY - minY));
    }
}
