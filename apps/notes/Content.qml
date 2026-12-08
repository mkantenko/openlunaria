import QtQuick
import Lunaria.Ui

// Editor pane with a sample note (Figma 1173:3968). noteIndex is unused by the sample
// text; it only exists so the host can pass the selection.
Item {
    id: root
    property int noteIndex: -1

    readonly property color titleColor: "#6C7783"

    // face glyph: 40px ring with two eyes, then the title field
    Item {
        x: 27; y: 16
        width: 40; height: 40
        Rectangle {
            anchors.fill: parent
            radius: 20
            color: "transparent"
            border.width: 3.4
            border.color: root.titleColor
        }
        Rectangle { x: 10; y: 14; width: 6; height: 11; radius: 3; color: root.titleColor }
        Rectangle { x: 24; y: 14; width: 6; height: 11; radius: 3; color: root.titleColor }
    }
    TextInput {
        id: titleField
        x: 83; y: 16
        width: parent.width - x - 20
        height: 40
        verticalAlignment: TextInput.AlignVCenter
        font.family: Theme.font.family
        font.pixelSize: 31
        font.weight: Theme.font.weightBold
        color: Theme.colors.text
        Text {
            visible: !titleField.text
            anchors.verticalCenter: parent.verticalCenter
            text: "Enter a Title"
            font: titleField.font
            color: root.titleColor
        }
    }
    TextEdit {
        x: 27; y: 81
        width: parent.width - 27 - 17
        wrapMode: TextEdit.Wrap
        font.family: Theme.font.family
        font.pixelSize: 17
        font.weight: Theme.font.weight
        color: Theme.colors.text
        selectByMouse: true
        text: "“Dude, this concept is so unrealistic there is NO way I will be coding all this” - Emir\n\nLorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum."
    }
}
