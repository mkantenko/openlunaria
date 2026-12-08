import QtQuick

Rectangle {
    id: root
    default property alias content: col.data
    property int sidebarWidth: 200

    implicitWidth: sidebarWidth
    color: Theme.colors.sidebarBg

    Column {
        id: col
        anchors.fill: parent
        anchors.margins: Theme.space.s
        spacing: 2
    }
}
