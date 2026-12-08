import QtQuick
import QtQuick.Controls.Basic as C

// kind: "default" (neutral grey, Cancel), "primary" (blue gradient, Create),
//       "danger", "outline" (white outline for dark system dialogs).
// `dark` switches text/neutral colours for dark glass dialogs; `sys` uses the
// brighter system-dialog blue gradient.
C.Button {
    id: root
    property string kind: "default"
    property bool dark: false
    property bool sys: false

    readonly property bool _filled: kind === "primary" || kind === "danger"
    readonly property color _top: kind === "danger" ? Theme.colors.danger
        : sys ? Theme.colors.accentSysTop : Theme.colors.accentTop
    readonly property color _bottom: kind === "danger" ? Qt.darker(Theme.colors.danger, 1.1)
        : sys ? Theme.colors.accentSysBottom : Theme.colors.accentBottom
    readonly property color _fg: _filled ? Theme.colors.accentText
        : dark ? Theme.colors.onDarkMuted : Theme.colors.text

    implicitHeight: 52
    implicitWidth: Math.max(120, contentItem.implicitWidth + 2 * 40)
    hoverEnabled: true

    background: Rectangle {
        radius: Theme.radius.button
        color: root._filled ? "transparent"
            : root.kind === "outline" ? (root.down ? "#1AFFFFFF" : "transparent")
            : root.dark ? (root.down ? "#33FFFFFF" : root.hovered ? "#26FFFFFF" : "#1AFFFFFF")
            : root.down ? "#331C1C1C" : root.hovered ? "#2E1C1C1C" : Theme.colors.buttonNeutral
        border.width: root.kind === "outline" ? 2 : 0
        border.color: Theme.colors.onDarkMuted
        gradient: root._filled ? grad : null
        opacity: root.enabled ? 1 : 0.5
        Gradient {
            id: grad
            GradientStop { position: 0; color: root.down ? Qt.darker(root._top, 1.08) : root.hovered ? Qt.lighter(root._top, 1.06) : root._top }
            GradientStop { position: 1; color: root.down ? Qt.darker(root._bottom, 1.08) : root.hovered ? Qt.lighter(root._bottom, 1.06) : root._bottom }
        }
    }
    contentItem: Text {
        text: root.text
        font.family: Theme.font.family
        font.pixelSize: Theme.font.sizeM
        font.weight: Theme.font.weight
        color: root._fg
        opacity: root.enabled ? 1 : 0.6
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
