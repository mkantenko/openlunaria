pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Power options card (Figma 383:15) and its confirmation step (804:346).
// Content only (previewable). `chosen` fires with the final action; `dismissed` on close/cancel.
Rectangle {
    id: root

    // "" shows the tile row; otherwise the action awaiting confirmation.
    property string confirming: ""
    property int currentIndex: 0

    signal chosen(string action)
    signal dismissed()

    // Icon box is 129x129 in every tile; iconW/iconH/iconX/iconY place the glyph inside it.
    readonly property var actions: [
        { id: "shutdown", label: "Power Off", icon: Theme.icon("power-off"), tint: true, confirm: true,
          iconW: 96, iconH: 98, iconX: 16, iconY: 17,
          title: "Prepare to power off?",
          text: "Your session will end, and all running applications will close. Please ensure all unsaved progress is secured.",
          button: "Shut Down" },
        { id: "restart", label: "Restart", icon: Theme.icon("iconamoon-restart"), tint: true, confirm: true,
          iconW: 122, iconH: 122, iconX: 4, iconY: 3,
          title: "Prepare to restart?",
          text: "Your session will end, and all running applications will close. Please ensure all unsaved progress is secured.",
          button: "Restart" },
        { id: "logout", label: "Switch users", icon: Qt.resolvedUrl("icons/users.svg"), tint: true, confirm: true,
          iconW: 124, iconH: 124, iconX: 2, iconY: 6,
          title: "Switch users?",
          text: "Your session will end, and all running applications will close. Please ensure all unsaved progress is secured.",
          button: "Switch Users" },
        { id: "lock", label: "Lock Screen", icon: Qt.resolvedUrl("icons/lock-screen.svg"), tint: false, confirm: false,
          iconW: 112, iconH: 95, iconX: 8, iconY: 17 }
    ]
    readonly property var pending: {
        for (const a of actions) if (a.id === confirming) return a;
        return null;
    }

    function activate(i) {
        const a = actions[i];
        if (a.confirm) confirming = a.id;
        else chosen(a.id);
    }
    function _enter() { if (pending) chosen(pending.id); else activate(currentIndex); }
    function reset() { confirming = ""; currentIndex = 0; }
    function back() { if (confirming !== "") confirming = ""; else dismissed(); }

    focus: true
    Keys.onEscapePressed: back()
    Keys.onLeftPressed: if (!pending) currentIndex = (currentIndex + actions.length - 1) % actions.length
    Keys.onRightPressed: if (!pending) currentIndex = (currentIndex + 1) % actions.length
    Keys.onReturnPressed: root._enter()
    Keys.onEnterPressed: root._enter()

    implicitWidth: pending ? 465 : 744
    implicitHeight: pending ? 397 : 266
    radius: pending ? 27 : 32
    // Black glass; the compositor blurs what is behind it.
    color: Theme.colors.glassDark
    border.width: 1
    border.color: Theme.colors.glassStroke

    // Tile row.
    Item {
        anchors.fill: parent
        visible: !root.pending

        Text {
            x: 287
            y: 23
            width: 172
            horizontalAlignment: Text.AlignHCenter
            text: "Power Options"
            color: Theme.colors.onDark
            font.family: Theme.font.family
            font.pixelSize: 25
            font.weight: Theme.font.weightStrong
        }
        Rectangle {
            x: 683
            y: 14
            width: 49; height: 49; radius: 25
            color: closeArea.pressed ? "#000000" : closeArea.containsMouse ? "#2A2A2A" : "#151515"
            LIcon {
                anchors.centerIn: parent
                source: Qt.resolvedUrl("icons/cross.svg")
                size: 24
                color: Theme.colors.onDark
            }
            MouseArea {
                id: closeArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.dismissed()
            }
        }
        Row {
            x: 38
            y: 75
            spacing: 12
            Repeater {
                model: root.actions
                delegate: Item {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property bool selected: root.currentIndex === index
                    width: 159; height: 159

                    Rectangle {
                        anchors.fill: parent
                        radius: 12
                        color: area.containsMouse && !tile.selected ? "#1AFFFFFF" : "transparent"
                    }
                    // Selection: 4.5px ring drawn outside the tile.
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -4
                        radius: 16
                        color: "transparent"
                        border.width: 4
                        border.color: "#78FFFFFF"
                        visible: tile.selected
                    }
                    Item {
                        x: 15; y: 5
                        width: 129; height: 129
                        LIcon {
                            x: tile.modelData.iconX
                            y: tile.modelData.iconY
                            width: tile.modelData.iconW
                            height: tile.modelData.iconH
                            size: tile.modelData.iconW
                            source: tile.modelData.icon
                            color: tile.modelData.tint ? Theme.colors.onDark : "transparent"
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 134
                        text: tile.modelData.label
                        color: Theme.colors.onDark
                        font.family: Theme.font.family
                        font.pixelSize: 15
                        font.weight: Theme.font.weightRegular
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: root.currentIndex = tile.index
                        onClicked: root.activate(tile.index)
                    }
                }
            }
        }
    }

    // Confirmation step.
    Item {
        anchors.fill: parent
        visible: !!root.pending

        LIcon {
            x: 182; y: 19
            size: 100
            source: Qt.resolvedUrl("icons/famicons-warning.svg")
        }
        Text {
            x: 17; y: 136
            width: 431
            horizontalAlignment: Text.AlignHCenter
            text: root.pending ? root.pending.title : ""
            color: Theme.colors.onDark
            font.family: Theme.font.family
            font.pixelSize: 22
            font.weight: Theme.font.weightStrong
        }
        Text {
            x: 17; y: 181
            width: 431
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            lineHeightMode: Text.FixedHeight
            lineHeight: 24
            text: root.pending ? root.pending.text : ""
            color: Theme.colors.onDark
            font.family: Theme.font.family
            font.pixelSize: 18
            font.weight: Theme.font.weightMedium
        }
        Rectangle {
            x: 17; y: 270
            width: 431; height: 51
            radius: 10
            border.width: 1
            border.color: Theme.colors.glassTileStroke
            gradient: Gradient {
                GradientStop { position: 0; color: okArea.pressed ? "#0090E0" : okArea.containsMouse ? "#20B8FF" : "#00AAFF" }
                GradientStop { position: 1; color: okArea.pressed ? "#003A9F" : okArea.containsMouse ? "#0950D8" : "#0045C5" }
            }
            Text {
                anchors.centerIn: parent
                text: root.pending ? root.pending.button : ""
                color: Theme.colors.onDark
                font.family: Theme.font.family
                font.pixelSize: 18
                font.weight: Theme.font.weightMedium
            }
            MouseArea {
                id: okArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.chosen(root.confirming)
            }
        }
        Rectangle {
            x: 17; y: 333
            width: 431; height: 51
            radius: 10
            color: cancelArea.containsMouse ? "#1AFFFFFF" : "transparent"
            border.width: 2
            border.color: Theme.colors.onDarkMuted
            Text {
                anchors.centerIn: parent
                text: "Cancel"
                color: Theme.colors.onDarkMuted
                font.family: Theme.font.family
                font.pixelSize: 18
                font.weight: Theme.font.weightMedium
            }
            MouseArea {
                id: cancelArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.confirming = ""
            }
        }
    }
}
