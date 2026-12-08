import QtQuick
import QtQuick.Controls.Basic as C
import Lunaria.Ui

// Pill row with an icon and a slider (Figma "Control center" brightness/volume).
Rectangle {
    id: root
    property url icon
    property alias value: slider.value
    property bool available: true
    signal moved(real value)
    signal iconClicked()

    implicitHeight: 44
    radius: height / 2
    color: Qt.rgba(1, 1, 1, 0.12)
    opacity: available ? 1 : 0.5

    LIcon {
        id: ic
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        source: root.icon
        size: 20
        MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            onClicked: root.iconClicked()
        }
    }
    C.Slider {
        id: slider
        anchors.left: ic.right
        anchors.leftMargin: 10
        anchors.right: chev.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        enabled: root.available
        from: 0
        to: 1
        padding: 0
        onMoved: root.moved(value)
        background: Rectangle {
            y: slider.height / 2 - height / 2
            width: slider.width
            height: 8
            radius: 4
            color: "#00172D"
            opacity: 0.6
            Rectangle {
                width: slider.visualPosition * parent.width
                height: parent.height
                radius: 4
                color: "#5594FF"
            }
        }
        handle: Rectangle {
            x: slider.visualPosition * (slider.width - width)
            y: slider.height / 2 - height / 2
            width: 18
            height: 18
            radius: 9
            color: "#5594FF"
            border.width: 2
            border.color: "#FFFFFF"
        }
    }
    LIcon {
        id: chev
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        source: Qt.resolvedUrl("icons/chevron.svg")
        size: 16
        opacity: 0.8
    }
}
