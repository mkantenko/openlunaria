import QtQuick

// Sidebar row, 28px tall in layout. Selected = 40px accent bar that bleeds 9px past the
// row on both sides (Figma "Frame 2106667283"), white text. `header: true` = muted
// section title ("Favorites", "Tags"). `dotColor` draws a 16px tag dot in the icon slot.
Item {
    id: root
    property string text
    property url icon
    property string iconName
    property bool selected: false
    property bool header: false
    property color iconColor: "transparent"   // transparent = Theme.colors.text (white when selected)
    property color dotColor: "transparent"
    signal clicked

    width: parent ? parent.width : 194
    height: header ? 24 : Theme.size.sidebarRow

    readonly property color _fg: selected ? Theme.colors.accentText : Theme.colors.text

    Rectangle {
        visible: !root.header && (root.selected || area.containsMouse)
        x: -9
        width: parent.width + 18
        y: (parent.height - Theme.size.sidebarRowSelected) / 2
        height: Theme.size.sidebarRowSelected
        radius: Theme.radius.control
        color: root.selected ? Theme.colors.accent : Theme.colors.surfaceAlt
        border.width: root.selected ? 1 : 0
        border.color: Theme.colors.selectedStroke
        Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
    }
    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.space.rowGap
        Item {
            visible: !root.header && (root.icon.toString() !== "" || root.iconName !== "" || root.dotColor.a > 0)
            width: Theme.size.iconMd
            height: Theme.size.iconMd
            anchors.verticalCenter: parent.verticalCenter
            LIcon {
                visible: root.dotColor.a === 0
                anchors.centerIn: parent
                source: root.icon
                name: root.iconName
                size: Theme.size.iconMd
                color: root.iconColor.a === 0 ? root._fg : root.selected ? Theme.colors.accentText : root.iconColor
            }
            Rectangle {
                visible: root.dotColor.a > 0
                anchors.centerIn: parent
                width: 16; height: 16; radius: 8
                color: root.dotColor
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            font.family: Theme.font.family
            font.pixelSize: root.header ? Theme.font.sizeS : Theme.font.sizeM
            font.weight: Theme.font.weight
            color: root.header ? Theme.colors.textMuted : root._fg
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: !root.header
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
