pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Clock pages. `page`: 0 World Clock, 1 Alarms, 2 Stopwatch, 3 Timers.
Item {
    id: root
    property int page: 0
    implicitWidth: 520
    implicitHeight: 420

    property var now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    component Card: Rectangle {
        radius: Theme.radius.card
        color: Theme.colors.surface
        border.width: 1
        border.color: Theme.colors.divider
    }

    // World clock
    Item {
        anchors.fill: parent
        visible: root.page === 0
        Text {
            id: dateText
            anchors.horizontalCenter: parent.horizontalCenter
            y: Theme.space.s
            text: Qt.formatDate(root.now, "dddd, MMMM d")
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeXs
            color: Theme.colors.textMuted
        }
        Text {
            id: bigTime
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: dateText.bottom
            text: Qt.formatTime(root.now, "hh:mm:ss")
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeXl
            color: Theme.colors.text
        }
        ListView {
            anchors.top: bigTime.bottom
            anchors.topMargin: Theme.space.m
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: Theme.space.l
            spacing: Theme.space.s
            clip: true
            model: [
                { city: "Kyiv", off: 0, note: "Local" },
                { city: "California", off: -10, note: "10 hours behind" },
                { city: "Tokyo", off: 7, note: "7 hours ahead" },
                { city: "London", off: -2, note: "2 hours behind" }
            ]
            delegate: Card {
                id: row
                required property var modelData
                width: ListView.view.width
                height: 64
                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.space.l
                    anchors.verticalCenter: parent.verticalCenter
                    Text { text: row.modelData.city; font.family: Theme.font.family; font.pixelSize: Theme.font.sizeXs; color: Theme.colors.textMuted }
                    Text {
                        text: Qt.formatTime(new Date(root.now.getTime() + row.modelData.off * 3600000), "hh:mm")
                        font.family: Theme.font.family; font.pixelSize: Theme.font.sizeL; color: Theme.colors.text
                    }
                    Text { text: row.modelData.note; font.family: Theme.font.family; font.pixelSize: Theme.font.sizeXs; color: Theme.colors.textMuted }
                }
            }
        }
    }

    // Alarms
    Column {
        visible: root.page === 1
        anchors.fill: parent
        anchors.margins: Theme.space.l
        spacing: Theme.space.s
        Repeater {
            model: [
                { time: "07:00", note: "Repeats every weekday", on: true },
                { time: "08:00", note: "Does not repeat", on: false }
            ]
            Card {
                id: alarm
                required property var modelData
                width: parent.width
                height: 64
                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.space.l
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        text: alarm.modelData.time
                        font.family: Theme.font.family; font.pixelSize: Theme.font.sizeL
                        color: alarm.modelData.on ? Theme.colors.text : Theme.colors.textMuted
                    }
                    Text { text: alarm.modelData.note; font.family: Theme.font.family; font.pixelSize: Theme.font.sizeXs; color: Theme.colors.textMuted }
                }
                LToggle {
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.space.l
                    anchors.verticalCenter: parent.verticalCenter
                    checked: alarm.modelData.on
                }
            }
        }
    }

    // Stopwatch
    Item {
        visible: root.page === 2
        anchors.fill: parent
        Rectangle {
            id: dial
            anchors.horizontalCenter: parent.horizontalCenter
            y: Theme.space.xl
            width: 120; height: 120; radius: 60
            color: Theme.colors.surface
            border.width: 3
            border.color: Theme.colors.textMuted
            Rectangle { x: 58; y: 12; width: 3; height: 48; radius: 1.5; color: Theme.colors.text }
            Rectangle { x: 52; y: 0; width: 16; height: 6; radius: 2; color: Theme.colors.textMuted }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: dial.bottom
            anchors.topMargin: Theme.space.l
            text: "00:00:00"
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeXl
            color: Theme.colors.textMuted
        }
        LButton {
            anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: Theme.space.l
            text: "Lap"; enabled: false
        }
        LButton {
            anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: Theme.space.l
            text: "Start"; kind: "primary"
        }
    }

    // Timers (empty state)
    Text {
        visible: root.page === 3
        anchors.centerIn: parent
        width: parent.width - 2 * Theme.space.xl
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: "Nothing here to be seen. Create a Timer to fill this space."
        font.family: Theme.font.family
        font.pixelSize: Theme.font.sizeS
        color: Theme.colors.textMuted
    }
}
