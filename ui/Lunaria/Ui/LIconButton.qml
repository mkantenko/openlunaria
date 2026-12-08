import QtQuick
import QtQuick.Controls.Basic as C

C.AbstractButton {
    id: root
    property url iconSource
    property int iconSize: 18
    property color iconColor: "transparent"   // transparent = untinted
    property bool active: false

    implicitWidth: 32
    implicitHeight: 32
    hoverEnabled: true

    background: Rectangle {
        radius: Theme.radius.control
        color: root.active ? Theme.colors.accent
            : root.down ? Theme.colors.divider
            : root.hovered ? Theme.colors.surfaceAlt : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
    }
    contentItem: LIcon {
        source: root.iconSource
        size: root.iconSize
        color: root.iconColor.a === 0 ? "transparent" : root.active ? Theme.colors.accentText : root.iconColor
        opacity: root.enabled ? 1 : 0.4
    }
}
