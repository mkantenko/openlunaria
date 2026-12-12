pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Taskbar visuals only (no services). Fed by Taskbar.qml; previewable offscreen.
// Figma 248:283 / 729:599: a floating 82px glass bar, 15px from the screen edges.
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
    property string timeText: "14:23"
    property string dateText: "Mon 15"
    property bool dnd: false
    property bool mediaVisible: false
    property bool mediaPlaying: false
    property string mediaTitle: ""
    property url mediaArt                // album art for the media pill
    property bool recording: false
    property string recordingText: ""
    property string timerText: ""

    signal launcherClicked
    signal entryClicked(var entry)
    signal entryHovered(var entry, real centerX)
    signal entryUnhovered
    signal layoutClicked
    signal statusClicked
    signal clockClicked
    signal mediaClicked
    signal dndClicked

    // Space drawn around the bar inside this item (0 when the window supplies it).
    property int margin: Theme.size.taskbarMargin
    readonly property int barHeight: Theme.size.taskbarHeight
    implicitHeight: barHeight + margin
    implicitWidth: 1824

    // Rectangle of entry `index` in this item's coordinates.
    function entryRect(index) {
        const it = repeater.itemAt(index)
        if (!it) return Qt.rect(0, 0, 0, 0)
        const p = it.mapToItem(root, 0, 0)
        return Qt.rect(p.x, p.y, it.width, it.height)
    }

    // Activity pill (DND, recording, media, timer): 40px, tinted glow rising from the bottom edge.
    component ActivityPill: Item {
        id: pill
        property string text
        property url iconSource
        property url artSource
        property color glow: "#C8202A"
        property bool interactive: false
        signal clicked
        implicitHeight: 40
        implicitWidth: Math.min(row.implicitWidth + 2 * 8, 170)

        Rectangle {
            anchors.fill: parent
            radius: Theme.radius.taskbar
            color: Qt.rgba(0x14 / 255, 0x1A / 255, 0x48 / 255, 0.20)
        }
        Rectangle {
            anchors.fill: parent
            radius: Theme.radius.taskbar
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(pill.glow.r * 0.2, pill.glow.g * 0.2, pill.glow.b * 0.2, 0.40) }
                GradientStop { position: 1.0; color: Qt.rgba(pill.glow.r, pill.glow.g, pill.glow.b, 0.62) }
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: Theme.radius.taskbar
            color: "transparent"
            border.width: 1
            border.color: Theme.colors.glassTileStroke
        }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 7
            LIcon {
                visible: pill.iconSource.toString() !== ""
                anchors.verticalCenter: parent.verticalCenter
                size: 26
                source: pill.iconSource
                color: Theme.colors.onDark
            }
            Rectangle {
                visible: pill.artSource.toString() !== ""
                anchors.verticalCenter: parent.verticalCenter
                width: 26; height: 26; radius: 6
                color: "#33000000"
                clip: true
                Image {
                    anchors.fill: parent
                    source: pill.artSource
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
                Rectangle {
                    anchors.fill: parent; radius: 6; color: "transparent"
                    border.width: 1; border.color: "#96000000"
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 170 - 2 * 8 - (pill.iconSource.toString() !== "" || pill.artSource.toString() !== "" ? 33 : 0))
                text: pill.text
                elide: Text.ElideRight
                color: Theme.colors.onDark
                font.family: Theme.font.family
                font.pixelSize: 18
                font.weight: Theme.font.weightMedium
            }
        }
        MouseArea { anchors.fill: parent; enabled: pill.interactive; onClicked: pill.clicked() }
    }

    Rectangle {
        id: bar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: root.margin
        anchors.rightMargin: root.margin
        anchors.bottomMargin: root.margin
        height: root.barHeight
        radius: Theme.radius.taskbar
        color: Theme.colors.taskbarBg
    }

    // ---- left: launcher, divider, apps ----
    Row {
        id: left
        anchors.left: bar.left
        anchors.leftMargin: Theme.size.taskbarPad
        anchors.verticalCenter: bar.verticalCenter
        spacing: 20

        Item {
            width: Theme.size.taskbarIcon; height: Theme.size.taskbarIcon
            anchors.verticalCenter: parent.verticalCenter
            Image {
                anchors.fill: parent
                source: Theme.assets + "/icons/apps/launcher.png"
                sourceSize: Qt.size(Theme.size.taskbarIcon * 2, Theme.size.taskbarIcon * 2)
                fillMode: Image.PreserveAspectFit
                smooth: true; mipmap: true
                scale: launcherMouse.pressed ? 0.94 : 1
                Behavior on scale { NumberAnimation { duration: Theme.motion.fast; easing.type: Theme.motion.easing } }
            }
            MouseArea {
                id: launcherMouse
                anchors.fill: parent; hoverEnabled: true
                onClicked: root.launcherClicked()
            }
        }

        Rectangle {
            width: 2.5; height: 19
            radius: 1.25
            anchors.verticalCenter: parent.verticalCenter
            color: "#FFFFFF"
        }

        Row {
            spacing: Theme.size.taskbarIconGap
            anchors.verticalCenter: parent.verticalCenter
            Repeater {
                id: repeater
                model: root.entries
                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    width: Theme.size.taskbarIcon; height: Theme.size.taskbarIcon

                    // hover plate: 74x74, white@0.10 with a white@0.10 inside stroke
                    Rectangle {
                        anchors.centerIn: parent
                        width: 74; height: 74
                        radius: 12
                        color: Qt.rgba(1, 1, 1, appMouse.pressed ? 0.16 : 0.10)
                        border.width: 2
                        border.color: Qt.rgba(1, 1, 1, 0.10)
                        opacity: appMouse.containsMouse ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.motion.fast } }
                    }
                    Image {
                        anchors.centerIn: parent
                        width: 52; height: 52   // the exported app PNGs carry less padding than the Figma rasters
                        source: cell.modelData.icon
                        sourceSize: Qt.size(Theme.size.taskbarIcon * 2, Theme.size.taskbarIcon * 2)
                        fillMode: Image.PreserveAspectFit
                        smooth: true; mipmap: true
                        scale: appMouse.pressed ? 0.94 : 1
                        Behavior on scale { NumberAnimation { duration: Theme.motion.fast; easing.type: Theme.motion.easing } }
                    }
                    // state indicator at the bar's bottom edge: minimized/background = 7px dot @0.7,
                    // opened = 36x5 pill, not running = nothing
                    Rectangle {
                        visible: cell.modelData.running
                        readonly property bool dot: cell.modelData.minimized || !cell.modelData.active
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: cell.height + (root.barHeight - cell.height) / 2 - height - (dot ? 1.6 : 0)
                        width: dot ? 7 : 36
                        height: dot ? 7 : 5
                        radius: height / 2
                        color: "#FFFFFF"
                        opacity: dot ? 0.7 : 1
                        Behavior on width { NumberAnimation { duration: Theme.motion.fast; easing.type: Theme.motion.easing } }
                        Behavior on height { NumberAnimation { duration: Theme.motion.fast; easing.type: Theme.motion.easing } }
                    }
                    MouseArea {
                        id: appMouse
                        anchors.fill: parent
                        anchors.margins: -8
                        hoverEnabled: true
                        onClicked: root.entryClicked(cell.modelData)
                        onEntered: root.entryHovered(cell.modelData, cell.mapToItem(root, cell.width / 2, 0).x)
                        onExited: root.entryUnhovered()
                    }
                }
            }
        }
    }

    // ---- right: activities, status pill, date + time ----
    Row {
        id: right
        anchors.right: bar.right
        anchors.rightMargin: 20
        anchors.verticalCenter: bar.verticalCenter
        spacing: 15

        // activity pills
        Row {
            spacing: 7
            anchors.verticalCenter: parent.verticalCenter
            ActivityPill {
                visible: root.recording
                text: root.recordingText
                iconSource: Theme.icon("fluent-record-12-regular")
                glow: "#E02828"
            }
            ActivityPill {
                visible: root.timerText !== ""
                text: root.timerText
                iconSource: Theme.icon("lucide-timer")
                glow: "#0F4FD0"
            }
            ActivityPill {
                visible: root.mediaVisible
                text: root.mediaTitle
                artSource: root.mediaArt.toString() !== "" ? root.mediaArt : Theme.assets + "/icons/apps/music.png"
                glow: "#2FAE1C"
                interactive: true
                onClicked: root.mediaClicked()
            }
            ActivityPill {
                visible: root.dnd
                text: "Do not Disturb"
                iconSource: Theme.icon("ic-round-do-not-disturb-on")
                glow: "#C8202A"
                interactive: true
                onClicked: root.dndClicked()
            }
        }

        // keyboard layout (not in the Figma frames; kept as plain type so switching still works)
        Item {
            visible: root.layoutShort !== ""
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
                font.pixelSize: 18
                font.weight: Theme.font.weightStrong
            }
            MouseArea { id: layoutMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.layoutClicked() }
        }

        // status pill: wifi, volume, battery + percent
        Item {
            width: statusRow.implicitWidth + 2 * 15; height: 40
            anchors.verticalCenter: parent.verticalCenter
            Rectangle {
                anchors.fill: parent
                radius: Theme.radius.taskbar
                color: Qt.rgba(1, 1, 1, statusMouse.pressed ? 0.12 : statusMouse.containsMouse ? 0.07 : 0.0)
                border.width: 1
                border.color: Theme.colors.glassTileStroke
            }
            Row {
                id: statusRow
                anchors.centerIn: parent
                spacing: 11
                LIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 21
                    name: "material-symbols-wifi-rounded"
                    color: Theme.colors.onDark
                    opacity: root.wifiConnected ? 1 : 0.5
                }
                LIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 24
                    name: root.muted || root.volume <= 0 ? "gravity-ui-volume-low-fill"
                        : root.volume < 0.5 ? "gravity-ui-volume-low-fill" : "gravity-ui-volume-fill"
                    color: Theme.colors.onDark
                    opacity: root.muted ? 0.5 : 1
                }
                Row {
                    visible: root.batteryPercent >= 0
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    LIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 21
                        name: "majesticons-battery"
                        color: Theme.colors.onDark
                        rotation: -90   // the Figma frame is rotated: terminal up
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.batteryPercent + "%"
                        color: Theme.colors.onDark
                        font.family: Theme.font.family
                        font.pixelSize: 18
                        font.weight: Theme.font.weightMedium
                    }
                }
            }
            MouseArea { id: statusMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.statusClicked() }
        }

        // date + time, one line: "Mon 15  14:23"
        Item {
            width: clockText.implicitWidth; height: 40
            anchors.verticalCenter: parent.verticalCenter
            Text {
                id: clockText
                anchors.verticalCenter: parent.verticalCenter
                text: root.dateText + "  " + root.timeText
                color: Theme.colors.onDark
                font.family: Theme.font.family
                font.pixelSize: 18
                font.weight: Theme.font.weightStrong
            }
            MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: root.clockClicked() }
        }
    }
}
