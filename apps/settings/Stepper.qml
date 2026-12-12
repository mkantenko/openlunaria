import QtQuick
import QtQuick.Effects
import Lunaria.Ui

// Value box with + / - buttons (Figma "Frame 2147206632").
Rectangle {
    id: root
    property string value
    signal plus
    signal minus

    implicitWidth: 93
    implicitHeight: 32
    width: implicitWidth
    height: implicitHeight
    radius: 9
    color: Theme.colors.panelBg
    border.width: 1
    border.color: "#12000000"

    Text {
        x: 9
        width: 29
        anchors.verticalCenter: parent.verticalCenter
        text: root.value
        horizontalAlignment: Text.AlignHCenter
        font.family: Theme.font.family
        font.pixelSize: 16
        font.weight: Theme.font.weight
        color: Theme.colors.text
    }
    component Btn: Rectangle {
        id: btn
        property bool isPlus: true
        signal clicked
        y: 4.5
        width: 23
        height: 23
        radius: 5
        color: Theme.colors.surface
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#1C000000"
            shadowBlur: 0.3
            shadowVerticalOffset: 1
            shadowOpacity: 1
        }
        Rectangle { anchors.centerIn: parent; width: 8; height: 1.6; radius: 1; color: Theme.colors.text }
        Rectangle { visible: btn.isPlus; anchors.centerIn: parent; width: 1.6; height: 8; radius: 1; color: Theme.colors.text }
        MouseArea { anchors.fill: parent; onClicked: btn.clicked() }
    }
    Btn { x: 39; isPlus: true; onClicked: root.plus() }
    Btn { x: 64; isPlus: false; onClicked: root.minus() }
}
