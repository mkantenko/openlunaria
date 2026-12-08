pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Lunaria.Ui

// Clock pages (Figma 1173:4069 world clock, 4177 alarms, 4273 stopwatch, 4443 timers).
// `page`: 0 World Clock, 1 Alarms, 2 Stopwatch, 3 Timers.
// The item fills the panel below the title bar. The "+ / edit" pill of the title bar is drawn
// here (y -50) because AppWindowFrame only offers a leading pill that is always visible.
Item {
    id: root
    property int page: 0
    implicitWidth: 592
    implicitHeight: 517

    property var now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    readonly property color muted: "#801C1C1C"

    component Label: Text {
        font.family: Theme.font.family
        font.weight: Theme.font.weight
        color: Theme.colors.text
    }

    // white card with the Figma drop shadow (r10, y1, #000 @0.11)
    component Card: Item {
        id: card
        default property alias content: face.data
        Rectangle { id: shadowSrc; anchors.fill: parent; radius: 16; visible: false }
        MultiEffect {
            anchors.fill: shadowSrc
            source: shadowSrc
            autoPaddingEnabled: true
            shadowEnabled: true
            shadowColor: "#1C000000"
            shadowBlur: 0.6
            shadowVerticalOffset: 1
        }
        Rectangle { id: face; anchors.fill: parent; radius: 16; color: Theme.colors.surface }
    }

    // title bar pill (white, round) with icon buttons
    component TitlePill: Rectangle {
        id: pill
        default property alias icons: row.data
        x: 6
        y: -50
        height: 43
        width: row.implicitWidth + 22
        radius: height / 2
        color: Theme.colors.surface
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 32
        }
    }

    TitlePill {
        visible: root.page !== 2
        LIcon { name: "lucide-plus"; size: 28; color: Theme.colors.text }
        LIcon { visible: root.page === 1 || root.page === 3; name: "lucide-edit-2"; size: 21; color: Theme.colors.text }
    }

    // World clock
    Item {
        anchors.fill: parent
        visible: root.page === 0
        Label {
            id: dateText
            anchors.horizontalCenter: parent.horizontalCenter
            y: 23
            text: Qt.formatDate(root.now, "dddd, MMMM d")
            font.pixelSize: 15
            color: root.muted
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 45
            text: Qt.formatTime(root.now, "hh:mm:ss")
            font.pixelSize: 56
        }
        Column {
            x: 14
            y: 135
            width: parent.width - 30
            spacing: 8
            Repeater {
                model: [
                    { city: "Istanbul", off: 1 },
                    { city: "California", off: -9 },
                    { city: "Tokyo", off: 7 },
                    { city: "London", off: 0 }
                ]
                Card {
                    id: row
                    required property var modelData
                    readonly property date when: new Date(root.now.getTime() + modelData.off * 3600000)
                    width: parent.width
                    height: 101
                    Label { x: 16; y: 9; text: row.modelData.city; font.pixelSize: 15; color: root.muted }
                    Label { x: 16; y: 28; text: Qt.formatTime(row.when, "hh:mm"); font.pixelSize: 32 }
                    Label {
                        x: 16
                        y: 68
                        font.pixelSize: 15
                        color: root.muted
                        text: Qt.formatDate(row.when, "dddd, MMMM d") + " ("
                            + (row.modelData.off === 0 ? "±0" : (row.modelData.off > 0 ? "+" : "−") + Math.abs(row.modelData.off)) + "hr)"
                    }
                }
            }
        }
    }

    // Alarms
    Column {
        visible: root.page === 1
        x: 30
        y: 17
        width: parent.width - 60
        spacing: 8
        Repeater {
            model: [
                { time: "07:00", note: "Repeats every weekday", on: true },
                { time: "08:00", note: "Does not repeat", on: false }
            ]
            Card {
                id: alarm
                required property var modelData
                width: parent.width
                height: 85
                Label {
                    x: 16; y: 9
                    text: alarm.modelData.time
                    font.pixelSize: 32
                    color: alarm.modelData.on ? Theme.colors.text : root.muted
                }
                Label { x: 16; y: 55; text: alarm.modelData.note; font.pixelSize: 15; color: root.muted }
                LToggle {
                    x: parent.width - width - 16
                    y: 28
                    checked: alarm.modelData.on
                }
            }
        }
    }

    // Stopwatch
    Item {
        visible: root.page === 2
        anchors.fill: parent
        Image {
            x: Math.round((parent.width - width) / 2)
            y: 17
            width: 188
            height: 208
            source: Qt.resolvedUrl("icons/stopwatch-dial.svg")
            sourceSize: Qt.size(376, 416)
            smooth: true
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 247
            font.pixelSize: 56
            textFormat: Text.StyledText
            text: "00:00<font color=\"#801C1C1C\">:00</font>"
        }
        component Btn: Rectangle {
            id: btn
            property string label
            property bool primary: false
            signal clicked
            width: primary ? 100 : 91
            height: 46
            radius: 11
            gradient: primary ? grad : null
            color: "transparent"
            border.width: primary ? 0 : 3
            border.color: Theme.colors.accentBottom
            opacity: primary ? (area.pressed ? 0.85 : 1) : 0.5
            Gradient {
                id: grad
                GradientStop { position: 0; color: Theme.colors.accentTop }
                GradientStop { position: 1; color: Theme.colors.accentBottom }
            }
            Label {
                anchors.centerIn: parent
                text: btn.label
                font.pixelSize: 16
                color: btn.primary ? Theme.colors.accentText : Theme.colors.accentBottom
            }
            MouseArea { id: area; anchors.fill: parent; onClicked: btn.clicked() }
        }
        Btn { x: 10; y: 462; label: "Lap" }
        Btn { x: parent.width - width - 9; y: 462; label: "Start"; primary: true }
    }

    // Timers (empty state)
    Label {
        visible: root.page === 3
        x: Math.round((parent.width - width) / 2)
        y: 205
        width: 338
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: "Nothing here to be seen. Create a Timer to fill this space."
        font.pixelSize: 19
        color: "#80000000"
    }
}
