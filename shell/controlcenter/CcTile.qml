import QtQuick
import Lunaria.Ui

// Quick-settings toggle tile (Figma "Control center").
Rectangle {
    id: root
    property string title
    property string subtitle
    property url icon
    property bool active: false
    property bool available: true
    signal clicked()

    implicitHeight: 56
    radius: Theme.radius.card
    color: !available ? Qt.rgba(1, 1, 1, 0.06)
        : active ? "#4B87FF"
        : mouse.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.12)
    opacity: available ? 1 : 0.5
    Behavior on color { ColorAnimation { duration: Theme.motion.fast } }

    LIcon {
        id: ic
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        source: root.icon
        size: 22
    }
    Column {
        anchors.left: ic.right
        anchors.leftMargin: 10
        anchors.right: chev.left
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        Text {
            width: parent.width
            text: root.title
            color: "#FFFFFF"
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeM
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            visible: text !== ""
            text: root.subtitle
            color: Qt.rgba(1, 1, 1, 0.75)
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeXs
            elide: Text.ElideRight
        }
    }
    LIcon {
        id: chev
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        source: Qt.resolvedUrl("icons/chevron.svg")
        size: 16
        opacity: 0.8
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.available
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
