pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Power options card: four action tiles, then (for destructive actions) a confirmation step.
// Content only (previewable). `chosen` fires with the final action; `dismissed` on close/cancel.
Rectangle {
    id: root

    // "" shows the tile row; otherwise the action awaiting confirmation.
    property string confirming: ""
    property int currentIndex: 0

    signal chosen(string action)
    signal dismissed()

    readonly property var actions: [
        { id: "shutdown", label: "Shut down", icon: "icons/power.svg", confirm: true,
          title: "Prepare to power off?",
          text: "Your session will end, and all running applications will close. Please ensure all unsaved progress is secured.",
          button: "Shut Down" },
        { id: "restart", label: "Restart", icon: "icons/restart.svg", confirm: true,
          title: "Prepare to restart?",
          text: "Your session will end, and all running applications will close. Please ensure all unsaved progress is secured.",
          button: "Restart" },
        { id: "logout", label: "Log out", icon: "icons/logout.svg", confirm: true,
          title: "Log out?",
          text: "Your session will end, and all running applications will close. Please ensure all unsaved progress is secured.",
          button: "Log Out" },
        { id: "lock", label: "Lock screen", icon: "icons/lock.svg", confirm: false }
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

    implicitWidth: pending ? 380 : 756
    implicitHeight: pending ? confirmCol.implicitHeight + 2 * Theme.space.xl : 252
    radius: 24
    // Dark translucent panel (as in Figma); the compositor blurs behind it.
    color: "#D9111A24"
    border.width: 1
    border.color: "#26FFFFFF"

    // Tile row.
    Item {
        anchors.fill: parent
        visible: !root.pending

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: Theme.space.l
            text: "Power Options"
            color: "#FFFFFF"
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeM
            font.weight: Font.Medium
        }
        Rectangle {
            id: closeBtn
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Theme.space.m
            width: 28; height: 28; radius: 14
            color: closeArea.containsMouse ? "#40FFFFFF" : "#26FFFFFF"
            Image {
                anchors.centerIn: parent
                width: 14; height: 14
                source: "icons/close.svg"
                sourceSize: Qt.size(28, 28)
            }
            MouseArea {
                id: closeArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.dismissed()
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.space.xl
            spacing: Theme.space.m
            Repeater {
                model: root.actions
                delegate: Rectangle {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property bool selected: root.currentIndex === index
                    width: 168; height: 168
                    radius: Theme.radius.card
                    color: area.containsMouse ? "#26FFFFFF" : "transparent"
                    border.width: selected ? 2 : 0
                    border.color: "#B3FFFFFF"
                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 28
                        width: 80; height: 80
                        source: tile.modelData.icon
                        sourceSize: Qt.size(160, 160)
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Theme.space.l
                        text: tile.modelData.label
                        color: "#FFFFFF"
                        font.family: Theme.font.family
                        font.pixelSize: Theme.font.sizeS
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
    Column {
        id: confirmCol
        visible: !!root.pending
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.space.xl
        spacing: Theme.space.m

        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 56; height: 56
            source: "icons/warning.svg"
            sourceSize: Qt.size(112, 112)
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.pending ? root.pending.title : ""
            color: "#FFFFFF"
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeL
            font.weight: Font.DemiBold
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: root.pending ? root.pending.text : ""
            color: "#CCFFFFFF"
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeS
        }
        Rectangle {
            width: parent.width; height: 36
            radius: Theme.radius.control
            color: okArea.pressed ? Qt.darker(Theme.colors.accent, 1.15) : Theme.colors.accent
            Text {
                anchors.centerIn: parent
                text: root.pending ? root.pending.button : ""
                color: Theme.colors.accentText
                font.family: Theme.font.family
                font.pixelSize: Theme.font.sizeM
                font.weight: Font.Medium
            }
            MouseArea { id: okArea; anchors.fill: parent; onClicked: root.chosen(root.confirming) }
        }
        Rectangle {
            width: parent.width; height: 36
            radius: Theme.radius.control
            color: cancelArea.containsMouse ? "#26FFFFFF" : "transparent"
            border.width: 1
            border.color: "#80FFFFFF"
            Text {
                anchors.centerIn: parent
                text: "Cancel"
                color: "#FFFFFF"
                font.family: Theme.font.family
                font.pixelSize: Theme.font.sizeM
                font.weight: Font.Medium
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
