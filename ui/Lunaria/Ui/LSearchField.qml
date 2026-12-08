import QtQuick
import QtQuick.Controls.Basic as C

// Search field with a leading magnifier. `dark: true` is the launcher style (white@0.15
// fill, white@0.36 stroke, white text); default is the light-window style.
C.TextField {
    id: root
    property bool dark: false
    placeholderText: "Search"
    implicitHeight: dark ? 41 : 44
    implicitWidth: 364
    leftPadding: 11 + Theme.size.iconSm + 8
    rightPadding: Theme.space.m
    font.family: Theme.font.family
    font.pixelSize: dark ? Theme.font.sizeXs : Theme.font.sizeS
    font.weight: dark ? Theme.font.weightRegular : Theme.font.weight
    color: dark ? Theme.colors.onDark : Theme.colors.text
    placeholderTextColor: dark ? "#B3FFFFFF" : Theme.colors.placeholder
    selectByMouse: true
    verticalAlignment: TextInput.AlignVCenter

    background: Rectangle {
        radius: root.dark ? 9 : Theme.radius.field
        color: root.dark ? "#26FFFFFF" : Theme.colors.surfaceAlt
        border.width: root.dark ? 1 : (root.activeFocus ? 2 : 0)
        border.color: root.dark ? "#5CFFFFFF" : Theme.colors.focusRing
        LIcon {
            x: 11
            anchors.verticalCenter: parent.verticalCenter
            name: "lucide-search"
            size: Theme.size.iconSm
            color: root.dark ? "#B3FFFFFF" : Theme.colors.placeholder
        }
    }
}
