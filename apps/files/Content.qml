pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Icon grid with sample files. Files without a tag show no dot.
Item {
    id: root
    property int current: 11   // highlighted tile, as in Figma
    readonly property var files: [
        { name: "DSC-17061022 24.jpg", tag: "#FFCC00", a: "#7FA8D6", b: "#C9A27A" },
        { name: "announcement", tag: "#FF9500", a: "#2B0A0A", b: "#7A1F1F" },
        { name: "WWDC Bingo", tag: "#FF3B30", a: "#20242B", b: "#5B6573" },
        { name: "PXL-12030227.jpg", tag: "#FF3B30", a: "#BFD3E6", b: "#6C8B4F" },
        { name: "PXL-14071023.jpg", tag: "#FFCC00", a: "#DCE8F4", b: "#5E6B78" },
        { name: "PXL-15071027.jpg", tag: "#FFCC00", a: "#D5D8DC", b: "#8A8F96" },
        { name: "wallpaper.png", tag: "", a: "#1F6E9C", b: "#EAF3FA" },
        { name: "Sound Days in Survey June.flac", tag: "", icon: "music" },
        { name: "WWDC Bingo", tag: "#FF3B30", a: "#3F8A3A", b: "#B7D98A" },
        { name: "best-of-the-5-minutes.mov", tag: "", a: "#111111", b: "#8E7FA8" },
        { name: "PXL-14071023.jpg", tag: "#FFCC00", a: "#7FB3E6", b: "#C58B4A" },
        { name: "chrome.deb", tag: "", a: "#3A5AD9", b: "#9EC8F5" }
    ]

    GridView {
        id: grid
        anchors.fill: parent
        anchors.margins: Theme.space.m
        cellWidth: Math.floor(width / 4)
        cellHeight: 118
        clip: true
        model: root.files
        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            width: grid.cellWidth
            height: grid.cellHeight

            Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                radius: Theme.radius.control
                color: root.current === cell.index ? Theme.colors.surfaceAlt : hover.hovered ? "#F2F7FB" : "transparent"
            }
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: 8
                spacing: 6
                width: parent.width - 12
                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 64; height: 64
                    LIcon { visible: cell.modelData.icon === "music"; anchors.fill: parent; size: 64; source: Qt.resolvedUrl("../../assets/icons/apps/music.png") }
                    Rectangle {
                        visible: cell.modelData.icon !== "music"
                        anchors.fill: parent
                        radius: Theme.radius.small
                        gradient: Gradient {
                            GradientStop { position: 0; color: cell.modelData.a ?? "#ccc" }
                            GradientStop { position: 1; color: cell.modelData.b ?? "#999" }
                        }
                    }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 4
                    Rectangle {
                        visible: cell.modelData.tag !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8; height: 8; radius: 4
                        color: cell.modelData.tag
                    }
                    Text {
                        width: Math.min(implicitWidth, cell.width - 28)
                        text: cell.modelData.name
                        elide: Text.ElideRight
                        font.family: Theme.font.family
                        font.pixelSize: Theme.font.sizeXs
                        color: Theme.colors.text
                    }
                }
            }
            HoverHandler { id: hover }
            TapHandler { onTapped: root.current = cell.index }
        }
    }
}
