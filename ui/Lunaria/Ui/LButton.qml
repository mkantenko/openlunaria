import QtQuick
import QtQuick.Controls.Basic as C

C.Button {
    id: root
    // "default" | "primary" | "danger"
    property string kind: "default"

    readonly property color _base: kind === "primary" ? Theme.colors.accent
        : kind === "danger" ? Theme.colors.danger : Theme.colors.surfaceAlt
    readonly property color _fg: kind === "default" ? Theme.colors.text : Theme.colors.accentText

    implicitHeight: 32
    implicitWidth: Math.max(72, contentItem.implicitWidth + 2 * Theme.space.l)
    hoverEnabled: true

    background: Rectangle {
        radius: Theme.radius.control
        color: !root.enabled ? Theme.colors.surfaceAlt
            : root.down ? Qt.darker(root._base, 1.15)
            : root.hovered ? Qt.darker(root._base, 1.06) : root._base
        border.width: root.kind === "default" ? 1 : 0
        border.color: Theme.colors.divider
        Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
    }
    contentItem: Text {
        text: root.text
        font.family: Theme.font.family
        font.pixelSize: Theme.font.sizeM
        font.weight: Font.Medium
        color: root.enabled ? root._fg : Theme.colors.textMuted
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
