import QtQuick

// Outline pill (taskbar status pill: 40px high, radius 23, white@0.25 stroke, 15/8 padding).
// `dark: true` (default) = on dark glass; false = white title-bar style pill.
Rectangle {
    id: root
    property string text
    property url icon
    property string iconName
    property bool dark: true
    property color fg: dark ? Theme.colors.onDark : Theme.colors.text
    property color iconColor: "transparent"
    property bool interactive: false
    signal clicked

    implicitHeight: 40
    implicitWidth: row.implicitWidth + 2 * 15
    radius: Theme.radius.taskbar
    color: dark ? "transparent" : Theme.colors.surface
    border.width: dark ? 1 : 0
    border.color: Theme.colors.glassTileStroke

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 11
        LIcon {
            visible: root.icon.toString() !== "" || root.iconName !== ""
            anchors.verticalCenter: parent.verticalCenter
            source: root.icon
            name: root.iconName
            size: 21
            color: root.iconColor.a === 0 && root.iconName !== "" ? root.fg : root.iconColor
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            font.family: Theme.font.family
            font.pixelSize: 18
            font.weight: Theme.font.weight
            color: root.fg
        }
    }
    MouseArea { anchors.fill: parent; enabled: root.interactive; onClicked: root.clicked() }
}
