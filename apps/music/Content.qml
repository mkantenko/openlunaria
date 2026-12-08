pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Album grid with a now-playing bar. Static sample data.
Item {
    id: root
    property int current: 1
    property bool playing: true
    readonly property var albums: [
        { title: "Night Drive", artist: "Neon Harbor", a: "#2B3A67", b: "#7B8CDE" },
        { title: "Soft Orbit", artist: "Luna Reyes", a: "#FF6FB5", b: "#FFC1DD" },
        { title: "Glass Rivers", artist: "Alder & Moss", a: "#1F6E9C", b: "#BFE3F5" },
        { title: "Paper Moons", artist: "Hollow Pines", a: "#F4B860", b: "#F7E3B5" },
        { title: "Static Bloom", artist: "Vela", a: "#3F8A3A", b: "#B7D98A" },
        { title: "Low Tide", artist: "Marlow", a: "#20242B", b: "#5B6573" }
    ]

    component Ctl: Text {
        id: ctl
        signal tapped()
        font.pixelSize: Theme.font.sizeL
        color: tap.pressed ? Theme.colors.textMuted : Theme.colors.text
        TapHandler { id: tap; onTapped: ctl.tapped() }
    }

    GridView {
        id: grid
        anchors.fill: parent
        anchors.margins: Theme.space.m
        anchors.bottomMargin: bar.height + Theme.space.m
        cellWidth: Math.floor(width / 3)
        cellHeight: 190
        clip: true
        model: root.albums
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
                anchors.topMargin: 10
                spacing: 4
                width: parent.width - 20
                Rectangle {
                    width: parent.width
                    height: 110
                    radius: Theme.radius.control
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: cell.modelData.a }
                        GradientStop { position: 1; color: cell.modelData.b }
                    }
                }
                Text {
                    width: parent.width
                    text: cell.modelData.title
                    elide: Text.ElideRight
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.sizeS
                    font.weight: Font.Medium
                    color: Theme.colors.text
                }
                Text {
                    width: parent.width
                    text: cell.modelData.artist
                    elide: Text.ElideRight
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.sizeXs
                    color: Theme.colors.textMuted
                }
            }
            HoverHandler { id: hover }
            TapHandler { onTapped: root.current = cell.index }
        }
    }

    Rectangle {
        id: bar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 72
        color: Theme.colors.windowBg
        Rectangle { width: parent.width; height: 1; color: Theme.colors.divider }

        readonly property var track: root.albums[root.current]

        Rectangle {
            id: art
            x: Theme.space.m
            anchors.verticalCenter: parent.verticalCenter
            width: 48; height: 48
            radius: Theme.radius.small
            gradient: Gradient {
                GradientStop { position: 0; color: bar.track.a }
                GradientStop { position: 1; color: bar.track.b }
            }
        }
        Column {
            anchors.left: art.right
            anchors.leftMargin: Theme.space.m
            anchors.verticalCenter: parent.verticalCenter
            Text { text: bar.track.title; font.family: Theme.font.family; font.pixelSize: Theme.font.sizeS; font.weight: Font.Medium; color: Theme.colors.text }
            Text { text: bar.track.artist; font.family: Theme.font.family; font.pixelSize: Theme.font.sizeXs; color: Theme.colors.textMuted }
        }
        Row {
            anchors.centerIn: parent
            spacing: Theme.space.s
            Ctl { text: "⏮"; onTapped: root.current = (root.current + root.albums.length - 1) % root.albums.length }
            Ctl { text: root.playing ? "⏸" : "▶"; onTapped: root.playing = !root.playing }
            Ctl { text: "⏭"; onTapped: root.current = (root.current + 1) % root.albums.length }
        }
        LSlider {
            anchors.right: parent.right
            anchors.rightMargin: Theme.space.m
            anchors.verticalCenter: parent.verticalCenter
            width: 110
            value: 0.4
        }
    }
}
