pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Calculator body: LCD display + keypad. Static sample; keys only react visually.
Item {
    id: root
    implicitWidth: 280
    implicitHeight: 380

    readonly property var keys: [
        { t: "%", k: "fn" }, { t: "CE", k: "fn" }, { t: "C", k: "fn" }, { t: "⌫", k: "fn" },
        { t: "7", k: "num" }, { t: "8", k: "num" }, { t: "9", k: "num" }, { t: "×", k: "op" },
        { t: "4", k: "num" }, { t: "5", k: "num" }, { t: "6", k: "num" }, { t: "−", k: "op" },
        { t: "1", k: "num" }, { t: "2", k: "num" }, { t: "3", k: "num" }, { t: "+", k: "op" },
        { t: "±", k: "num" }, { t: "0", k: "num" }, { t: ".", k: "num" }, { t: "=", k: "eq" }
    ]

    Rectangle {
        id: display
        x: Theme.space.l
        y: 0
        width: parent.width - 2 * Theme.space.l
        height: 76
        radius: Theme.radius.control
        color: "#C3E39B"
        border.width: 1
        border.color: "#9DBF73"

        Text {
            x: Theme.space.m
            y: Theme.space.s
            text: "67+"
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeM
            font.weight: Font.Medium
            color: "#1E2B12"
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: Theme.space.m
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.space.s
            text: "14,965"
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeXl
            font.weight: Font.DemiBold
            color: "#1E2B12"
        }
    }

    Grid {
        id: pad
        x: Theme.space.l
        y: display.height + Theme.space.l
        width: display.width
        columns: 4
        spacing: Theme.space.s
        readonly property real cell: (width - 3 * spacing) / 4
        Repeater {
            model: root.keys
            Rectangle {
                id: key
                required property var modelData
                width: pad.cell
                height: 48
                radius: Theme.radius.control
                color: modelData.k === "eq" ? Theme.colors.warning
                     : modelData.k === "num" ? "#3A4048" : "#2A2F35"
                opacity: area.pressed ? 0.7 : 1
                scale: area.pressed ? 0.96 : 1
                Behavior on opacity { NumberAnimation { duration: Theme.motion.fast } }
                Behavior on scale { NumberAnimation { duration: Theme.motion.fast; easing.type: Theme.motion.easing } }
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: "white"
                    opacity: area.containsMouse && !area.pressed ? 0.1 : 0
                }
                Text {
                    anchors.centerIn: parent
                    text: key.modelData.t
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.sizeL
                    font.weight: Font.Medium
                    color: "white"
                }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true }
            }
        }
    }
}
