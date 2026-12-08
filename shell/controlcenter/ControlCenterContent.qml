import QtQuick
import Lunaria.Ui

// Control centre card (Figma "Control center", node 270:6). Pure content: the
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

    readonly property int pad: 12
    readonly property int gap: 8

    implicitWidth: 400
    implicitHeight: pad * 2 + 56 * 2 + gap * 3 + 44 * 2
    radius: Theme.radius.window
    color: "#E037424C"
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.08)

    Grid {
        id: tiles
        x: root.pad
        y: root.pad
        columns: 2
        spacing: root.gap
        readonly property real cell: (root.width - 2 * root.pad - root.gap) / 2

        CcTile {
            width: tiles.cell
            title: "Wi-Fi"
            subtitle: root.wifiEnabled ? root.wifiLabel : "Off"
            icon: Qt.resolvedUrl("icons/wifi.svg")
            active: root.wifiEnabled
            available: root.wifiAvailable
            onClicked: root.wifiToggled(!root.wifiEnabled)
        }
        CcTile {
            width: tiles.cell
            title: "Bluetooth"
            subtitle: root.btEnabled ? "On" : "Off"
            icon: Qt.resolvedUrl("icons/bluetooth.svg")
            active: root.btEnabled
            available: root.btAvailable
            onClicked: root.btToggled(!root.btEnabled)
        }
        CcTile {
            width: tiles.cell
            title: "Do Not Disturb"
            icon: Qt.resolvedUrl("icons/moon.svg")
            active: root.dnd
            onClicked: root.dndToggled(!root.dnd)
        }
        CcTile {
            width: tiles.cell
            title: "Airplane Mode"
            icon: Qt.resolvedUrl("icons/plane.svg")
            available: false
        }
    }
    Column {
        x: root.pad
        y: root.pad + tiles.height + root.gap
        width: root.width - 2 * root.pad
        spacing: root.gap
        CcSlider {
            width: parent.width
            icon: Qt.resolvedUrl("icons/brightness.svg")
            available: root.brightnessAvailable
            value: root.brightness
            onMoved: v => root.brightnessMoved(v)
        }
        CcSlider {
            width: parent.width
            icon: root.muted ? Qt.resolvedUrl("icons/volume-mute.svg") : Qt.resolvedUrl("icons/volume.svg")
            value: Math.min(1, root.volume)
            onMoved: v => root.volumeMoved(v)
            onIconClicked: root.muteToggled()
        }
    }
}
