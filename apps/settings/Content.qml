pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Appearance page per Figma; other pages are placeholders.
Item {
    id: root
    property string page: "Appearance"
    property bool dark: false
    property int accent: 4
    property int bgPick: 0
    readonly property var accents: ["#FF3B30", "#FF9500", "#FFCC00", "#34C759", "#007FFF", "#AF52DE"]
    readonly property var groups: [
        { name: "Abstraction", colors: [["#BFE0FF", "#3D9BFF"], ["#C8F2E8", "#2EC4A6"], ["#F4D9F5", "#7FB3FF"], ["#F0D5F7", "#8A2BE2"]] },
        { name: "Ethereal", colors: [["#222B38", "#8A97A8"], ["#D8DCE0", "#9AA3AD"], ["#E4E6E8", "#7D858F"], ["#2B2F35", "#6B7380"]] },
        { name: "Weather", colors: [["#8FB3E8", "#18B4FF"], ["#9CB3DD", "#E6B5C4"], ["#173A66", "#2D6CA8"], ["#18A9FF", "#6CD0FF"]] },
        { name: "Ultra Glass", colors: [["#111111", "#555B63"], ["#050B1A", "#1B58D9"], ["#04120C", "#1BB46A"], ["#140803", "#E0651B"], ["#0E0414", "#8A2BE2"]] },
        { name: "Text", colors: [["#0F1317", "#1B232B"], ["#2A0A4A", "#1A0630"], ["#0A5BFF", "#00D4FF"], ["#8A2BE2", "#FF8A3D"]] }
    ]

    component Label: Text {
        font.family: Theme.font.family
        font.pixelSize: Theme.font.sizeS
        color: Theme.colors.textMuted
    }
    component Row1: Rectangle {
        id: r
        property string text
        default property alias extra: slot.data
        width: parent.width
        height: 40
        radius: Theme.radius.control
        color: Theme.colors.surface
        border.width: 1
        border.color: Theme.colors.divider
        Text {
            x: Theme.space.m
            anchors.verticalCenter: parent.verticalCenter
            text: r.text
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeM
            color: Theme.colors.text
        }
        Item { id: slot; anchors.fill: parent }
    }

    // placeholder pages
    Text {
        visible: root.page !== "Appearance"
        anchors.centerIn: parent
        text: root.page + " settings are not available yet"
        font.family: Theme.font.family
        font.pixelSize: Theme.font.sizeM
        color: Theme.colors.textMuted
    }

    Flickable {
        visible: root.page === "Appearance"
        anchors.fill: parent
        anchors.margins: Theme.space.l
        anchors.topMargin: Theme.space.s
        contentHeight: col.height
        clip: true

        Column {
            id: col
            width: parent.width
            spacing: Theme.space.s

            Label { text: "System mode" }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.space.xl
                Repeater {
                    model: ["Light", "Dark"]
                    Column {
                        id: mode
                        required property string modelData
                        required property int index
                        spacing: 4
                        Rectangle {
                            width: 130; height: 80
                            radius: Theme.radius.card
                            color: mode.index === 0 ? "#DCEBFF" : "#0B1426"
                            border.width: 3
                            border.color: (root.dark ? 1 : 0) === mode.index ? Theme.colors.accent : "transparent"
                            Rectangle {
                                anchors.centerIn: parent
                                width: 90; height: 50; radius: 6
                                color: mode.index === 0 ? "#FFFFFF" : "#1B2A44"
                            }
                            MouseArea { anchors.fill: parent; onClicked: root.dark = mode.index === 1 }
                        }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: mode.modelData }
                    }
                }
            }

            Label { text: "Customization" }
            Row1 { text: "Taskbar"; Text { anchors.right: parent.right; anchors.rightMargin: Theme.space.m; anchors.verticalCenter: parent.verticalCenter; text: "›"; font.pixelSize: Theme.font.sizeL; color: Theme.colors.textMuted } }
            Row1 { text: "Lock Screen"; Text { anchors.right: parent.right; anchors.rightMargin: Theme.space.m; anchors.verticalCenter: parent.verticalCenter; text: "›"; font.pixelSize: Theme.font.sizeL; color: Theme.colors.textMuted } }
            Row1 {
                text: "Accent color"
                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.space.m
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.space.s
                    Repeater {
                        model: root.accents
                        Rectangle {
                            id: dot
                            required property string modelData
                            required property int index
                            width: 20; height: 20; radius: 10
                            color: modelData
                            border.width: root.accent === index ? 2 : 0
                            border.color: Theme.colors.surface
                            Rectangle { visible: root.accent === dot.index; anchors.centerIn: parent; width: 6; height: 6; radius: 3; color: Theme.colors.surface }
                            MouseArea { anchors.fill: parent; onClicked: root.accent = dot.index }
                        }
                    }
                }
            }
            Row1 { text: "Additional Settings"; Text { anchors.right: parent.right; anchors.rightMargin: Theme.space.m; anchors.verticalCenter: parent.verticalCenter; text: "›"; font.pixelSize: Theme.font.sizeL; color: Theme.colors.textMuted } }

            Item {
                width: parent.width; height: bgLabel.height
                Label { id: bgLabel; text: "Background" }
                Text { anchors.right: parent.right; text: "+ Add Picture"; font.family: Theme.font.family; font.pixelSize: Theme.font.sizeS; color: Theme.colors.text }
            }
            Rectangle {
                width: parent.width
                height: bgCol.height + 2 * Theme.space.m
                radius: Theme.radius.card
                color: Theme.colors.surface
                border.width: 1
                border.color: Theme.colors.divider
                Column {
                    id: bgCol
                    x: Theme.space.m; y: Theme.space.m
                    width: parent.width - 2 * Theme.space.m
                    spacing: 6
                    Repeater {
                        model: root.groups
                        Column {
                            id: grp
                            required property var modelData
                            required property int index
                            spacing: 4
                            Label { text: grp.modelData.name; color: Theme.colors.text; font.pixelSize: Theme.font.sizeXs }
                            Row {
                                spacing: Theme.space.s
                                Repeater {
                                    model: grp.modelData.colors
                                    Rectangle {
                                        id: tile
                                        required property var modelData
                                        required property int index
                                        readonly property int id: grp.index * 10 + index
                                        width: 90; height: 54
                                        radius: Theme.radius.control
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0; color: tile.modelData[0] }
                                            GradientStop { position: 1; color: tile.modelData[1] }
                                        }
                                        border.width: 2
                                        border.color: root.bgPick === tile.id ? Theme.colors.accent : "transparent"
                                        MouseArea { anchors.fill: parent; onClicked: root.bgPick = tile.id }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
