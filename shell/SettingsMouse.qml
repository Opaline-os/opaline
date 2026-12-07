import QtQuick

// How the pointer moves and how scrolling feels, for mice and touchpads.
SettingsPage {
    id: page
    title: "Mouse and touchpad"

    // the slider moves freely; the setting (and the compositor reload) waits for you to let go
    property real dragged: (Prefs.pointerSpeed + 1) / 2
    readonly property real shownSpeed: dragged * 2 - 1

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
    Segmented {
        width: page.bodyWidth
        options: [[24, "Regular"], [32, "Large"], [48, "Larger"], [64, "Huge"]].map(o => ({
                    value: o[0],
                    label: o[1]
                }))
        current: Prefs.cursorSize
        onPicked: value => Prefs.cursorSize = value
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
