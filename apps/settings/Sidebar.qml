pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Settings sidebar (Figma 476:59): search / "Settings" / menu title row, then 40px rows.
// Coordinates are relative to the 18px padded area AppWindowFrame gives the sidebar.
Item {
    id: root
    property string selected: "Appearance"
    signal picked(string name)

    readonly property var entries: [
        { name: "Network", icon: "iconoir-network-solid" },
        { name: "Bluetooth", icon: "solar-bluetooth-bold" },
        { name: "Displays", icon: "solar-monitor-bold" },
        { name: "Sound", icon: "iconoir-sound-min-solid" },
        { name: "Power", icon: "ic-baseline-power" },
        { name: "Appearance", icon: "ic-baseline-draw" },
        { name: "Apps", icon: "tabler-apps-filled" },
        { name: "Notifications", icon: "famicons-notifications" },
        { name: "Index", icon: "ri-search-fill" },
        { name: "Accounts", icon: "mdi-accounts" },
        { name: "System Info", icon: "", src: "images/icon-system.svg" }
    ]

    LIcon { x: -6; y: 0; size: 24; name: "iconamoon-search-bold"; color: Theme.colors.text }
    Text {
        x: 57
        y: -1
        height: 27
        verticalAlignment: Text.AlignVCenter
        text: "Settings"
        font.family: Theme.font.family
        font.pixelSize: 21
        font.weight: Theme.font.weightStrong
        color: Theme.colors.text
    }
    LIcon { x: 179; y: -1; size: 27; name: "material-symbols-menu-rounded"; color: Theme.colors.text }

    Flickable {
        x: -5
        y: 41
        width: root.width + 10
        height: root.height - 41
        contentHeight: col.height
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
            id: col
            spacing: 14
            Repeater {
                model: root.entries
                Rectangle {
                    id: row
                    required property var modelData
                    readonly property bool sel: root.selected === modelData.name
                    width: col.parent.width
                    height: 40
                    radius: 11
                    color: sel ? Theme.colors.accent : area.containsMouse ? Theme.colors.surfaceAlt : "transparent"
                    border.width: sel ? 1 : 0
                    border.color: Theme.colors.selectedStroke
                    LIcon {
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        size: 24
                        name: row.modelData.icon
                        source: row.modelData.src ?? ""
                        color: row.sel ? Theme.colors.accentText : Theme.colors.text
                    }
                    Text {
                        x: 43
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.name
                        font.family: Theme.font.family
                        font.pixelSize: 18
                        font.weight: Theme.font.weight
                        color: row.sel ? Theme.colors.accentText : Theme.colors.text
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.picked(row.modelData.name)
                    }
                }
            }
        }
    }
}
