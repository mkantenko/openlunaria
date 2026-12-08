import QtQuick

Item {
    id: root
    property string text
    property url icon
    property bool selected: false
    property color iconColor: "transparent"   // transparent = untinted
    property color dotColor: "transparent"
    signal clicked

    width: parent ? parent.width : 160
    height: 32

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius.control
        color: root.selected ? Theme.colors.accent : area.containsMouse ? Theme.colors.surfaceAlt : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
    }
    Row {
        anchors.verticalCenter: parent.verticalCenter
        x: Theme.space.m
        spacing: Theme.space.s
        LIcon {
            visible: root.icon.toString() !== ""
            anchors.verticalCenter: parent.verticalCenter
            source: root.icon
            size: 16
            color: root.iconColor.a === 0 ? "transparent" : root.selected ? Theme.colors.accentText : root.iconColor
        }
        Rectangle {
            visible: root.dotColor.a > 0
            anchors.verticalCenter: parent.verticalCenter
            width: 10; height: 10; radius: 5
            color: root.dotColor
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeM
            color: root.selected ? Theme.colors.accentText : Theme.colors.text
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
