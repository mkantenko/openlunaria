import QtQuick
import Lunaria.Ui

// Editor pane with a sample note. noteIndex only changes the title placeholder.
Item {
    id: root
    property int noteIndex: -1

    Column {
        anchors.fill: parent
        anchors.margins: Theme.space.xl
        anchors.topMargin: Theme.space.s
        spacing: Theme.space.l

        Row {
            spacing: Theme.space.m
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 28; height: 28; radius: 14
                color: "transparent"; border.width: 2; border.color: Theme.colors.textMuted
            }
            TextInput {
                id: titleField
                anchors.verticalCenter: parent.verticalCenter
                width: 300
                font.family: Theme.font.family
                font.pixelSize: Theme.font.sizeL
                font.weight: Font.DemiBold
                color: Theme.colors.text
                text: ""
                Text {
                    visible: !titleField.text && !titleField.activeFocus
                    text: "Enter a Title"
                    font.family: titleField.font.family
                    font.pixelSize: titleField.font.pixelSize
                    font.weight: titleField.font.weight
                    font.underline: true
                    color: Theme.colors.textMuted
                }
            }
        }
        TextEdit {
            width: parent.width
            wrapMode: TextEdit.Wrap
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeS
            color: Theme.colors.text
            selectByMouse: true
            text: "\"Dude, this concept is so unrealistic there is NO way I will be coding all this\" - Emir\n\nLorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum."
        }
    }
}
