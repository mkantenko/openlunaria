pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

Item {
    id: root
    property string selected: "Warsaw"
    signal picked(string name)

    Column {
        anchors.fill: parent
        anchors.margins: Theme.space.s
        spacing: 2
        Repeater {
            model: ["Warsaw", "Berlin", "Tokyo"]
            LSidebarItem {
                required property string modelData
                text: modelData
                selected: root.selected === modelData
                onClicked: root.picked(modelData)
            }
        }
    }
    Rectangle {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: Theme.space.s
        width: 32; height: 32; radius: 16
        color: Theme.colors.surface
        border.width: 1
        border.color: Theme.colors.divider
        Text { anchors.centerIn: parent; text: "+"; font.pixelSize: Theme.font.sizeL; color: Theme.colors.text }
    }
}
