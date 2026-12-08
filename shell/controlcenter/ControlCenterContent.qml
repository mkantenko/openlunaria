import QtQuick
import Lunaria.Ui

// Control centre card (Figma "Control center", menu 574:302 in 278:6). Pure content: the
// window wrapper (ControlCenter.qml) feeds it live data and handles signals.
Rectangle {
    id: root

    property bool wifiAvailable: true
    property bool wifiEnabled: true
    property string wifiLabel: ""
    property bool btAvailable: true
    property bool btEnabled: false
    property bool dnd: false
    property bool brightnessAvailable: true
    property real brightness: 0.5
    property real volume: 0.5
    property bool muted: false

    signal wifiToggled(bool on)
    signal btToggled(bool on)
    signal dndToggled(bool on)
    signal brightnessMoved(real value)
    signal volumeMoved(real value)
    signal muteToggled()

    implicitWidth: 460
    implicitHeight: 399
    radius: 24
    color: Theme.colors.glassDark
    border.width: 1.3
    border.color: Theme.colors.glassStroke

    Grid {
        x: 16
        y: 17
        columns: 2
        columnSpacing: 16
        rowSpacing: 15

        CcTile {
            title: "Wi-Fi"
            subtitle: root.wifiEnabled ? root.wifiLabel : "Off"
            iconName: "material-symbols-wifi-rounded"
            active: root.wifiEnabled
            available: root.wifiAvailable
            onClicked: root.wifiToggled(!root.wifiEnabled)
        }
        CcTile {
            title: "Bluetooth"
            icon: Qt.resolvedUrl("icons/bluetooth.svg")
            active: root.btEnabled
            available: root.btAvailable
            onClicked: root.btToggled(!root.btEnabled)
        }
        CcTile {
            title: "Airplane Mode"
            icon: Qt.resolvedUrl("icons/plane.svg")
            placeholder: true
        }
        CcTile {
            title: "Battery Saver"
            icon: Qt.resolvedUrl("icons/leaf.svg")
            placeholder: true
        }
    }
    CcSlider {
        x: 20
        y: 182
        iconName: "lucide-sun-medium"
        available: root.brightnessAvailable
        value: root.brightness
        onMoved: v => root.brightnessMoved(v)
    }
    CcSlider {
        x: 20
        y: 253
        icon: root.muted ? Qt.resolvedUrl("icons/volume-mute.svg") : ""
        iconName: root.muted ? "" : "lucide-volume-2"
        value: Math.min(1, root.volume)
        onMoved: v => root.volumeMoved(v)
        onIconClicked: root.muteToggled()
    }
    Rectangle {
        x: 22
        y: 324
        width: 416
        height: 2
        color: Theme.colors.glassTileStroke
    }

    // Bottom row: screenshot and Do Not Disturb round buttons, terminal | settings pill.
    component RoundButton: Rectangle {
        id: btn
        property string iconName
        property int iconSize: 24
        property bool active: false
        signal clicked()
        width: 40
        height: 40
        radius: 23
        color: "transparent"
        border.width: 0.9
        border.color: Theme.colors.glassTileStroke
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            opacity: btn.active ? 1 : 0
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.colors.accentTop }
                GradientStop { position: 1; color: Theme.colors.accentBottom }
            }
        }
        LIcon {
            anchors.centerIn: parent
            name: btn.iconName
            size: btn.iconSize
            color: Theme.colors.onDark
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }
    RoundButton {
        x: 20
        y: 342
        iconName: "fluent-screenshot-16-filled"
        iconSize: 29
    }
    RoundButton {
        x: 71
        y: 342
        iconName: "ic-round-do-disturb-on"
        active: root.dnd
        onClicked: root.dndToggled(!root.dnd)
    }
    Rectangle {
        x: 352
        y: 342
        width: 88
        height: 40
        radius: 23
        color: "transparent"
        border.width: 0.9
        border.color: Theme.colors.glassTileStroke
        LIcon {
            x: 13
            anchors.verticalCenter: parent.verticalCenter
            name: "boxicons-terminal-filled"
            size: 24
            color: Theme.colors.onDark
        }
        Rectangle {
            x: 43
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 19
            color: Theme.colors.onDark
        }
        LIcon {
            x: 51
            anchors.verticalCenter: parent.verticalCenter
            name: "lsicon-setting-filled"
            size: 24
            color: Theme.colors.onDark
        }
    }
}
