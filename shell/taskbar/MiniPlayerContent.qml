import QtQuick
import Lunaria.Ui

// Expandable mini player opened from the media pill.
Rectangle {
    id: root
    property string title: ""
    property string artist: ""
    property url artUrl
    property bool playing: false
    property bool canPrev: true
    property bool canNext: true
    property url prevIcon
    property url nextIcon
    property url playIcon
    property url pauseIcon
    signal prev
    signal next
    signal toggle

    implicitWidth: 340
    implicitHeight: 96
    radius: Theme.radius.card
    color: Qt.rgba(Theme.colors.panelBg.r, Theme.colors.panelBg.g, Theme.colors.panelBg.b, 0.9)

    Row {
        anchors.fill: parent
        anchors.margins: Theme.space.m
        spacing: Theme.space.m
        Rectangle {
            width: parent.height; height: parent.height
            radius: Theme.radius.control
            color: Theme.colors.surfaceAlt
            clip: true
            Image { anchors.fill: parent; source: root.artUrl; fillMode: Image.PreserveAspectCrop; asynchronous: true }
        }
        Column {
            width: parent.width - parent.height - Theme.space.m
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Text {
                width: parent.width
                text: root.title || "Nothing playing"
                elide: Text.ElideRight
                color: Theme.colors.text
                font.family: Theme.font.family
                font.pixelSize: Theme.font.sizeM
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                text: root.artist
                elide: Text.ElideRight
                color: Theme.colors.textMuted
                font.family: Theme.font.family
                font.pixelSize: Theme.font.sizeS
            }
            Row {
                spacing: Theme.space.xs
                LIconButton { iconSource: root.prevIcon; enabled: root.canPrev; onClicked: root.prev() }
                LIconButton { iconSource: root.playing ? root.pauseIcon : root.playIcon; active: true; onClicked: root.toggle() }
                LIconButton { iconSource: root.nextIcon; enabled: root.canNext; onClicked: root.next() }
            }
        }
    }
}
