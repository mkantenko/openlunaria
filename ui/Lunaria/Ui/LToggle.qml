pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic as C

C.Switch {
    id: root
    implicitWidth: 44
    implicitHeight: 24
    padding: 0

    indicator: Rectangle {
        width: 44
        height: 24
        radius: 12
        color: root.checked ? Theme.colors.accent : Theme.colors.divider
        opacity: root.enabled ? 1 : 0.5
        Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
        Rectangle {
            width: 20
            height: 20
            radius: 10
            y: 2
            x: root.checked ? parent.width - width - 2 : 2
            color: Theme.colors.surface
            Behavior on x { NumberAnimation { duration: Theme.motion.fast; easing.type: Theme.motion.easing } }
        }
    }
}
