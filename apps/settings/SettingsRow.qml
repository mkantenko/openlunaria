import QtQuick
import QtQuick.Effects
import Lunaria.Ui

// White settings card row (Figma "Frame 2106668016"): 56px, radius 15, 24px icon, 16px label,
// optional right chevron. Extra children (switches, steppers) sit in the full-size slot.
Item {
    id: root
    property string text
    property string iconName
    property url iconSource
    property color iconColor: Theme.colors.text
    property bool chevron: true
    property bool clickable: chevron
    property int rowHeight: 56
    property int labelX: iconName !== "" || iconSource.toString() !== "" ? 47 : 13
    default property alias extra: slot.data
    signal clicked

    width: parent ? parent.width : 400
    height: rowHeight

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius.card
        color: Theme.colors.surface
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#1C000000"
            shadowBlur: 0.3
            shadowVerticalOffset: 1
            shadowOpacity: 1
        }
    }
    LIcon {
        visible: root.iconName !== "" || root.iconSource.toString() !== ""
        x: 15
        anchors.verticalCenter: parent.verticalCenter
        size: 24
        name: root.iconName
        source: root.iconSource
        color: root.iconColor
    }
    Text {
        x: root.labelX
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        font.family: Theme.font.family
        font.pixelSize: 16
        font.weight: Theme.font.weight
        color: Theme.colors.text
    }
    LIcon {
        visible: root.chevron
        x: parent.width - 34
        anchors.verticalCenter: parent.verticalCenter
        size: 26
        rotation: 180
        name: "weui-back-filled"
        color: Theme.colors.text
    }
    Item { id: slot; anchors.fill: parent }
    MouseArea {
        anchors.fill: parent
        enabled: root.clickable
        onClicked: root.clicked()
    }
}
