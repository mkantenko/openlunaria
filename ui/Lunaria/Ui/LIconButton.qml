import QtQuick
import QtQuick.Controls.Basic as C

// Round icon button. Hover = soft circle; `active` = accent fill.
C.AbstractButton {
    id: root
    property url iconSource
    property string iconName            // shortcut for assets/icons/ui/<name>.svg
    property int iconSize: Theme.size.iconSm
    property color iconColor: "transparent"   // transparent = untinted
    property bool active: false

    implicitWidth: iconSize + 2 * Theme.space.s
    implicitHeight: implicitWidth
    hoverEnabled: true

    background: Rectangle {
        radius: height / 2
        color: root.active ? Theme.colors.accent
            : root.down ? Theme.colors.divider
            : root.hovered ? Theme.colors.surfaceAlt : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
    }
    contentItem: LIcon {
        source: root.iconSource
        name: root.iconName
        size: root.iconSize
        color: root.iconColor.a === 0 ? "transparent" : root.active ? Theme.colors.accentText : root.iconColor
        opacity: root.enabled ? 1 : 0.4
    }
}
