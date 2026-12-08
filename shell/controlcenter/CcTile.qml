import QtQuick
import Lunaria.Ui

// Quick-settings tile (Figma "Control center" 574:302): 206x66, radius 12, 32px icon,
// SemiBold 18 title, optional 14px subtitle, chevron on the right.
Rectangle {
    id: root
    property string title
    property string subtitle
    property string iconName
    property url icon
    property bool active: false
    property bool available: true
    property bool placeholder: false   // drawn at full strength but inert (no backend yet)
    signal clicked()

    implicitWidth: 206
    implicitHeight: 66
    radius: Theme.radius.tile
    color: active ? "#000000" : mouse.containsMouse && mouse.enabled ? "#59FFFFFF" : Theme.colors.glassTile
    border.width: active ? 0 : 1
    border.color: Theme.colors.glassTileStroke
    opacity: available || placeholder ? 1 : 0.5
    Behavior on color { ColorAnimation { duration: Theme.motion.fast } }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        opacity: root.active ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.motion.fast } }
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.colors.accentTop }
            GradientStop { position: 1; color: Theme.colors.accentBottom }
        }
    }

    LIcon {
        id: ic
        x: 18
        anchors.verticalCenter: parent.verticalCenter
        name: root.iconName
        source: root.icon
        size: 32
        color: Theme.colors.onDark
    }
    Column {
        x: 66
        width: chev.x - x - 4
        anchors.verticalCenter: parent.verticalCenter
        // With a subtitle the glyph ink of the 24px/12px lines sits tighter than the Figma frame.
        anchors.verticalCenterOffset: root.subtitle !== "" ? 2 : 0
        spacing: root.subtitle !== "" ? 0 : 2
        Text {
            width: parent.width
            text: root.title
            color: Theme.colors.onDark
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeS
            font.weight: Theme.font.weightStrong
            lineHeightMode: Text.FixedHeight
            lineHeight: lineCount > 1 ? 23 : 24
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            visible: text !== ""
            text: root.subtitle
            color: Theme.colors.onDarkMuted
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeXs
            font.weight: Theme.font.weightMedium
            lineHeightMode: Text.FixedHeight
            lineHeight: 12
            elide: Text.ElideRight
        }
    }
    LIcon {
        id: chev
        x: 169
        anchors.verticalCenter: parent.verticalCenter
        name: "lucide-chevron-right"
        size: 24
        color: Theme.colors.onDark
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.available && !root.placeholder
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
