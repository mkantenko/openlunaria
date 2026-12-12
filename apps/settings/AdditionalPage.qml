import QtQuick
import Lunaria.Ui

// Additional Settings (Figma 1149:1382, drawn 1.17x larger than 1:1 there).
Flickable {
    id: root
    anchors.fill: parent
    anchors.leftMargin: 22
    anchors.rightMargin: 30
    anchors.topMargin: 9
    contentWidth: width
    contentHeight: col.height + 24
    boundsBehavior: Flickable.StopAtBounds
    clip: true

    property bool autoScale: true
    property bool virtualRadius: true
    property bool blur: false
    property real scaleFactor: 0.8
    property real radiusValue: 1
    property real blurAlpha: 0.8
    property bool fontBlur: true

    function step(v: real, d: real): real { return Math.round(Math.max(0, Math.min(2, v + d)) * 10) / 10 }

    component Heading: Text {
        font.family: Theme.font.family
        font.pixelSize: 15
        font.weight: Theme.font.weight
        color: Theme.colors.text
    }
    component Label: Text {
        anchors.verticalCenter: parent.verticalCenter
        font.family: Theme.font.family
        font.pixelSize: 16
        font.weight: Theme.font.weight
        color: Theme.colors.text
    }
    component Switch: LToggle {
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
    }

    Column {
        id: col
        width: root.width
        spacing: 10

        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            text: "Here’s where you can tweak the UI in detail, like scaling it or turning off blur effects throughout the system."
            font.family: Theme.font.family
            font.pixelSize: 16
            font.weight: Theme.font.weight
            color: Theme.colors.textMuted
            lineHeight: 1.0
        }

        Column {
            width: parent.width
            spacing: 9
            Heading { text: "System Preferences" }
            SettingsRow {
                id: prefs
                chevron: false
                rowHeight: 96
                Item {
                    anchors.fill: parent
                    LIcon { x: 14; y: 14; size: 29; name: "fluent-scale-fit-16-filled"; color: Theme.colors.text }
                    Text {
                        x: 51; y: 14; height: 29
                        verticalAlignment: Text.AlignVCenter
                        text: "Auto-Set Scale Factor"
                        font.family: Theme.font.family; font.pixelSize: 16; font.weight: Theme.font.weight
                        color: Theme.colors.text
                    }
                    LToggle {
                        x: parent.width - width - 14; y: 14
                        checked: root.autoScale
                        onToggled: root.autoScale = checked
                    }
                    Text {
                        x: 14; y: 56; height: 32
                        verticalAlignment: Text.AlignVCenter
                        text: "Global UI Scale Factor"
                        font.family: Theme.font.family; font.pixelSize: 16; font.weight: Theme.font.weight
                        color: Theme.colors.text
                    }
                    Stepper {
                        x: parent.width - width - 14; y: 56
                        value: root.scaleFactor.toFixed(1)
                        onPlus: root.scaleFactor = root.step(root.scaleFactor, 0.1)
                        onMinus: root.scaleFactor = root.step(root.scaleFactor, -0.1)
                    }
                }
            }
        }

        Column {
            width: parent.width
            spacing: 9
            Heading { text: "Visual Effects" }
            Column {
                width: parent.width
                spacing: 11
                SettingsRow {
                    chevron: false
                    Item {
                        anchors.fill: parent
                        LIcon { x: 14; anchors.verticalCenter: parent.verticalCenter; size: 29; name: "iconmind-corner-radius-outline-bold"; color: Theme.colors.text }
                        Label { x: 51; text: "Virtual Radius" }
                        Switch { checked: root.virtualRadius; onToggled: root.virtualRadius = checked }
                        Stepper {
                            x: parent.width - width - 14 - 67 - 14
                            anchors.verticalCenter: parent.verticalCenter
                            value: root.radiusValue.toFixed(0)
                            onPlus: root.radiusValue = Math.min(8, root.radiusValue + 1)
                            onMinus: root.radiusValue = Math.max(0, root.radiusValue - 1)
                        }
                    }
                }
                SettingsRow {
                    chevron: false
                    Item {
                        anchors.fill: parent
                        LIcon { x: 14; anchors.verticalCenter: parent.verticalCenter; size: 29; name: "fluent-blur-16-filled"; color: Theme.colors.text }
                        Label { x: 51; text: "Enable Blur Effects" }
                        Switch { checked: root.blur; onToggled: root.blur = checked }
                        Stepper {
                            x: parent.width - width - 14 - 67 - 14
                            anchors.verticalCenter: parent.verticalCenter
                            opacity: 0.5
                            value: "0.2"
                        }
                    }
                }
                SettingsRow {
                    chevron: false
                    Item {
                        anchors.fill: parent
                        LIcon { x: 14; anchors.verticalCenter: parent.verticalCenter; size: 29; name: "fluent-blur-16-filled"; color: Theme.colors.textMuted }
                        Label { x: 51; text: "Blur Alpha" }
                        Stepper {
                            x: parent.width - width - 14
                            anchors.verticalCenter: parent.verticalCenter
                            value: root.blurAlpha.toFixed(1)
                            onPlus: root.blurAlpha = root.step(root.blurAlpha, 0.1)
                            onMinus: root.blurAlpha = root.step(root.blurAlpha, -0.1)
                        }
                    }
                }
            }
        }

        Column {
            width: parent.width
            spacing: 9
            Heading { text: "Font Configurations" }
            SettingsRow {
                chevron: false
                Item {
                    anchors.fill: parent
                    Label { x: 14; text: "Blur Alpha" }
                    Switch { checked: root.fontBlur; onToggled: root.fontBlur = checked }
                }
            }
        }
    }
}
