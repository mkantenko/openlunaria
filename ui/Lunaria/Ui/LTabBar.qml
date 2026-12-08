pragma ComponentBehavior: Bound
import QtQuick

// Segmented tab bar: soft grey capsule, white pill under the current tab. `model` = strings.
Rectangle {
    id: root
    property var model: []
    property int currentIndex: 0
    signal tabClicked(int index)

    implicitHeight: 44
    implicitWidth: row.implicitWidth + 8
    radius: height / 2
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
                width: label.implicitWidth + 2 * Theme.space.xl
                height: root.height - 8
                radius: height / 2
                color: root.currentIndex === index ? Theme.colors.surface : "transparent"
                Text {
                    id: label
                    anchors.centerIn: parent
                    text: parent.modelData
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.sizeS
                    font.weight: root.currentIndex === parent.index ? Theme.font.weightStrong : Theme.font.weight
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
