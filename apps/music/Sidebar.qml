pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

Item {
    id: root
    property string selected: "Albums"
    signal picked(string name)

    component Heading: Text {
        leftPadding: Theme.space.m
        topPadding: Theme.space.m
        bottomPadding: 2
        font.family: Theme.font.family
        font.pixelSize: Theme.font.sizeXs
        color: Theme.colors.textMuted
    }

    Column {
        anchors.fill: parent
        anchors.margins: Theme.space.s
        spacing: 2

        Heading { text: "Library" }
        Repeater {
            model: ["Albums", "Artists", "Songs", "Recently Added"]
            LSidebarItem { required property string modelData; text: modelData; selected: root.selected === modelData; onClicked: root.picked(modelData) }
        }
        Heading { text: "Playlists" }
        Repeater {
            model: ["Favourites", "Road Trip", "Focus"]
            LSidebarItem { required property string modelData; text: modelData; selected: root.selected === modelData; onClicked: root.picked(modelData) }
        }
    }
}
