import QtQuick

// Laptop illustration from the lock screen settings (Figma "Group 2106667413"), drawn at its
// 318x207 base size and scaled with `s`. The screen shows the lock screen widgets.
Item {
    id: root
    property real s: 1
    property bool movedClock: false     // second drawing: clock dragged to a new place
    property bool widgets: true
    property real lidTop: 5          // corner radii differ in the zoomed drawing
    property real lidBottom: 0
    property real screenRadius: 1
    property alias screen: screenArea

    width: 318 * s
    height: 207 * s

    Item {
        width: 318
        height: 207
        scale: root.s
        transformOrigin: Item.TopLeft

        Rectangle {
            x: 14; width: 289; height: 195
            topLeftRadius: root.lidTop; topRightRadius: root.lidTop
            bottomLeftRadius: root.lidBottom; bottomRightRadius: root.lidBottom
            color: "#D6D6D6"
            border.width: 0.6
            border.color: "#CCCCCC"
        }
        Rectangle {
            x: 15; y: 1; width: 288; height: 195
            topLeftRadius: root.lidTop; topRightRadius: root.lidTop
            bottomLeftRadius: root.lidBottom; bottomRightRadius: root.lidBottom
            color: "#050505"
        }
        Rectangle {
            x: 0; y: 195; width: 318; height: 11
            radius: 1
            color: "#000000"   // the keyboard gradients in Figma are blend layers; the reference renders solid black
        }
        Rectangle { x: 0; y: 206; width: 318; height: 1; radius: 1; color: "#99000000" }
        Rectangle {
            id: screenArea
            x: 18; y: 4; width: 281; height: 189
            radius: root.screenRadius
            clip: true
            gradient: Gradient {
                GradientStop { position: 0; color: "#0084FF" }
                GradientStop { position: 1; color: "#00D9FF" }
            }
            component Widget: Rectangle {
                color: "#C2FFFFFF"
                radius: 10
                border.width: 2.2
                border.color: "#D9FFFFFF"
            }
            Widget { visible: root.widgets; x: 11; y: 10; width: 113; height: 63; opacity: root.movedClock ? 0.46 : 1 }
            Widget { visible: root.widgets && root.movedClock; x: 74; y: 53; width: 113; height: 63 }
            Widget { visible: root.widgets; x: 240; y: 10; width: 30; height: 15 }
            Widget { visible: root.widgets; x: 248; y: 157; width: 23; height: 23; radius: 12 }
            Widget { visible: root.widgets; x: 11; y: 157; width: 23; height: 23; radius: 12 }
        }
    }
}
