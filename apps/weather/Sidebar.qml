pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Lunaria.Ui

// Weather sidebar (Figma 1149:43). Coordinates are relative to the 18px padded area
// AppWindowFrame gives the sidebar; the Figma panel padding is 12px.
Item {
    id: root
    property string selected: "Warsaw"
    signal picked(string name)

    Text {
        x: -6
        y: -6
        height: 28
        verticalAlignment: Text.AlignVCenter
        text: "Weather"
        font.family: Theme.font.family
        font.pixelSize: 21
        font.weight: Theme.font.weightStrong
        color: Theme.colors.text
    }

    Column {
        x: -6
        y: 37
        width: root.width + 12 - 2
        spacing: 10
        Repeater {
            model: ["Warsaw", "Berlin", "Tokyo"]
            Rectangle {
                id: row
                required property string modelData
                readonly property bool sel: root.selected === modelData
                width: parent.width
                height: 41
                radius: 12
                color: sel ? Theme.colors.accent : area.containsMouse ? Theme.colors.surfaceAlt : "transparent"
                border.width: sel ? 1 : 0
                border.color: Theme.colors.selectedStroke
                LIcon {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    size: 24
                    name: row.sel ? "mingcute-location-fill" : "bitcoin-icons-globe-filled"
                    color: row.sel ? Theme.colors.accentText : Theme.colors.text
                }
                Text {
                    x: 45
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData
                    font.family: Theme.font.family
                    font.pixelSize: 18
                    font.weight: Theme.font.weight
                    color: row.sel ? Theme.colors.accentText : Theme.colors.text
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.picked(row.modelData)
                }
            }
        }
    }

    Rectangle {
        x: root.width - width + 4
        y: root.height - height + 7
        width: 44
        height: 44
        radius: 22
        color: Theme.colors.surface
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#2E000000"
            shadowBlur: 0.45
            shadowOpacity: 1
        }
        LIcon { anchors.centerIn: parent; size: 24; name: "lucide-plus"; color: Theme.colors.text }
    }
}
