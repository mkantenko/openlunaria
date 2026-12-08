pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Lunaria.Ui

// Notes list (Figma 1173:3968): title + search, three pinned cards, then note rows.
// The host frame pads the sidebar by 18px; Notes uses 13/17, so this fills the whole
// panel and positions its own content (also lets the pinned row and list bleed to the edge).
Item {
    id: root
    property int current: -1
    signal picked(int index)

    readonly property var pinned: [
        { t: "Title", d: "Description or a placeholder hehenuhu" },
        { t: "Title", d: "Description or a placeholder hehenuhu" },
        { t: "Title", d: "Description or a placeholder hehenuhu" }
    ]
    readonly property var notes: [
        { t: "Title", d: "Description or something similar", emoji: true },
        { t: "Title", d: "This is a note without an emoji" },
        { t: "Dev Note", d: "“dude this concept is so unrealistic ..." },
        { t: "Design Update", d: "Revised the color palette for better ..." },
        { t: "Bug Fix", d: "Resolved login issue on mobile devices" },
        { t: "User Feedback", d: "Users requested more customization" }
    ]

    // the panel spans the whole sidebar, outside the host's 18px padding
    Item {
        id: panel
        x: -Theme.space.sidebarPad
        y: -Theme.space.sidebarPad
        width: root.width + 2 * Theme.space.sidebarPad
        height: root.height + 2 * Theme.space.sidebarPad
        clip: true

        component Card: Rectangle {
            color: Theme.colors.surface
            radius: 14
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: "#14000000"
                shadowBlur: 0.45
                shadowOpacity: 1
            }
        }

        Text {
            x: 13; y: 17
            text: "Notes"
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeM
            font.weight: Theme.font.weightStrong
            color: Theme.colors.text
        }
        LIcon {
            x: 267; y: 19
            name: "iconamoon-search-bold"
            size: 24
            color: Theme.colors.text
        }

        Row {
            id: pins
            x: 13; y: 60
            spacing: 7
            Repeater {
                model: root.pinned
                Card {
                    id: pin
                    required property var modelData
                    width: 108; height: 110
                    LIcon {
                        x: 12; y: 11
                        name: "material-symbols-computer-rounded"
                        size: 20
                        color: Theme.colors.text
                    }
                    Column {
                        x: 12; y: 37
                        width: 85
                        Text {
                            text: pin.modelData.t
                            font.family: Theme.font.family
                            font.pixelSize: 14
                            font.weight: Theme.font.weightBold
                            color: "black"
                        }
                        Text {
                            width: parent.width
                            text: pin.modelData.d
                            wrapMode: Text.Wrap
                            font.family: Theme.font.family
                            font.pixelSize: 12
                            font.weight: Theme.font.weight
                            color: "black"
                        }
                    }
                }
            }
        }

        Column {
            x: 13; y: 180
            width: 278
            spacing: 10
            Repeater {
                model: root.notes
                Card {
                    id: row
                    required property var modelData
                    required property int index
                    width: 278; height: 59
                    color: root.current === index ? Theme.colors.accent : Theme.colors.surface
                    LIcon {
                        visible: row.modelData.emoji === true
                        x: 14; y: 20
                        name: "material-symbols-computer-rounded"
                        size: 21
                        color: root.current === row.index ? Theme.colors.accentText : Theme.colors.text
                    }
                    Column {
                        x: row.modelData.emoji === true ? 46 : 14
                        y: 11
                        width: parent.width - x - 14
                        Text {
                            text: row.modelData.t
                            font.family: Theme.font.family
                            font.pixelSize: 15
                            font.weight: Theme.font.weightStrong
                            color: root.current === row.index ? Theme.colors.accentText : "black"
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: row.modelData.d
                            font.family: Theme.font.family
                            font.pixelSize: 13
                            font.weight: Theme.font.weight
                            color: root.current === row.index ? Theme.colors.onDarkMuted : "#80000000"
                        }
                    }
                    TapHandler { onTapped: root.picked(row.index) }
                }
            }
        }

        // new note
        Rectangle {
            x: 251; y: 517
            width: 44; height: 44; radius: 22
            color: Theme.colors.surface
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: "#2E000000"
                shadowBlur: 0.25
                shadowOpacity: 1
            }
            LIcon { anchors.centerIn: parent; name: "material-symbols-add-rounded"; size: 34; color: Theme.colors.text }
            TapHandler { onTapped: root.picked(-1) }
        }
    }
}
