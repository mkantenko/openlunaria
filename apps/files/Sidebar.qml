pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

Item {
    id: root
    property string selected: "Documents"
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

        Repeater {
            model: ["Recents"]
            LSidebarItem { required property string modelData; text: modelData; selected: root.selected === modelData; onClicked: root.picked(modelData) }
        }
        Heading { text: "Favorites" }
        Repeater {
            model: ["Applications", "Desktop", "Documents", "Folder 4"]
            LSidebarItem { required property string modelData; text: modelData; selected: root.selected === modelData; onClicked: root.picked(modelData) }
        }
        Heading { text: "Tags" }
        Repeater {
            model: [
                { name: "Random", color: "#FF3B30" },
                { name: "Designs", color: "#FF9500" },
                { name: "Photos", color: "#FFCC00" },
                { name: "Add", color: "#C7CDD3" }
            ]
            LSidebarItem {
                required property var modelData
                text: modelData.name
                dotColor: modelData.color
                selected: root.selected === modelData.name
                onClicked: root.picked(modelData.name)
            }
        }
    }
}
