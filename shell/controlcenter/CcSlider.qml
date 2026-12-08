import QtQuick
import Lunaria.Ui

// Slider pill (Figma "Control center" 574:302): 421x53, radius 32, 32px icon, 315px slider, chevron.
Rectangle {
    id: root
    property string iconName
    property url icon
    property alias value: slider.value
    property bool available: true
    signal moved(real value)
    signal iconClicked()

    implicitWidth: 421
    implicitHeight: 53
    radius: 32
    color: Theme.colors.glassTile
    border.width: 0.7
    border.color: Theme.colors.glassTileStroke
    opacity: available ? 1 : 0.5

    LIcon {
        id: ic
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        name: root.iconName
        source: root.icon
        size: 32
        color: Theme.colors.onDark
        MouseArea {
            anchors.fill: parent
            onClicked: root.iconClicked()
        }
    }
    LSlider {
        id: slider
        x: 61
        width: 315
        anchors.verticalCenter: parent.verticalCenter
        enabled: root.available
        from: 0
        to: 1
        onMoved: root.moved(value)
    }
    LIcon {
        x: 391
        anchors.verticalCenter: parent.verticalCenter
        name: "lucide-chevron-right"
        size: 24
        color: Theme.colors.onDark
    }
}
