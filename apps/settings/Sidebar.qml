pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

Item {
    id: root
    property string selected: "Appearance"
    signal picked(string name)

    Column {
        anchors.fill: parent
        anchors.margins: Theme.space.s
        spacing: 2
        Repeater {
            model: ["Network", "Bluetooth", "Displays", "Sound", "Power", "Appearance", "Apps", "Notifications", "Index", "Accounts"]
            LSidebarItem {
                required property string modelData
                text: modelData
                selected: root.selected === modelData
                onClicked: root.picked(modelData)
            }
        }
    }
}
