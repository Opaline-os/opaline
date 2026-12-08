pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Warms the screen up in the evening. Changes fade in over a few seconds
// instead of snapping.
//
// On real hardware hyprsunset does it with the graphics card's own colour
// correction, which costs nothing. Virtual graphics cards (UTM, QEMU) don't
// have that, so hyprsunset's change goes nowhere; there Opaline tints the
// screen itself with a tiny shader instead.
Singleton {
    id: root

    readonly property bool useShader: Quickshell.env("OPALINE_VM") === "1"
    readonly property string shaderDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/opaline"
    // the shader is only reloaded when its path changes, so take turns between two
    property bool flip: false

    readonly property int neutral: 6500
    readonly property bool evening: {
        const h = clock.hours;
        return h >= 21 || h < 7;
    }
    readonly property int target: Prefs.nightLight === "always" || (Prefs.nightLight === "evening" && evening) ? Prefs.nightWarmth : neutral
    readonly property bool active: target !== neutral
    property int current: neutral

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    onTargetChanged: fade.start()
    Component.onCompleted: if (!Prefs.greeter) fade.start()

    Timer {
        id: fade
        interval: 120
        repeat: true
        onTriggered: {
            const step = 90;
            const diff = root.target - root.current;
            root.current = Math.abs(diff) <= step ? root.target : root.current + Math.sign(diff) * step;
            root.push();
            if (root.current === root.target)
                stop();
        }
    }

    function push() {
        if (useShader)
            pushShader();
        else if (current >= neutral)
            Quickshell.execDetached(["hyprctl", "hyprsunset", "identity"]);
        else
            Quickshell.execDetached(["hyprctl", "hyprsunset", "temperature", String(current)]);
    }

    // a colour temperature as red, green and blue strengths from 0 to 1
    // (Tanner Helland's fit of the black-body curve, the same one hyprsunset uses)
    function rgbFor(kelvin) {
        const t = kelvin / 100;
        const r = t <= 66 ? 255 : 329.698727446 * Math.pow(t - 60, -0.1332047592);
        const g = t <= 66 ? 99.4708025861 * Math.log(t) - 161.1195681661 : 288.1221695283 * Math.pow(t - 60, -0.0755148492);
        const b = t >= 66 ? 255 : t <= 19 ? 0 : 138.5177312231 * Math.log(t - 10) - 305.0447927307;
        return [r, g, b].map(v => Math.max(0, Math.min(255, v)) / 255);
    }
    function pushShader() {
        // night-current names the shader in use, so a config reload can put it back
        if (current >= neutral) {
            Quickshell.execDetached(["sh", "-c", ': > "$1/night-current"; hyprctl eval "hl.config({ decoration = { screen_shader = \\"\\" } })"', "night", shaderDir]);
            return;
        }
        const c = rgbFor(current);
        const shader = "#version 300 es\nprecision highp float;\nin vec2 v_texcoord;\nuniform sampler2D tex;\nout vec4 fragColor;\n" + "void main() {\n    vec4 c = texture(tex, v_texcoord);\n    fragColor = vec4(c.rgb * vec3(" + c.map(v => v.toFixed(4)).join(", ") + "), c.a);\n}\n";
        flip = !flip;
        const path = shaderDir + "/night-" + (flip ? "a" : "b") + ".frag";
        // the shader travels as an argument, never as part of the command
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf "%s" "$2" > "$1" && printf "%s" "$1" > "$(dirname "$1")/night-current" && hyprctl eval "hl.config({ decoration = { screen_shader = \\"$1\\" } })"', "night", path, shader]);
    }
}
