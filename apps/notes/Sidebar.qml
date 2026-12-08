pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

Item {
    id: root
    property int current: -1
    signal picked(int index)
    readonly property var pinned: [
        { t: "Title", d: "Description or something similar", c: "#1B232B" },
        { t: "Title", d: "Description or something similar", c: "#FF6A00" },
        { t: "Title", d: "Description or something similar", c: "#2F6FE4" }
    ]
    readonly property var notes: [
        { t: "Title", d: "Description or something similar" },
        { t: "Title", d: "This is a note without an email" },
        { t: "Dev Note", d: "\"Dude, this concept is so unrealistic ..." },
        { t: "Design Update", d: "Revised the color palette for better ..." },
        { t: "Bug Fix", d: "Resolved login issue on mobile devices" },
        { t: "User Feedback", d: "Users requested more customization" }
    ]

    Row {
        id: pins
        x: Theme.space.s; y: 0
        spacing: Theme.space.s
        Repeater {
            model: root.pinned
            Rectangle {
                required property var modelData
                width: 82; height: 76
                radius: Theme.radius.card
                color: Theme.colors.surface
                border.width: 1; border.color: Theme.colors.divider
                Rectangle { x: 10; y: 10; width: 10; height: 10; radius: 2; color: parent.modelData.c }
                Text {
                    x: 10; y: 26; width: parent.width - 16
                    text: parent.modelData.t; font.family: Theme.font.family; font.pixelSize: Theme.font.sizeXs; font.weight: Font.DemiBold; color: Theme.colors.text
                }
                Text {
                    x: 10; y: 40; width: parent.width - 16; height: 30
                    text: parent.modelData.d; wrapMode: Text.Wrap; elide: Text.ElideRight
                    font.family: Theme.font.family; font.pixelSize: 9; color: Theme.colors.textMuted
                }
            }
        }
    }
    ListView {
        anchors.top: pins.bottom
        anchors.topMargin: Theme.space.s
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.space.s
        anchors.rightMargin: Theme.space.s
        spacing: 6
        clip: true
        model: root.notes
        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            width: ListView.view.width
            height: 52
            radius: Theme.radius.card
            color: root.current === index ? Theme.colors.accent : Theme.colors.surface
            border.width: root.current === index ? 0 : 1
            border.color: Theme.colors.divider
            Column {
                anchors.verticalCenter: parent.verticalCenter
                x: Theme.space.m
                width: parent.width - 2 * Theme.space.m
                spacing: 2
                Text {
                    text: row.modelData.t; font.family: Theme.font.family; font.pixelSize: Theme.font.sizeS; font.weight: Font.DemiBold
                    color: root.current === row.index ? Theme.colors.accentText : Theme.colors.text
                }
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: row.modelData.d; font.family: Theme.font.family; font.pixelSize: Theme.font.sizeXs
                    color: root.current === row.index ? Theme.colors.accentText : Theme.colors.textMuted
                }
            }
            TapHandler { onTapped: root.picked(row.index) }
        }
    }
    LIconButton {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Theme.space.m
        width: 28; height: 28
        background: Rectangle { radius: 14; color: Theme.colors.surface; border.width: 1; border.color: Theme.colors.divider }
        contentItem: Text { text: "+"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: Theme.colors.text; font.pixelSize: Theme.font.sizeL }
    }
}
