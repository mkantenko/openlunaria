pragma ComponentBehavior: Bound
import QtQuick

// Segmented tab bar. `model` is a list of strings.
Rectangle {
    id: root
    property var model: []
    property int currentIndex: 0
    signal tabClicked(int index)

    implicitHeight: 32
    implicitWidth: row.implicitWidth + 4
    radius: Theme.radius.control
    color: Theme.colors.surfaceAlt

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 2
        Repeater {
            model: root.model
            Rectangle {
                required property int index
                required property string modelData
                width: label.implicitWidth + 2 * Theme.space.l
                height: root.height - 4
                radius: Theme.radius.control - 2
                color: root.currentIndex === index ? Theme.colors.surface : "transparent"
                Text {
                    id: label
                    anchors.centerIn: parent
                    text: parent.modelData
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.sizeM
                    font.weight: root.currentIndex === parent.index ? Font.Medium : Font.Normal
                    color: root.currentIndex === parent.index ? Theme.colors.text : Theme.colors.textMuted
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: { root.currentIndex = parent.index; root.tabClicked(parent.index) }
                }
            }
        }
    }
}
