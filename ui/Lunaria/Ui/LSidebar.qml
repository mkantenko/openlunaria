import QtQuick

// Sidebar column. Children are LSidebarItem; 12px between rows. AppWindowFrame already
// supplies the panel (colour, radius, 18px padding), so by default this is transparent
// with no padding; set `panel: true` to draw its own panel.
Item {
    id: root
    default property alias content: col.data
    property int sidebarWidth: Theme.size.sidebarWidth
    property bool panel: false

    implicitWidth: sidebarWidth
    implicitHeight: col.implicitHeight + (panel ? 2 * Theme.space.sidebarPad : 0)

    Rectangle {
        anchors.fill: parent
        visible: root.panel
        radius: Theme.radius.panel
        color: Theme.colors.sidebarBg
    }
    Column {
        id: col
        anchors.fill: parent
        anchors.margins: root.panel ? Theme.space.sidebarPad : 0
        spacing: Theme.space.rowGap
    }
}
