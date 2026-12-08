import QtQuick
import QtQuick.Effects
import Lunaria.Ui

// Now-playing card (Figma 253:44): album art, artist / title / source, progress, transport.
Item {
    id: root
    property string title: "Music"
    property bool playing: false
    property real progress: 168 / 533

    // window title, centred between the leading pill and the controls (Figma x=220 in the title bar)
    Text {
        x: Theme.space.framePad + 220
        y: -(Theme.space.framePad + Theme.size.titleBar / 2) - height / 2
        text: root.title
        font.family: Theme.font.family
        font.pixelSize: Theme.font.sizeL
        font.weight: Theme.font.weightStrong
        color: Theme.colors.text
    }

    Image {
        id: art
        x: 14; y: 14
        width: 136; height: 136
        source: "assets/album-art.jpg"
        sourceSize: Qt.size(272, 272)
        fillMode: Image.PreserveAspectCrop
        smooth: true
        visible: false
    }
    Rectangle {
        id: artMask
        x: 14; y: 14
        width: 136; height: 136
        radius: Theme.radius.card
        layer.enabled: true
        visible: false
    }
    MultiEffect {
        x: 14; y: 14
        width: 136; height: 136
        source: art
        maskEnabled: true
        maskSource: artMask
    }

    component Meta: Text {
        font.family: Theme.font.family
        font.pixelSize: 20
        font.weight: Theme.font.weightMedium
        color: "#000000"
        opacity: 0.7
    }

    Column {
        x: 172; y: 32
        spacing: 5
        Meta { text: "Taco Hemingway" }
        Text {
            text: "OSTATNI?"
            font.family: Theme.font.family
            font.pixelSize: 32
            font.weight: Font.ExtraBold
            color: "#373131"
        }
        Row {
            spacing: 5
            topPadding: -4
            opacity: 0.7
            LIcon { name: "material-symbols-folder-outline-rounded"; size: 22; color: "#000000" }
            Meta { text: "View file source"; opacity: 1 }
        }
    }

    Text {
        x: 14; y: 171
        text: "0:32"
        font.family: Theme.font.family; font.pixelSize: 16; font.weight: Theme.font.weightMedium
        color: "#000000"; opacity: 0.7
    }
    Text {
        anchors.right: track.right
        y: 171
        text: "3:21"
        font.family: Theme.font.family; font.pixelSize: 16; font.weight: Theme.font.weightMedium
        color: "#000000"; opacity: 0.7
    }

    Rectangle {
        id: track
        x: 14; y: 203
        width: 533; height: 9
        radius: 52
        color: "#6B000000"
        Rectangle {
            id: fill
            y: -3
            width: Math.max(25, root.progress * parent.width)
            height: 15
            radius: 52
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.colors.accentTop }
                GradientStop { position: 1; color: Theme.colors.accentBottom }
            }
        }
        Rectangle {
            x: fill.width - width
            y: -8
            width: 25; height: 25
            radius: 13
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.colors.accentTop }
                GradientStop { position: 1; color: Theme.colors.accentBottom }
            }
        }
        MouseArea {
            anchors.fill: parent
            anchors.topMargin: -10
            anchors.bottomMargin: -10
            onPressed: m => root.progress = Math.max(0, Math.min(1, m.x / width))
            onPositionChanged: m => root.progress = Math.max(0, Math.min(1, m.x / width))
        }
    }

    Row {
        x: 14 + 266.5 - width / 2   // centred under the track
        y: 239
        spacing: 30
        LIcon {
            name: "solar-skip-next-bold"; size: 30; color: "#30353B"
            transform: Scale { origin.x: 15; xScale: -1 }
        }
        Item {
            width: 30; height: 30
            LIcon {
                anchors.centerIn: parent
                name: root.playing ? "material-symbols-pause-rounded" : "solar-play-bold"
                size: root.playing ? 30 : 26
                color: "#FE9393"
            }
            TapHandler { onTapped: root.playing = !root.playing }
        }
        LIcon { name: "solar-skip-next-bold"; size: 30; color: "#30353B" }
    }
}
