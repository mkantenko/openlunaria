pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Lock Screen settings (Figma 1165:52 overview, 1166:370 clock style picker). The Figma frames
// are drawn 1.17x larger than 1:1; positions here are divided accordingly.
Item {
    id: root
    property bool editing: false
    property string clockStyle: "Classic"
    readonly property real cw: Math.min(width - 52, 646)

    readonly property var largeStyles: [
        { name: "Classic", kind: "classic" }, { name: "Stacked", kind: "stacked" },
        { name: "Text", kind: "text" }, { name: "One", kind: "one" }
    ]
    readonly property var smallStyles: [
        { name: "DM Sans", family: Theme.font.family, weight: Font.ExtraBold },
        { name: "Maderon", family: Theme.font.family, weight: Font.Black },
        { name: "Redaction", family: "serif", weight: Font.Bold },
        { name: "Azeret Mono", family: Theme.font.mono, weight: Font.Medium },
        { name: "Soyuz Grotesk", family: Theme.font.family, weight: Font.Black }
    ]

    component Caption: Text {
        wrapMode: Text.WordWrap
        font.family: Theme.font.family
        font.pixelSize: 16
        font.weight: Theme.font.weight
        color: Theme.colors.textMuted
    }
    component Shadowed: Text {
        font.family: Theme.font.family
        font.weight: Font.Bold
        font.letterSpacing: -0.02 * font.pixelSize
        color: "#E8F4FF"
    }

    Item {
        x: (parent.width - root.cw) / 2
        y: 9
        width: root.cw
        height: parent.height - 9

        ClippedCard {
            id: top
            x: (parent.width - width) / 2
            width: 430
            height: 204
            radius: 20

            // overview: small laptop
            Laptop {
                visible: !root.editing
                x: 79.5
                y: 14
                s: 271 / 318
                MouseArea { x: 11 * parent.s + 18 * parent.s; y: 14 * parent.s; width: 113 * parent.s; height: 63 * parent.s; onClicked: root.editing = true }
            }

            // clock style picker: big laptop cropped by the card
            Item {
                visible: root.editing
                anchors.fill: parent
                Laptop {
                    x: 68
                    y: 37
                    s: 1.6125
                    widgets: false
                }
                Item {
                    x: 68 + 18 * 1.6125 + 17
                    y: 37 + 4 * 1.6125
                    Shadowed { x: 0; y: 16; text: "Sunday, July 26"; font.pixelSize: 15 }
                    Shadowed { x: 0; y: 27; text: root.clockStyle === "Classic" ? "12:00" : "12:00"; font.pixelSize: 58 }
                }
                Rectangle {
                    x: 320
                    y: 155
                    width: 101
                    height: 41
                    radius: 13
                    border.width: 1.7
                    border.color: "#42FFFFFF"
                    gradient: Gradient {
                        GradientStop { position: 0; color: Theme.colors.accentTop }
                        GradientStop { position: 1; color: Theme.colors.accentBottom }
                    }
                    Row {
                        anchors.centerIn: parent
                        spacing: 9
                        LIcon { anchors.verticalCenter: parent.verticalCenter; size: 20; name: "at-icons-checkmark"; color: Theme.colors.accentText }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Done"
                            font.family: Theme.font.family
                            font.pixelSize: 18
                            font.weight: Theme.font.weight
                            color: Theme.colors.accentText
                        }
                    }
                    MouseArea { anchors.fill: parent; onClicked: root.editing = false }
                }
            }
        }

        // overview ------------------------------------------------------------------------
        Item {
            visible: !root.editing
            y: 224
            width: parent.width
            Caption {
                width: parent.width
                text: "Click each laptop component to customize its look and function, personalizing the device to match your style and preferences."
            }
            Column {
                x: 48
                y: 63
                spacing: 11
                ClippedCard {
                    width: 262
                    height: 170
                    radius: 14.5
                    Laptop { x: 49; y: -169; s: 1.384; lidTop: 16; lidBottom: 10; screenRadius: 9 }
                    Image { x: 90; y: 60; width: 75; height: 75; source: "images/hand-1.svg"; sourceSize: Qt.size(150, 150) }
                }
                Caption { width: 262; text: "Press the highlighted component." }
            }
            Column {
                x: 334
                y: 63
                spacing: 11
                ClippedCard {
                    width: 265
                    height: 170
                    radius: 14.5
                    Laptop { x: 24; y: 14; s: 0.678; movedClock: true }
                    Image { x: 136; y: 85; width: 60; height: 60; source: "images/hand-2.svg"; sourceSize: Qt.size(120, 120) }
                }
                Caption { width: 265; text: "Drag the clock to change its place." }
            }
        }

        // style picker ---------------------------------------------------------------------
        Rectangle {
            visible: root.editing
            x: 22
            y: 224
            width: 601
            height: 303
            radius: 32
            color: Theme.colors.surface

            component Tile: Item {
                id: tile
                property string name
                property real side: 111
                property bool selected: false
                default property alias content: slot.data
                signal clicked
                width: side
                height: side + 8 + 20
                Rectangle {
                    id: face
                    width: tile.side
                    height: tile.side
                    radius: tile.side * 0.162
                    border.width: 1.4
                    border.color: "#26FFFFFF"
                    gradient: Gradient {
                        GradientStop { position: 0; color: tile.selected ? "#6ECFFF" : "#C9062136" }
                        GradientStop { position: 1; color: tile.selected ? "#008CFF" : "#C9000000" }
                    }
                    Item { id: slot; anchors.fill: parent }
                }
                Text {
                    y: tile.side + 6
                    width: tile.width
                    horizontalAlignment: Text.AlignHCenter
                    text: tile.name
                    font.family: Theme.font.family
                    font.pixelSize: 16
                    font.weight: Theme.font.weight
                    color: Theme.colors.text
                }
                MouseArea { anchors.fill: parent; onClicked: tile.clicked() }
            }

            Repeater {
                model: root.largeStyles
                Tile {
                    id: big
                    required property var modelData
                    required property int index
                    x: 18 + index * 151
                    y: 16
                    name: modelData.name
                    selected: modelData.name === "Classic"
                    onClicked: root.clockStyle = modelData.name
                    Shadowed {
                        visible: big.modelData.kind === "classic"
                        anchors.centerIn: parent
                        text: "12:00"; font.pixelSize: 32
                    }
                    Shadowed {
                        visible: big.modelData.kind === "stacked"
                        anchors.centerIn: parent
                        horizontalAlignment: Text.AlignHCenter
                        text: "12\n00"; font.pixelSize: 41; lineHeight: 0.85
                    }
                    Shadowed {
                        visible: big.modelData.kind === "text"
                        anchors.centerIn: parent
                        horizontalAlignment: Text.AlignHCenter
                        text: "twelve\no’ clock"; font.pixelSize: 22; lineHeight: 0.86
                    }
                    Column {
                        visible: big.modelData.kind === "one"
                        anchors.centerIn: parent
                        Shadowed { anchors.horizontalCenter: parent.horizontalCenter; text: "Wednesday"; font.pixelSize: 11 }
                        Shadowed { anchors.horizontalCenter: parent.horizontalCenter; text: "12:00"; font.pixelSize: 32 }
                    }
                }
            }
            Repeater {
                model: root.smallStyles
                Tile {
                    id: small
                    required property var modelData
                    required property int index
                    x: 19 + index * 117.5
                    y: 168
                    side: 95
                    name: modelData.name
                    selected: modelData.name === "DM Sans"
                    onClicked: root.clockStyle = modelData.name
                    Text {
                        anchors.centerIn: parent
                        text: "12"
                        font.family: small.modelData.family
                        font.weight: small.modelData.weight
                        font.pixelSize: 51
                        font.letterSpacing: -1
                        color: "#E8F4FF"
                    }
                }
            }
        }
    }
}
