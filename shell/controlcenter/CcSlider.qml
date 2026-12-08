import QtQuick
import QtQuick.Controls.Basic as C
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
    // Plain gradient knob: the Figma render draws no #E8F1FF ring around it.
    C.Slider {
        id: slider
        x: 61
        width: 315
        height: 25
        anchors.verticalCenter: parent.verticalCenter
        padding: 0
        enabled: root.available
        from: 0
        to: 1
        onMoved: root.moved(value)
        background: Rectangle {
            y: slider.height / 2 - height / 2
            width: slider.width
            height: Theme.size.sliderTrack
            radius: 52
            color: Theme.colors.glassTrack
            Rectangle {
                width: slider.handle.x + slider.handle.width
                height: parent.height
                radius: 52
                gradient: Gradient {
                    GradientStop { position: 0; color: Theme.colors.accentTop }
                    GradientStop { position: 1; color: Theme.colors.accentBottom }
                }
            }
        }
        handle: Rectangle {
            x: slider.visualPosition * (slider.width - width)
            y: slider.height / 2 - height / 2
            width: Theme.size.sliderKnob
            height: Theme.size.sliderKnob
            radius: width / 2
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.colors.accentTop }
                GradientStop { position: 1; color: Theme.colors.accentBottom }
            }
        }
    }
    LIcon {
        x: 391
        anchors.verticalCenter: parent.verticalCenter
        name: "lucide-chevron-right"
        size: 24
        color: Theme.colors.onDark
    }
}
