import QtQuick

Rectangle {
    id: root
    property string text
    property url icon
    property color fg: Theme.colors.text
    property color iconColor: "transparent"
    property bool interactive: false
    signal clicked

    implicitHeight: 24
    implicitWidth: row.implicitWidth + 2 * Theme.space.m
    radius: Theme.radius.pill
    color: Theme.colors.surfaceAlt

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.space.xs
        LIcon {
            visible: root.icon.toString() !== ""
            anchors.verticalCenter: parent.verticalCenter
            source: root.icon
            size: 14
            color: root.iconColor
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeS
            color: root.fg
        }
    }
    MouseArea { anchors.fill: parent; enabled: root.interactive; onClicked: root.clicked() }
}
