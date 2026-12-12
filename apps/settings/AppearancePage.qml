pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Appearance page (Figma 476:59). Positions are the Figma ones relative to the page origin.
Flickable {
    id: root
    signal open(string name)
    property bool dark: false
    property int accent: 4
    property string bgPick
    readonly property var accents: ["#FF453A", "#FF9F0A", "#FFD60A", "#30D158", "#0A84FF", "#BF5AF2"]
    readonly property var groups: [
        { name: "Abstraction", key: "abstraction", count: 4 },
        { name: "Ethereal", key: "ethereal", count: 4 },
        { name: "Weather", key: "weather", count: 4 },
        { name: "Ultra Glass", key: "ultra", count: 5 },
        { name: "Text", key: "text", count: 4 }
    ]

    anchors.fill: parent
    anchors.leftMargin: 26
    anchors.rightMargin: 37
    anchors.topMargin: 9
    contentWidth: width
    contentHeight: 1315 + 24
    boundsBehavior: Flickable.StopAtBounds
    clip: true

    component Heading: Text {
        font.family: Theme.font.family
        font.pixelSize: 18
        font.weight: Theme.font.weight
        color: Theme.colors.text
    }

    Heading { text: "System mode:" }

    Repeater {
        model: ["Light", "Dark"]
        Item {
            id: mode
            required property string modelData
            required property int index
            readonly property bool sel: (root.dark ? 1 : 0) === index
            // light preview centre x = 344.5 and dark = 578 for the 914px page; keep them centred
            x: root.width / 2 + (index === 0 ? -112.5 : 121) - width / 2
            y: 38
            width: 182
            height: 114
            Rectangle {
                visible: mode.sel
                anchors.centerIn: parent
                width: 182 + 8.4
                height: 114 + 8.4
                radius: 14 + 4
                color: "transparent"
                border.width: 4.2
                border.color: Theme.colors.accent
            }
            Rectangle {
                anchors.centerIn: parent
                width: mode.sel ? 171 : 180
                height: mode.sel ? 105 : 110
                radius: 11
                color: "transparent"
                border.width: 1
                border.color: "#38000000"
                clip: true
                Image {
                    anchors.fill: parent
                    source: mode.index === 0 ? "images/mode-light.jpg" : "images/mode-dark.jpg"
                    fillMode: Image.PreserveAspectCrop
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: mode.index === 0 ? 119 : 125
                    height: mode.index === 0 ? 74 : 78
                    radius: 8
                    color: mode.index === 0 ? "#61FFFFFF" : "#42000000"
                    border.width: 1
                    border.color: mode.index === 0 ? "#FFFFFFFF" : "#4FFFFFFF"
                    Rectangle {
                        x: 5; y: 5; width: mode.index === 0 ? 26 : 27; height: parent.height - 10; radius: 3
                        color: mode.index === 0 ? "#FFFFFF" : "#A1000000"
                    }
                    Rectangle {
                        x: mode.index === 0 ? 33 : 34; y: 5; width: parent.width - x - 5; height: parent.height - 10; radius: 3
                        color: mode.index === 0 ? "#FFFFFF" : "#A1000000"
                    }
                }
            }
            Text {
                y: 125
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: mode.modelData
                font.family: Theme.font.family
                font.pixelSize: 16
                font.weight: Theme.font.weight
                color: Theme.colors.text
            }
            MouseArea { anchors.fill: parent; onClicked: root.dark = mode.index === 1 }
        }
    }

    Heading { y: 194; text: "Customization" }
    Column {
        y: 226
        width: root.width
        spacing: 11
        SettingsRow { text: "Taskbar"; iconSource: "images/icon-taskbar.svg"; onClicked: root.open("Taskbar") }
        SettingsRow { text: "Lock Screen"; iconSource: "images/icon-lockscreen.svg"; onClicked: root.open("Lock Screen") }
        SettingsRow {
            text: "Accent color"
            chevron: false
            rowHeight: 55
            labelX: 13
            Row {
                anchors.right: parent.right
                anchors.rightMargin: 13
                anchors.verticalCenter: parent.verticalCenter
                spacing: 14
                Repeater {
                    model: root.accents
                    Rectangle {
                        id: dot
                        required property string modelData
                        required property int index
                        width: 31
                        height: 31
                        radius: 16
                        color: modelData
                        border.width: 1.1
                        border.color: "#26000000"
                        LIcon {
                            visible: root.accent === dot.index
                            anchors.centerIn: parent
                            size: 27
                            name: "lucide-check"
                            color: Theme.colors.accentText
                        }
                        MouseArea { anchors.fill: parent; onClicked: root.accent = dot.index }
                    }
                }
            }
        }
        SettingsRow { text: "Additional Settings"; iconName: "boxicons-motion-alt-filled"; onClicked: root.open("Additional Settings") }
    }

    Heading { y: 493; text: "Background" }
    Row {
        x: root.width - width
        y: 492
        height: 29
        LIcon { anchors.verticalCenter: parent.verticalCenter; size: 24; name: "material-symbols-add-rounded"; color: Theme.colors.text }
        Heading { anchors.verticalCenter: parent.verticalCenter; text: "Add Picture" }
    }

    Rectangle {
        y: 534
        width: root.width
        height: 781
        radius: Theme.radius.card
        color: Theme.colors.surface
        clip: true
        Column {
            x: 16
            y: 11
            spacing: 11
            Repeater {
                model: root.groups
                Column {
                    id: grp
                    required property var modelData
                    spacing: 8
                    Heading { text: grp.modelData.name }
                    Row {
                        spacing: 8
                        Repeater {
                            model: grp.modelData.count
                            Rectangle {
                                id: tile
                                required property int index
                                readonly property string key: grp.modelData.key + "-" + index
                                width: 182
                                height: 110
                                radius: 10
                                color: "transparent"
                                clip: true
                                Image {
                                    anchors.fill: parent
                                    source: "images/" + tile.key + ".jpg"
                                    fillMode: Image.PreserveAspectCrop
                                }
                                LIcon {
                                    visible: tile.key === "weather-0"
                                    x: 144; y: 74; size: 31
                                    name: "bxs-time-five"
                                    color: Theme.colors.onDark
                                }
                                LIcon {
                                    visible: tile.key === "ultra-0"
                                    x: 144; y: 73; size: 31
                                    name: "eva-color-picker-fill"
                                    color: Theme.colors.onDark
                                }
                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    color: "transparent"
                                    border.width: root.bgPick === tile.key ? 3 : 1
                                    border.color: root.bgPick === tile.key ? Theme.colors.accent : "#1F000000"
                                }
                                MouseArea { anchors.fill: parent; onClicked: root.bgPick = tile.key }
                            }
                        }
                    }
                }
            }
        }
    }
}
