import QtQuick
import QtQuick.Effects

// Settings-style row: white, radius 15, 56px tall, soft shadow, 15px side padding
// (Figma "Frame 2106668016"). `selected` tints it with the accent.
Item {
    id: root
    property string title
    property string subtitle
    property url icon
    property string iconName
    property bool selected: false
    property bool flat: false          // no card background (plain list)
    property alias trailing: trailingSlot.data
    signal clicked

    width: parent ? parent.width : 240
    implicitHeight: Math.max(56, textCol.implicitHeight + 2 * Theme.space.m)
    height: implicitHeight

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.radius.card
        visible: !root.flat || root.selected || area.containsMouse
        color: root.selected ? Theme.colors.accent : root.flat ? Theme.colors.surfaceAlt : Theme.colors.surface
        layer.enabled: !root.flat && !root.selected
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#1C000000"
            shadowBlur: 0.3
            shadowVerticalOffset: 1
            shadowOpacity: 1
        }
    }
    Row {
        anchors.fill: parent
        anchors.leftMargin: 15
        anchors.rightMargin: 15
        spacing: Theme.space.m
        LIcon {
            visible: root.icon.toString() !== "" || root.iconName !== ""
            anchors.verticalCenter: parent.verticalCenter
            source: root.icon
            name: root.iconName
            size: 24
            color: root.iconName !== "" ? (root.selected ? Theme.colors.accentText : Theme.colors.text) : "transparent"
        }
        Column {
            id: textCol
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - trailingSlot.width - Theme.space.m
            Text {
                width: parent.width
                text: root.title
                elide: Text.ElideRight
                font.family: Theme.font.family
                font.pixelSize: Theme.font.sizeS
                font.weight: Theme.font.weight
                color: root.selected ? Theme.colors.accentText : Theme.colors.text
            }
            Text {
                width: parent.width
                visible: text !== ""
                text: root.subtitle
                elide: Text.ElideRight
                font.family: Theme.font.family
                font.pixelSize: Theme.font.sizeXs
                font.weight: Theme.font.weight
                color: root.selected ? Theme.colors.onDarkMuted : Theme.colors.textMuted
            }
        }
    }
    Row { id: trailingSlot; anchors.right: parent.right; anchors.rightMargin: 15; anchors.verticalCenter: parent.verticalCenter; spacing: Theme.space.s }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
