import QtQuick
import QtQuick.Controls.Basic as C

// Switch from the Figma "Switch" component: 123x56 track, 74x44 pill thumb, drawn at 67x30.
// On = blue gradient, thumb right; off = dark gradient, thumb left; pressed widens the thumb.
C.Switch {
    id: root
    implicitWidth: Theme.size.toggleW
    implicitHeight: Theme.size.toggleH
    padding: 0

    indicator: Rectangle {
        implicitWidth: Theme.size.toggleW
        implicitHeight: Theme.size.toggleH
        width: root.width
        height: root.height
        radius: height / 2
        opacity: root.enabled ? 1 : 0.5
        gradient: Gradient {
            GradientStop { position: 0; color: root.checked ? "#609FFF" : "#363636" }
            GradientStop { position: 1; color: root.checked ? "#476CFF" : "#1B1B1B" }
        }
        border.width: 1
        border.color: "#14FFFFFF"

        Rectangle {
            readonly property real inset: parent.height * 0.135
            width: Math.round(parent.width * (root.down ? 0.715 : 0.6))
            height: parent.height * 0.73
            y: inset
            radius: height / 2
            color: "#FFFFFF"
            x: root.checked ? parent.width - width - inset : inset
            Behavior on x { NumberAnimation { duration: Theme.motion.fast; easing.type: Theme.motion.easing } }
            Behavior on width { NumberAnimation { duration: Theme.motion.fast; easing.type: Theme.motion.easing } }
        }
    }
}
