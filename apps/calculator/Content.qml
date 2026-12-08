pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Calculator body (Figma 1173:4533): LCD display + 4x5 keypad. Static sample; keys only react visually.
// Sized 366x488 (display 138 + gap 8 + keypad 342); the window frame supplies the surrounding padding.
Item {
    id: root
    implicitWidth: 366
    implicitHeight: 488

    readonly property FontLoader _jersey: FontLoader { source: Qt.resolvedUrl("Jersey10-Regular.ttf") }
    readonly property string lcdFamily: _jersey.status === FontLoader.Ready ? _jersey.name : "Jersey 10"

    // t = text label, i = icon (UI icon name or icons/<file>), s = icon box size
    readonly property var keys: [
        { i: "fluent-text-percent-16-filled", s: 32 }, { i: "ce", s: 37 }, { i: "c", s: 20 }, { i: "fluent-backspace-16-filled", s: 36 },
        { t: "7" }, { t: "8" }, { t: "9" }, { i: "fluent-emoji-high-contrast-cross-mark", s: 36 },
        { t: "4" }, { t: "5" }, { t: "6" }, { i: "minus", s: 16 },
        { t: "1" }, { t: "2" }, { t: "3" }, { i: "plus", s: 21 },
        { i: "ic-twotone-plus-minus-alt", s: 36 }, { t: "0" }, { i: "dot", s: 8 }, { i: "equals", s: 19, eq: true }
    ]

    Rectangle {
        id: display
        width: parent.width
        height: 138
        radius: 15
        color: "#B3D8AC"
        Text {
            x: 17
            y: 10
            text: "67+"
            font.family: root.lcdFamily
            font.pixelSize: 43
            color: "#0B2A05"
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 19
            y: 84
            text: "14.965"
            font.family: root.lcdFamily
            font.pixelSize: 43
            color: "#0B2A05"
        }
    }

    Grid {
        id: pad
        y: display.height + 8
        width: parent.width
        columns: 4
        columnSpacing: 7
        rowSpacing: 8
        readonly property real cell: (width - 3 * columnSpacing) / 4
        Repeater {
            model: root.keys
            Rectangle {
                id: key
                required property var modelData
                required property int index
                width: pad.cell
                height: 62
                color: modelData.eq ? "#FF6B00" : "#382F2B"
                topLeftRadius: 15
                topRightRadius: 15
                bottomLeftRadius: index === 16 ? 25 : 15
                bottomRightRadius: index === 19 ? 25 : 15
                scale: area.pressed ? 0.96 : 1
                Behavior on scale { NumberAnimation { duration: Theme.motion.fast; easing.type: Theme.motion.easing } }
                Rectangle {
                    anchors.fill: parent
                    topLeftRadius: parent.topLeftRadius
                    topRightRadius: parent.topRightRadius
                    bottomLeftRadius: parent.bottomLeftRadius
                    bottomRightRadius: parent.bottomRightRadius
                    color: "white"
                    opacity: area.pressed ? 0.18 : area.containsMouse ? 0.08 : 0
                }
                Text {
                    visible: key.modelData.t !== undefined
                    anchors.centerIn: parent
                    text: key.modelData.t ?? ""
                    font.family: Theme.font.family
                    font.pixelSize: 31
                    font.weight: Theme.font.weightStrong
                    color: "white"
                }
                LIcon {
                    visible: key.modelData.i !== undefined
                    anchors.centerIn: parent
                    size: key.modelData.s ?? 22
                    source: {
                        const n = key.modelData.i ?? ""
                        return n.indexOf("-") >= 0 ? Theme.icon(n) : Qt.resolvedUrl("icons/" + n + ".svg")
                    }
                    color: "white"
                }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true }
            }
        }
    }
}
