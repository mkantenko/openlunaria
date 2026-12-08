import QtQuick
import QtQuick.Controls.Basic as C

C.Slider {
    id: root
    implicitHeight: 24
    implicitWidth: 200

    background: Rectangle {
        x: root.leftPadding
        y: root.topPadding + root.availableHeight / 2 - height / 2
        width: root.availableWidth
        height: 6
        radius: 3
        color: Theme.colors.divider
        Rectangle {
            width: root.visualPosition * parent.width
            height: parent.height
            radius: 3
            color: Theme.colors.accent
        }
    }
    handle: Rectangle {
        x: root.leftPadding + root.visualPosition * (root.availableWidth - width)
        y: root.topPadding + root.availableHeight / 2 - height / 2
        width: 18
        height: 18
        radius: 9
        color: Theme.colors.surface
        border.width: 1
        border.color: root.pressed ? Theme.colors.accent : Theme.colors.divider
    }
}
