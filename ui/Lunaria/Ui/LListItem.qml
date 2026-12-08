import QtQuick

Item {
    id: root
    property string title
    property string subtitle
    property url icon
    property bool selected: false
    property alias trailing: trailingSlot.data
    signal clicked

    width: parent ? parent.width : 240
    implicitHeight: Math.max(48, textCol.implicitHeight + 2 * Theme.space.s)
    height: implicitHeight

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius.control
        color: root.selected ? Theme.colors.surfaceAlt : area.containsMouse ? Theme.colors.surfaceAlt : "transparent"
        opacity: root.selected ? 1 : 0.7
    }
    Row {
        anchors.fill: parent
        anchors.leftMargin: Theme.space.m
        anchors.rightMargin: Theme.space.m
        spacing: Theme.space.m
        LIcon {
            visible: root.icon.toString() !== ""
            anchors.verticalCenter: parent.verticalCenter
            source: root.icon
            size: 28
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
                font.pixelSize: Theme.font.sizeM
                color: Theme.colors.text
            }
            Text {
                width: parent.width
                visible: text !== ""
                text: root.subtitle
                elide: Text.ElideRight
                font.family: Theme.font.family
                font.pixelSize: Theme.font.sizeS
                color: Theme.colors.textMuted
            }
        }
    }
    Row { id: trailingSlot; anchors.right: parent.right; anchors.rightMargin: Theme.space.m; anchors.verticalCenter: parent.verticalCenter }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
