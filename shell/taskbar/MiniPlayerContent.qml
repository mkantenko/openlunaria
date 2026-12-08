import QtQuick
import QtQuick.Effects
import Lunaria.Ui

// Expandable mini player opened from the media pill (Figma 308:7): 414x223 dark glass card,
// radius 33, with a 9px inset inner panel (radius 26) holding art, titles, progress and controls.
Rectangle {
    id: root
    property string title: ""
    property string artist: ""
    property url artUrl
    property bool playing: false
    property bool canPrev: true
    property bool canNext: true
    property real position: 0     // seconds
    property real length: 0       // seconds
    signal prev
    signal next
    signal toggle
    signal seek(real fraction)

    function fmt(s) {
        const t = Math.max(0, Math.floor(s))
        return Math.floor(t / 60) + ":" + String(t % 60).padStart(2, "0")
    }
    readonly property real fraction: length > 0 ? Math.max(0, Math.min(1, position / length)) : 0

    implicitWidth: 414
    implicitHeight: 223
    radius: 33
    gradient: Gradient {
        GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.80) }
        GradientStop { position: 1.0; color: Qt.rgba(0x21 / 255, 0x1D / 255, 0x1D / 255, 0.73) }
    }
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.27)

    // inner panel
    Rectangle {
        id: panel
        x: 9; y: 9
        width: parent.width - 18; height: parent.height - 18
        radius: 26
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#3C3C3F" }
            GradientStop { position: 1.0; color: "#232325" }
        }
    }

    // album art, rounded through a mask
    Item {
        x: 21.5; y: 19
        width: 77; height: 77
        Rectangle { anchors.fill: parent; radius: 12; color: Theme.colors.glassTile }
        Image {
            id: art
            anchors.fill: parent
            source: root.artUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: false
        }
        Rectangle {
            id: artMask
            anchors.fill: parent
            radius: 12
            visible: false
            layer.enabled: true
        }
        MultiEffect {
            anchors.fill: parent
            source: art
            visible: art.status === Image.Ready
            maskEnabled: true
            maskSource: artMask
        }
    }

    Text {
        x: 112; y: 32
        width: 250
        text: root.title || "Nothing playing"
        elide: Text.ElideRight
        color: "#F0F8FF"
        font.family: Theme.font.family
        font.pixelSize: 21
        font.weight: Theme.font.weightBold
    }
    Text {
        x: 112; y: 62
        width: 250
        text: root.artist
        elide: Text.ElideRight
        color: Qt.rgba(1, 1, 1, 0.5)
        font.family: Theme.font.family
        font.pixelSize: 16
        font.weight: Theme.font.weightRegular
    }
    Image {
        x: 375; y: 21
        width: 18.5; height: 19.5
        source: "assets/mini-player-corner.svg"
        sourceSize: Qt.size(38, 40)
    }

    // time labels
    Text {
        x: 22; y: 106
        text: root.fmt(root.position)
        color: Qt.rgba(1, 1, 1, 0.7)
        font.family: Theme.font.family
        font.pixelSize: 14
        font.weight: Theme.font.weightMedium
    }
    Text {
        anchors.right: track.right
        y: 106
        text: root.fmt(root.length)
        color: Qt.rgba(1, 1, 1, 0.7)
        font.family: Theme.font.family
        font.pixelSize: 14
        font.weight: Theme.font.weightMedium
    }

    // progress
    Rectangle {
        id: track
        x: 22; y: 135
        width: 370; height: 8
        radius: 4
        color: Qt.rgba(0, 0, 0, 0.42)
        Rectangle {
            width: Math.max(height, parent.width * root.fraction)
            height: parent.height
            radius: 4
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#666668" }
                GradientStop { position: 1.0; color: "#4A4A4C" }
            }
        }
        Rectangle {
            x: Math.max(0, Math.min(parent.width, parent.width * root.fraction) - width / 2)
            anchors.verticalCenter: parent.verticalCenter
            width: 21.5; height: 21.5; radius: 10.75
            color: "#6E6E72"
        }
        MouseArea {
            anchors.fill: parent
            anchors.margins: -8
            onClicked: m => root.seek(Math.max(0, Math.min(1, (m.x - 8) / track.width)))
        }
    }

    // transport
    Item {
        id: prevBtn
        x: 142 - 15.5; y: 186 - 15.5; width: 31; height: 31
        opacity: root.canPrev ? 1 : 0.4
        LIcon { anchors.fill: parent; size: 31; name: "solar-skip-next-bold"; color: Theme.colors.onDark; rotation: 180 }
        MouseArea { anchors.fill: parent; anchors.margins: -8; enabled: root.canPrev; onClicked: root.prev() }
    }
    Item {
        x: 207 - 15.5; y: 186 - 15.5; width: 31; height: 31
        LIcon { anchors.fill: parent; size: 31; name: root.playing ? "material-symbols-pause-rounded" : "solar-play-bold"; color: Theme.colors.onDark }
        MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: root.toggle() }
    }
    Item {
        x: 272 - 15.5; y: 186 - 15.5; width: 31; height: 31
        opacity: root.canNext ? 1 : 0.4
        LIcon { anchors.fill: parent; size: 31; name: "solar-skip-next-bold"; color: Theme.colors.onDark }
        MouseArea { anchors.fill: parent; anchors.margins: -8; enabled: root.canNext; onClicked: root.next() }
    }
}
