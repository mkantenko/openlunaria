import QtQuick

Rectangle {
    id: root
    default property alias content: inner.data
    property int padding: Theme.space.l
    property bool bordered: true

    implicitWidth: inner.childrenRect.width + 2 * padding
    implicitHeight: inner.childrenRect.height + 2 * padding
    radius: Theme.radius.card
    color: Theme.colors.surface
    border.width: bordered ? 1 : 0
    border.color: Theme.colors.divider

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: root.padding
    }
}
