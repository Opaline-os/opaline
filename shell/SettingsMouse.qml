import QtQuick

// How the pointer moves and how scrolling feels, for mice and touchpads.
SettingsPage {
    id: page
    title: "Mouse and touchpad"

    // the slider moves freely; the setting (and the compositor reload) waits for you to let go
    property real dragged: (Prefs.pointerSpeed + 1) / 2
    readonly property real shownSpeed: dragged * 2 - 1
    // same for the pointer size: the preview follows the slider, the real pointer waits
    property int draggedCursor: Prefs.cursorSize
    readonly property string cursorWord: draggedCursor < 22 ? "Small" : draggedCursor < 30 ? "Regular" : draggedCursor < 44 ? "Large" : draggedCursor < 68 ? "Larger" : "Huge"

    SettingsLabel {
        text: "Pointer"
    }
    SettingSlider {
        width: page.bodyWidth
        icon: Icons.mouse
        value: page.dragged
        note: Math.abs(page.shownSpeed) < 0.08 ? "Normal speed" : page.shownSpeed < 0 ? (page.shownSpeed < -0.6 ? "Very slow" : "Slower") : (page.shownSpeed > 0.6 ? "Very fast" : "Faster")
        onMoved: v => page.dragged = v
        // snap to normal when you land close to it
        onReleased: {
            const speed = Math.abs(page.shownSpeed) < 0.08 ? 0 : Math.round(page.shownSpeed * 100) / 100;
            Prefs.pointerSpeed = speed;
            page.dragged = (speed + 1) / 2;
        }
        onIconClicked: {
            Prefs.pointerSpeed = 0;
            page.dragged = 0.5;
        }
    }
    SettingsToggle {
        icon: Icons.bolt
        label: "Speed up quick movements"
        detail: Prefs.pointerAccel ? "Flick the mouse to cross the screen" : "The pointer moves exactly as far as your hand"
        checked: Prefs.pointerAccel
        onToggled: Prefs.pointerAccel = !Prefs.pointerAccel
    }
    SettingsToggle {
        icon: Icons.arrange
        label: "Left-handed"
        detail: "Swaps the left and right buttons"
        checked: Prefs.leftHanded
        onToggled: Prefs.leftHanded = !Prefs.leftHanded
    }
    Text {
        text: "Pointer size"
        color: Theme.ink
        font.family: Theme.font
        font.pixelSize: 13
        font.weight: Font.Bold
    }
    SettingSlider {
        width: page.bodyWidth
        icon: Icons.pointer
        // 16 to 96, in steps of 4 (the sizes the pointer is drawn at)
        value: (page.draggedCursor - 16) / 80
        note: page.cursorWord + " · " + page.draggedCursor
        onMoved: v => page.draggedCursor = 16 + Math.round(v * 20) * 4
        onReleased: Prefs.cursorSize = page.draggedCursor
        onIconClicked: {
            page.draggedCursor = 24;
            Prefs.cursorSize = 24;
        }
    }
    // a pointer at the size you're about to get, before you let go
    Rectangle {
        width: page.bodyWidth
        height: 132
        radius: 16
        color: Theme.surface(0.55)
        border.color: Theme.edge(0.9)
        clip: true

        Item {
            id: preview
            // the theme draws a "24" pointer 32 px tall
            readonly property real px: page.draggedCursor * 4 / 3
            x: 28
            anchors.verticalCenter: parent.verticalCenter
            width: px
            height: px
            Behavior on width {
                SpringAnimation {
                    spring: 6
                    damping: 0.45
                }
            }
            Glyph {
                icon: Icons.pointer
                size: preview.width
                color: "white"
                weight: 5
            }
            Glyph {
                icon: Icons.pointer
                size: preview.width
                color: Theme.dark ? "#e8edf3" : "#16202b"
                weight: 2
            }
        }
        Text {
            x: 180
            width: parent.width - x - 20
            anchors.verticalCenter: parent.verticalCenter
            wrapMode: Text.Wrap
            text: page.draggedCursor <= 16 ? "Tiny. For people with very good eyes." : page.draggedCursor < 24 ? "A little smaller than usual." : page.draggedCursor === 24 ? "The usual size." : page.draggedCursor < 44 ? "Bigger, and easier to find." : page.draggedCursor < 72 ? "Hard to lose." : "You will never lose this one again."
            color: Theme.ink2
            font.family: Theme.font
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
    }

    SettingsLabel {
        text: "Scrolling"
    }
    SettingsToggle {
        icon: Icons.drop
        label: "Smooth scrolling"
        detail: Prefs.smoothScroll ? "Pages glide to a stop" : "Pages move one notch at a time"
        checked: Prefs.smoothScroll
        onToggled: Prefs.smoothScroll = !Prefs.smoothScroll
    }
    SettingsToggle {
        icon: Icons.mouse
        label: "Natural scrolling with a mouse"
        detail: Prefs.mouseNaturalScroll ? "Content follows your finger on the wheel" : "Wheel down moves the page down"
        checked: Prefs.mouseNaturalScroll
        onToggled: Prefs.mouseNaturalScroll = !Prefs.mouseNaturalScroll
    }
    Text {
        text: "Scroll speed"
        color: Theme.ink
        font.family: Theme.font
        font.pixelSize: 13
        font.weight: Font.Bold
    }
    Segmented {
        width: page.bodyWidth
        options: [[0.5, "Slow"], [1, "Normal"], [1.6, "Fast"], [2.5, "Zoom"]].map(o => ({
                    value: o[0],
                    label: o[1]
                }))
        current: Prefs.scrollSpeed
        onPicked: value => Prefs.scrollSpeed = value
    }

    // somewhere to feel the difference without leaving the page
    Rectangle {
        width: page.bodyWidth
        height: 96
        radius: 14
        color: Theme.surface(0.5)
        border.color: Theme.edge(0.9)
        clip: true

        ListView {
            id: tryIt
            anchors.fill: parent
            anchors.margins: 6
            model: 40
            boundsBehavior: Flickable.StopAtBounds
            // our own lists follow the same switch: notches step, smooth glides
            flickDeceleration: Prefs.smoothScroll ? 1500 : 100000
            delegate: Text {
                required property int index
                width: tryIt.width
                height: 28
                leftPadding: 10
                verticalAlignment: Text.AlignVCenter
                text: index === 0 ? "Scroll in here to try it out" : ["Line", index + 1, "of 40"].join(" ") + (index === 39 ? ". You made it." : "")
                color: index === 0 ? Theme.ink : Theme.ink2
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: index === 0 ? Font.Bold : Font.Medium
            }
        }
    }

    SettingsLabel {
        text: "Touchpad"
    }
    SettingsToggle {
        icon: Icons.touchpad
        label: "Tap to click"
        detail: "A light tap counts as a click"
        checked: Prefs.tapToClick
        onToggled: Prefs.tapToClick = !Prefs.tapToClick
    }
    SettingsToggle {
        icon: Icons.touchpad
        label: "Natural scrolling"
        detail: "Content moves the way your fingers do"
        checked: Prefs.touchpadNaturalScroll
        onToggled: Prefs.touchpadNaturalScroll = !Prefs.touchpadNaturalScroll
    }
    SettingsToggle {
        icon: Icons.keyboard
        label: "Ignore the touchpad while typing"
        detail: "So a stray palm doesn't move the cursor mid-sentence"
        checked: Prefs.ignoreTouchpadWhileTyping
        onToggled: Prefs.ignoreTouchpadWhileTyping = !Prefs.ignoreTouchpadWhileTyping
    }
    Text {
        width: page.bodyWidth
        wrapMode: Text.Wrap
        text: "Smooth scrolling applies everywhere at once. Firefox picks it up the next time it opens."
        color: Theme.ink3
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Medium
    }
}
