import QtQuick
import QtQuick.Controls.Basic as C

C.TextField {
    id: root
    placeholderText: "Search"
    implicitHeight: 32
    implicitWidth: 200
    leftPadding: Theme.space.m
    rightPadding: Theme.space.m
    font.family: Theme.font.family
    font.pixelSize: Theme.font.sizeM
    color: Theme.colors.text
    placeholderTextColor: Theme.colors.textMuted
    selectByMouse: true
    verticalAlignment: TextInput.AlignVCenter

    background: Rectangle {
        radius: Theme.radius.control
        color: Theme.colors.surfaceAlt
        border.width: root.activeFocus ? 2 : 0
        border.color: Theme.colors.accent
    }
}
