pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import Lunaria.Ui

// Taskbar visuals only (no services). Fed by Taskbar.qml; previewable offscreen.
Item {
    id: root

    // entries: [{ appId, name, icon (url), running, minimized, active }]
    property var entries: []
    property string layoutShort: "EN"
    property real volume: 0.5            // 0..1
    property bool muted: false
    property int batteryPercent: -1      // -1: no battery
    property bool charging: false
    property bool wifiConnected: true
    property string timeText: "15:46"
    property string dateText: "Mon 8 Dec"
    property bool dnd: false
    property bool mediaVisible: false
    property bool mediaPlaying: false
    property string mediaTitle: ""
    property bool recording: false       // placeholders, shown only when true
    property string timerText: ""
    // Icon urls are supplied by Taskbar.qml (Quickshell.iconPath); empty hides the glyph.
    property url wifiIcon
    property url volumeIcon
    property url batteryIcon
    property url mediaIcon

    signal launcherClicked
    signal entryClicked(var entry)
    signal entryHovered(var entry, real centerX)
    signal entryUnhovered
    signal layoutClicked
    signal statusClicked
    signal clockClicked
    signal mediaClicked
    signal dndClicked

    implicitHeight: 56
    implicitWidth: 960

    // Rectangle of entry `index` in this item's coordinates.
    function entryRect(index) {
        const it = repeater.itemAt(index)
        if (!it) return Qt.rect(0, 0, 0, 0)
        const p = it.mapToItem(root, 0, 0)
        return Qt.rect(p.x, p.y, it.width, it.height)
    }

    readonly property int iconSize: 36

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(Theme.colors.taskbarBg.r, Theme.colors.taskbarBg.g, Theme.colors.taskbarBg.b, 0.72)
    }

    // ---- left: launcher, divider, apps ----
    Row {
        id: left
        anchors.left: parent.left
        anchors.leftMargin: Theme.space.l
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.space.s

        Item {
            width: root.iconSize + 8; height: root.iconSize + 8
            anchors.verticalCenter: parent.verticalCenter
            Shape {
                anchors.centerIn: parent
                width: 28; height: 28
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: Theme.colors.taskbarText
                    strokeColor: "transparent"
                    // crescent moon
                    PathSvg { path: "M 15 2 A 12 12 0 1 0 26 19 A 10 10 0 0 1 15 2 Z" }
                }
                ShapePath {
                    fillColor: Theme.colors.taskbarText
                    strokeColor: "transparent"
                    // sparkle
                    PathSvg { path: "M 21 8 L 22.4 11.6 L 26 13 L 22.4 14.4 L 21 18 L 19.6 14.4 L 16 13 L 19.6 11.6 Z" }
                }
            }
            Rectangle {
                anchors.fill: parent; radius: Theme.radius.control
                color: Qt.rgba(1, 1, 1, launcherMouse.pressed ? 0.18 : launcherMouse.containsMouse ? 0.10 : 0)
            }
            MouseArea {
                id: launcherMouse
                anchors.fill: parent; hoverEnabled: true
                onClicked: root.launcherClicked()
            }
        }

        Rectangle {
            width: 1; height: 24
            anchors.verticalCenter: parent.verticalCenter
            color: Qt.rgba(1, 1, 1, 0.55)
        }

        Row {
            spacing: 4
            anchors.verticalCenter: parent.verticalCenter
            Repeater {
                id: repeater
                model: root.entries
                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    width: root.iconSize + 12
                    height: root.height

                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width - 2; height: root.iconSize + 10
                        radius: Theme.radius.control
                        color: Qt.rgba(1, 1, 1, cell.modelData.active ? 0.16
                            : appMouse.pressed ? 0.14 : appMouse.containsMouse ? 0.09 : 0)
                        Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
                    }
                    Image {
                        id: appIcon
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -2
                        width: root.iconSize; height: root.iconSize
                        source: cell.modelData.icon
                        sourceSize: Qt.size(root.iconSize * 2, root.iconSize * 2)
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        opacity: cell.modelData.minimized ? 0.55 : 1
                        scale: appMouse.pressed ? 0.92 : 1
                        Behavior on scale { NumberAnimation { duration: Theme.motion.fast; easing.type: Theme.motion.easing } }
                        Behavior on opacity { NumberAnimation { duration: Theme.motion.normal } }
                    }
                    // state indicator: none = not running, dot = background/minimized, pill = open
                    Rectangle {
                        visible: cell.modelData.running
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 3
                        height: 3
                        width: cell.modelData.active ? 14 : 3
                        radius: 2
                        color: Theme.colors.taskbarText
                        opacity: cell.modelData.minimized ? 0.5 : 1
                        Behavior on width { NumberAnimation { duration: Theme.motion.fast; easing.type: Theme.motion.easing } }
                    }
                    MouseArea {
                        id: appMouse
                        anchors.fill: parent; hoverEnabled: true
                        onClicked: root.entryClicked(cell.modelData)
                        onEntered: root.entryHovered(cell.modelData, cell.mapToItem(root, cell.width / 2, 0).x)
                        onExited: root.entryUnhovered()
                    }
                }
            }
        }
    }

    // ---- right: activities, status, clock ----
    Row {
        id: right
        anchors.right: parent.right
        anchors.rightMargin: Theme.space.l
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.space.m

        // activities pills
        Row {
            spacing: Theme.space.s
            anchors.verticalCenter: parent.verticalCenter
            LPill {
                visible: root.recording
                text: "Recording"
                fg: "#FFFFFF"
                color: Theme.colors.danger
            }
            LPill {
                visible: root.timerText !== ""
                text: root.timerText
                fg: "#FFFFFF"
                color: Qt.rgba(1, 1, 1, 0.18)
            }
            LPill {
                visible: root.mediaVisible
                text: root.mediaTitle.length > 28 ? root.mediaTitle.slice(0, 27) + "…" : root.mediaTitle
                icon: root.mediaIcon
                fg: "#FFFFFF"
                color: Qt.rgba(1, 1, 1, 0.18)
                interactive: true
                onClicked: root.mediaClicked()
            }
            LPill {
                visible: root.dnd
                text: "Do Not Disturb"
                fg: "#FFFFFF"
                color: Qt.rgba(1, 1, 1, 0.18)
                interactive: true
                onClicked: root.dndClicked()
            }
        }

        // keyboard layout
        Item {
            width: layoutText.implicitWidth + 16; height: 28
            anchors.verticalCenter: parent.verticalCenter
            Rectangle {
                anchors.fill: parent; radius: Theme.radius.small
                color: Qt.rgba(1, 1, 1, layoutMouse.pressed ? 0.2 : layoutMouse.containsMouse ? 0.12 : 0.0)
            }
            Text {
                id: layoutText
                anchors.centerIn: parent
                text: root.layoutShort
                color: Theme.colors.taskbarText
                font.family: Theme.font.family
                font.pixelSize: Theme.font.sizeS
                font.weight: Font.DemiBold
            }
            MouseArea { id: layoutMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.layoutClicked() }
        }

        // status area: wifi, volume, battery
        Item {
            width: statusRow.implicitWidth + 16; height: 32
            anchors.verticalCenter: parent.verticalCenter
            Rectangle {
                anchors.fill: parent; radius: Theme.radius.control
                color: Qt.rgba(1, 1, 1, statusMouse.pressed ? 0.2 : statusMouse.containsMouse ? 0.12 : 0.0)
            }
            Row {
                id: statusRow
                anchors.centerIn: parent
                spacing: Theme.space.m
                LIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 18
                    color: Theme.colors.taskbarText
                    opacity: root.wifiConnected ? 1 : 0.5
                    source: root.wifiIcon
                }
                LIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 18
                    color: Theme.colors.taskbarText
                    source: root.volumeIcon
                }
                Row {
                    visible: root.batteryPercent >= 0
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    LIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 18
                        color: Theme.colors.taskbarText
                        source: root.batteryIcon
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.batteryPercent + "%"
                        color: Theme.colors.taskbarText
                        font.family: Theme.font.family
                        font.pixelSize: Theme.font.sizeS
                    }
                }
            }
            MouseArea { id: statusMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.statusClicked() }
        }

        // date + time
        Item {
            width: clockCol.implicitWidth + 16; height: 40
            anchors.verticalCenter: parent.verticalCenter
            Rectangle {
                anchors.fill: parent; radius: Theme.radius.control
                color: Qt.rgba(1, 1, 1, clockMouse.pressed ? 0.2 : clockMouse.containsMouse ? 0.12 : 0.0)
            }
            Column {
                id: clockCol
                anchors.centerIn: parent
                Text {
                    anchors.right: parent.right
                    text: root.timeText
                    color: Theme.colors.taskbarText
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.sizeM
                    font.weight: Font.DemiBold
                }
                Text {
                    anchors.right: parent.right
                    text: root.dateText
                    color: Qt.rgba(1, 1, 1, 0.75)
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.sizeXs
                }
            }
            MouseArea { id: clockMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.clockClicked() }
        }
    }
}
