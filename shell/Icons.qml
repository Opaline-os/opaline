pragma Singleton
import QtQuick
import Quickshell

// Line glyphs on a 24×24 grid: `stroke` is drawn as a line, `fill` is filled.
Singleton {
    readonly property var alert: ({
            stroke: "M10.3 4.6a2 2 0 0 1 3.4 0l7.6 13.2a2 2 0 0 1 -1.7 3H4.4a2 2 0 0 1 -1.7 -3zM12 9.5v4.5",
            fill: "M10.9 17.1a1.1 1.1 0 1 0 2.2 0a1.1 1.1 0 1 0 -2.2 0"
        })
    readonly property var wifi: ({
            stroke: "M2.5 9a14 14 0 0 1 19 0M5.5 12.5a9.5 9.5 0 0 1 13 0M8.7 16a5 5 0 0 1 6.6 0",
            fill: "M10.7 19.3a1.3 1.3 0 1 0 2.6 0a1.3 1.3 0 1 0 -2.6 0"
        })
    readonly property var wifiOff: ({
            stroke: "M2.5 9a14 14 0 0 1 19 0M5.5 12.5a9.5 9.5 0 0 1 13 0M8.7 16a5 5 0 0 1 6.6 0M4 4l16 16",
            fill: "M10.7 19.3a1.3 1.3 0 1 0 2.6 0a1.3 1.3 0 1 0 -2.6 0"
        })
    readonly property var ethernet: ({
            stroke: "M5 5h14v9H5zM9 14v3M15 14v3M7 17h10v2H7z"
        })
    readonly property var volume: ({
            stroke: "M4 9h4l5-4v14l-5-4H4zM16.5 8.5a5 5 0 0 1 0 7"
        })
    readonly property var volumeMute: ({
            stroke: "M4 9h4l5-4v14l-5-4H4zM17 9.5l4.5 5M21.5 9.5l-4.5 5"
        })
    readonly property var bluetooth: ({
            stroke: "M7 7l10 10-5 4V3l5 4L7 17"
        })
    readonly property var moon: ({
            stroke: "M20 14.5A8 8 0 0 1 9.5 4a8 8 0 1 0 10.5 10.5z"
        })
    readonly property var arrange: ({
            stroke: "M5.5 4h4a1.5 1.5 0 0 1 1.5 1.5v4a1.5 1.5 0 0 1-1.5 1.5h-4A1.5 1.5 0 0 1 4 9.5v-4A1.5 1.5 0 0 1 5.5 4zM14.5 4h4A1.5 1.5 0 0 1 20 5.5v4a1.5 1.5 0 0 1-1.5 1.5h-4A1.5 1.5 0 0 1 13 9.5v-4A1.5 1.5 0 0 1 14.5 4zM5.5 13h4a1.5 1.5 0 0 1 1.5 1.5v4A1.5 1.5 0 0 1 9.5 20h-4A1.5 1.5 0 0 1 4 18.5v-4A1.5 1.5 0 0 1 5.5 13zM14.5 13h4a1.5 1.5 0 0 1 1.5 1.5v4a1.5 1.5 0 0 1-1.5 1.5h-4a1.5 1.5 0 0 1-1.5-1.5v-4a1.5 1.5 0 0 1 1.5-1.5z"
        })
    readonly property var sun: ({
            stroke: "M12 8.5a3.5 3.5 0 1 1 0 7a3.5 3.5 0 1 1 0-7zM12 3v1.5M12 19.5V21M3 12h1.5M19.5 12H21M5.6 5.6l1.1 1.1M17.3 17.3l1.1 1.1M5.6 18.4l1.1-1.1M17.3 6.7l1.1-1.1"
        })
    readonly property var drop: ({
            stroke: "M12 3.5c3.5 4.2 6 7.6 6 10.5a6 6 0 0 1-12 0c0-2.9 2.5-6.3 6-10.5z"
        })
    readonly property var lock: ({
            stroke: "M7 11h10a2 2 0 0 1 2 2v6a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2v-6a2 2 0 0 1 2-2zM8.5 11V8a3.5 3.5 0 0 1 7 0v3"
        })
    readonly property var logout: ({
            stroke: "M14 4h4a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2h-4M10 16l-4-4 4-4M6 12h10"
        })
    readonly property var power: ({
            stroke: "M12 3.5v8M7.2 6.3a7.5 7.5 0 1 0 9.6 0"
        })
    readonly property var close: ({
            stroke: "M7 7l10 10M17 7L7 17"
        })
    readonly property var search: ({
            stroke: "M11 4.5a6.5 6.5 0 1 1 0 13a6.5 6.5 0 1 1 0-13zM20 20l-4-4"
        })
    readonly property var check: ({
            stroke: "M6 12.5l4 4 8-9"
        })
    readonly property var bell: ({
            stroke: "M6 16V11a6 6 0 0 1 12 0v5l1.5 2h-15zM10 20.5a2 2 0 0 0 4 0"
        })
    readonly property var note: ({
            stroke: "M9 18V6l10-2v12",
            fill: "M4 18a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0-5 0zM14 16a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0-5 0z"
        })
    readonly property var person: ({
            stroke: "M12 12.5a4 4 0 1 0 0-8a4 4 0 1 0 0 8zM4.5 20.5c1.2-3.6 4-5.5 7.5-5.5s6.3 1.9 7.5 5.5"
        })
    readonly property var restart: ({
            stroke: "M19.5 12a7.5 7.5 0 1 1-2.2-5.3M19.5 4v4.5H15"
        })
    readonly property var sleep: ({
            stroke: "M20 14.5A8 8 0 0 1 9.5 4a8 8 0 1 0 10.5 10.5z"
        })
    readonly property var globe: ({
            stroke: "M12 21a9 9 0 1 0 0-18a9 9 0 1 0 0 18zM3 12h18M12 3c2.5 2.6 3.5 5.6 3.5 9s-1 6.4-3.5 9c-2.5-2.6-3.5-5.6-3.5-9s1-6.4 3.5-9z"
        })
    readonly property var laptop: ({
            stroke: "M5 6h14v9H5zM3 18h18"
        })
    readonly property var back: ({
            stroke: "M15 5l-7 7 7 7"
        })
    readonly property var drive: ({
            stroke: "M4 14l2.2-7.4A2 2 0 0 1 8.1 5h7.8a2 2 0 0 1 1.9 1.6L20 14M4 14h16v4a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2v-4zM16.5 17h.01"
        })
    readonly property var usb: ({
            stroke: "M8 9h8v9a3 3 0 0 1-3 3h-2a3 3 0 0 1-3-3V9zM9.5 9V3h5v6M11 5.5h.01M13 5.5h.01"
        })
    readonly property var shield: ({
            stroke: "M12 3l7 3v5.5c0 4.4-3 8-7 9.5-4-1.5-7-5.1-7-9.5V6l7-3zM9 12l2 2 4-4"
        })
    readonly property var chevron: ({
            stroke: "M9 5l7 7-7 7"
        })
    readonly property var clipboard: ({
            stroke: "M9 4h6v3H9zM15 5.5h2a2 2 0 0 1 2 2V19a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V7.5a2 2 0 0 1 2-2h2"
        })
    readonly property var display: ({
            stroke: "M4 5h16v11H4zM9 20h6M12 16v4"
        })
    readonly property var battery: ({
            stroke: "M4 8h14a1 1 0 0 1 1 1v6a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V9a1 1 0 0 1 1-1zM21 11v2M6 11v2"
        })
    readonly property var download: ({
            stroke: "M12 4v11M7 10l5 5 5-5M5 20h14"
        })
    readonly property var people: ({
            stroke: "M9 11a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7zM3 20c0-3.3 2.7-6 6-6s6 2.7 6 6M16 4.5a3.5 3.5 0 0 1 0 6.5M17.5 14.2c2 .8 3.5 2.9 3.5 5.8"
        })
    readonly property var printer: ({
            stroke: "M7 9V4h10v5M7 17H5a2 2 0 0 1-2-2v-4a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2v4a2 2 0 0 1-2 2h-2M7 14h10v6H7z"
        })
    readonly property var keyboard: ({
            stroke: "M3 7h18v10H3zM7 10h.01M10 10h.01M13 10h.01M16 10h.01M8 14h8"
        })
    readonly property var plus: ({
            stroke: "M12 5v14M5 12h14"
        })
    readonly property var trash: ({
            stroke: "M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13"
        })
    readonly property var smile: ({
            stroke: "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM8.5 14.5c.9 1.2 2.1 1.8 3.5 1.8s2.6-.6 3.5-1.8M9 9.5h.01M15 9.5h.01"
        })
    readonly property var bolt: ({
            stroke: "M13 3L5 13.5h6L10 21l8-10.5h-6L13 3z"
        })
    readonly property var leaf: ({
            stroke: "M5 19c0-8 5-14 15-14 0 10-6 15-14 15M5 19l7-7"
        })
    readonly property var cloud: ({
            stroke: "M7 18h10a4 4 0 0 0 .5-7.97A6 6 0 0 0 6.1 11.2A3.5 3.5 0 0 0 7 18z"
        })
    readonly property var rain: ({
            stroke: "M7 14h10a3.5 3.5 0 0 0 .4-6.97A5.5 5.5 0 0 0 6.9 8.2A3 3 0 0 0 7 14zM8.5 17.5l-1 2.5M12.5 17.5l-1 2.5M16.5 17.5l-1 2.5"
        })
    readonly property var snow: ({
            stroke: "M7 14h10a3.5 3.5 0 0 0 .4-6.97A5.5 5.5 0 0 0 6.9 8.2A3 3 0 0 0 7 14z",
            fill: "M7.2 18.5a.9.9 0 1 0 1.8 0a.9.9 0 1 0 -1.8 0M11.1 20.3a.9.9 0 1 0 1.8 0a.9.9 0 1 0 -1.8 0M15 18.5a.9.9 0 1 0 1.8 0a.9.9 0 1 0 -1.8 0"
        })
    readonly property var storm: ({
            stroke: "M7 14h10a3.5 3.5 0 0 0 .4-6.97A5.5 5.5 0 0 0 6.9 8.2A3 3 0 0 0 7 14zM12.8 15.5l-2.3 3.3h3l-2.3 3.2"
        })
    readonly property var fog: ({
            stroke: "M5 7h14M3 11h18M5 15h14M8 19h8"
        })
    // the pointer itself: a soft delta, the same shape as the cursor theme
    readonly property var pointer: ({
            stroke: "M5.5 3.2L18.6 11.3L12.9 12.9L9.9 18.4Z",
            fill: "M5.5 3.2L18.6 11.3L12.9 12.9L9.9 18.4Z"
        })
    readonly property var dock: ({
            stroke: "M4 15.5h16a1.5 1.5 0 0 1 1.5 1.5v1.5a1.5 1.5 0 0 1 -1.5 1.5H4a1.5 1.5 0 0 1 -1.5 -1.5V17A1.5 1.5 0 0 1 4 15.5zM7 6.5h4v4H7zM13 6.5h4v4h-4z"
        })
    readonly property var mouse: ({
            stroke: "M12 3a6 6 0 0 1 6 6v6a6 6 0 0 1 -12 0V9a6 6 0 0 1 6 -6zM12 7v3"
        })
    readonly property var touchpad: ({
            stroke: "M6 5h12a2 2 0 0 1 2 2v10a2 2 0 0 1 -2 2H6a2 2 0 0 1 -2 -2V7a2 2 0 0 1 2 -2zM4 15h16M12 15v4"
        })
    readonly property var clock: ({
            stroke: "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0 -18zM12 7.5V12l3 2"
        })
    readonly property var calendar: ({
            stroke: "M6 5h12a2 2 0 0 1 2 2v11a2 2 0 0 1 -2 2H6a2 2 0 0 1 -2 -2V7a2 2 0 0 1 2 -2zM4 10h16M8 3v4M16 3v4"
        })
    readonly property var palette: ({
            stroke: "M12 3a9 9 0 1 0 0 18c1.2 0 1.8 -.8 1.8 -1.7c0 -1.3 -1.2 -1.6 -1.2 -2.8c0 -1 .8 -1.5 1.8 -1.5H17a4 4 0 0 0 4 -4c0 -4.4 -4 -8 -9 -8z",
            fill: "M6.7 11a1.3 1.3 0 1 0 2.6 0a1.3 1.3 0 1 0 -2.6 0M10.2 7.3a1.3 1.3 0 1 0 2.6 0a1.3 1.3 0 1 0 -2.6 0M14.4 8.6a1.3 1.3 0 1 0 2.6 0a1.3 1.3 0 1 0 -2.6 0"
        })
    readonly property var widgets: ({
            stroke: "M5 4h4a1 1 0 0 1 1 1v4a1 1 0 0 1 -1 1H5a1 1 0 0 1 -1 -1V5a1 1 0 0 1 1 -1zM5 14h4a1 1 0 0 1 1 1v4a1 1 0 0 1 -1 1H5a1 1 0 0 1 -1 -1v-4a1 1 0 0 1 1 -1zM15 14h4a1 1 0 0 1 1 1v4a1 1 0 0 1 -1 1h-4a1 1 0 0 1 -1 -1v-4a1 1 0 0 1 1 -1zM17 3.5l3.5 3.5L17 10.5L13.5 7z"
        })
    readonly property var info: ({
            stroke: "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0 -18zM12 11v5.5",
            fill: "M10.8 7.8a1.2 1.2 0 1 0 2.4 0a1.2 1.2 0 1 0 -2.4 0"
        })
    readonly property var sliders: ({
            stroke: "M4 7h9M17 7h3M4 17h3M11 17h9M15 5v4M9 15v4"
        })
    readonly property var image: ({
            stroke: "M6 5h12a2 2 0 0 1 2 2v10a2 2 0 0 1 -2 2H6a2 2 0 0 1 -2 -2V7a2 2 0 0 1 2 -2zM4.5 16.5l4.5 -4.5l4 4l2 -2l4.5 4.5",
            fill: "M14.5 9a1.5 1.5 0 1 0 3 0a1.5 1.5 0 1 0 -3 0"
        })
    readonly property var pencil: ({
            stroke: "M4 20h4L19 9l-4 -4L4 16zM13.5 6.5l4 4"
        })
    readonly property var gear: ({
            stroke: "M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0 -6zM12 2.5v3M12 18.5v3M2.5 12h3M18.5 12h3M5.3 5.3l2.1 2.1M16.6 16.6l2.1 2.1M5.3 18.7l2.1 -2.1M16.6 7.4l2.1 -2.1"
        })
    readonly property var pin: ({
            stroke: "M12 21s-6.5-5.6-6.5-11a6.5 6.5 0 0 1 13 0c0 5.4-6.5 11-6.5 11z",
            fill: "M10 10a2 2 0 1 0 4 0a2 2 0 1 0 -4 0"
        })
    readonly property var arrowUp: ({
            stroke: "M12 20V5M6 11l6-6 6 6"
        })
    readonly property var play: ({
            fill: "M8 5.6v12.8a1.1 1.1 0 0 0 1.7 .93l10-6.4a1.1 1.1 0 0 0 0-1.86l-10-6.4A1.1 1.1 0 0 0 8 5.6z"
        })
    readonly property var pause: ({
            fill: "M7.5 5h2.6a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H7.5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1zM13.9 5h2.6a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1h-2.6a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1z"
        })
    readonly property var next: ({
            fill: "M5.5 6.4v11.2a.9.9 0 0 0 1.4.74l8.1-5.6a.9.9 0 0 0 0-1.48L6.9 5.66a.9.9 0 0 0-1.4.74zM16.5 5.5h1.4a.6.6 0 0 1 .6.6v11.8a.6.6 0 0 1-.6.6h-1.4a.6.6 0 0 1-.6-.6V6.1a.6.6 0 0 1 .6-.6z"
        })
    readonly property var prev: ({
            fill: "M18.5 6.4v11.2a.9.9 0 0 1-1.4.74l-8.1-5.6a.9.9 0 0 1 0-1.48l8.1-5.6a.9.9 0 0 1 1.4.74zM7.5 5.5H6.1a.6.6 0 0 0-.6.6v11.8a.6.6 0 0 0 .6.6h1.4a.6.6 0 0 0 .6-.6V6.1a.6.6 0 0 0-.6-.6z"
        })
    readonly property var shuffle: ({
            stroke: "M3 7h3c2 0 3.1.9 4.2 2.6l3.6 4.8c1.1 1.7 2.2 2.6 4.2 2.6h3M3 17h3c1.5 0 2.5-.5 3.4-1.5M14.6 8.5c.9-1 1.9-1.5 3.4-1.5h3M18.5 4.5L21 7l-2.5 2.5M18.5 14.5L21 17l-2.5 2.5"
        })
    readonly property var repeat: ({
            stroke: "M4 11.5V10a3 3 0 0 1 3-3h13M17 4l3 3-3 3M20 12.5V14a3 3 0 0 1-3 3H4M7 20l-3-3 3-3"
        })
    readonly property var repeatOne: ({
            stroke: "M4 11.5V10a3 3 0 0 1 3-3h13M17 4l3 3-3 3M20 12.5V14a3 3 0 0 1-3 3H4M7 20l-3-3 3-3M11.2 10.6l1.3-.9v4.6"
        })
    readonly property var albums: ({
            stroke: "M5 4h5a1 1 0 0 1 1 1v5a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1zM14 4h5a1 1 0 0 1 1 1v5a1 1 0 0 1-1 1h-5a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1zM5 13h5a1 1 0 0 1 1 1v5a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1v-5a1 1 0 0 1 1-1zM14 13h5a1 1 0 0 1 1 1v5a1 1 0 0 1-1 1h-5a1 1 0 0 1-1-1v-5a1 1 0 0 1 1-1z"
        })
    readonly property var songs: ({
            stroke: "M9 6h11M9 12h11M9 18h11",
            fill: "M3.6 6a1.2 1.2 0 1 0 2.4 0a1.2 1.2 0 1 0 -2.4 0M3.6 12a1.2 1.2 0 1 0 2.4 0a1.2 1.2 0 1 0 -2.4 0M3.6 18a1.2 1.2 0 1 0 2.4 0a1.2 1.2 0 1 0 -2.4 0"
        })
    readonly property var folder: ({
            stroke: "M3.5 7.5a2 2 0 0 1 2-2h3.8l2 2h7.2a2 2 0 0 1 2 2v7.5a2 2 0 0 1-2 2h-13a2 2 0 0 1-2-2z"
        })
}
