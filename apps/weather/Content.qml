pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Lunaria.Ui

// Sample forecast. Values are static per city. Sits 56px under the panel top (below the title
// bar), so the sky starts at y = -56. Figma 1149:43.
Item {
    id: root
    property string city: "Warsaw"
    readonly property var cities: ({
        "Warsaw": { t: 5, feel: 4, hi: 6, lo: 2, desc: "Partly Sunny", days: [["Sun", 5, 2, 0.25], ["Mon", 2, 4, 0.5], ["Tue", 1, 0, 0.1], ["Wed", 4, 6, 0.6], ["Thu", 3, 5, 0.4]] },
        "Berlin": { t: 7, feel: 5, hi: 8, lo: 3, desc: "Cloudy", days: [["Sun", 4, 3, 0.3], ["Mon", 3, 5, 0.5], ["Tue", 2, 1, 0.1], ["Wed", 5, 7, 0.7], ["Thu", 4, 6, 0.5]] },
        "Tokyo": { t: 14, feel: 13, hi: 16, lo: 9, desc: "Clear", days: [["Sun", 9, 14, 0.4], ["Mon", 10, 15, 0.5], ["Tue", 8, 13, 0.3], ["Wed", 11, 16, 0.6], ["Thu", 9, 15, 0.5]] }
    })
    readonly property var d: cities[city] ?? cities["Warsaw"]

    component Light: Text {
        font.family: Theme.font.family
        font.weight: Theme.font.weight
        color: Theme.colors.onDark
    }

    // sky ---------------------------------------------------------------------------------
    Item {
        id: sky
        y: -56
        width: parent.width
        height: 300
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: skyMask
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: "#0A8CE3" }
                GradientStop { position: 0.42; color: "#47A6FF" }
                GradientStop { position: 0.91; color: "#B4D8F6" }
                GradientStop { position: 1; color: "#DDE9EA" }
            }
        }
        // light rays
        Item {
            anchors.fill: parent
            opacity: 0.55
            layer.enabled: true
            layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 40 }
            Rectangle { x: 330; y: -120; width: 90; height: 520; rotation: 24; color: "#B8E0FF" }
            Rectangle { x: 410; y: -130; width: 130; height: 560; rotation: 24; color: "#9ED2FF" }
            Rectangle { x: 520; y: -120; width: 60; height: 520; rotation: 24; color: "#B8E0FF" }
        }
        Image {
            x: -219
            y: -59
            width: 578
            height: 278
            rotation: 2
            opacity: 0.9
            source: "images/clouds.png"
            fillMode: Image.PreserveAspectCrop
            smooth: true
        }
        Image {
            x: parent.width - 684 + 557
            y: -98
            width: 699
            height: 335
            source: "images/clouds.png"
            fillMode: Image.PreserveAspectCrop
            smooth: true
        }
    }
    Item {
        id: skyMask
        y: -56
        width: parent.width
        height: 300
        visible: false
        layer.enabled: true
        Rectangle {
            anchors.fill: parent
            topLeftRadius: Theme.radius.content
            topRightRadius: Theme.radius.content
            bottomLeftRadius: 22
            bottomRightRadius: 22
        }
    }

    Light {
        x: 0; y: -43; width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: root.city
        font.pixelSize: 21
        font.weight: Theme.font.weightStrong
        opacity: 0.85
    }
    Light {
        y: 18; width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: "Feels like " + root.d.feel + "°"
        font.pixelSize: 21
    }
    Light {
        y: 48; width: parent.width; height: 118
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: root.d.t + "°"
        font.pixelSize: 114
        font.weight: Theme.font.weightStrong
        font.letterSpacing: -6.8
    }
    Row {
        y: 181
        x: (parent.width - width) / 2
        spacing: 8
        Light { anchors.verticalCenter: parent.verticalCenter; text: root.d.desc; font.pixelSize: 21 }
        Image { anchors.verticalCenter: parent.verticalCenter; width: 27; height: 24; source: "images/sun-cloud.svg"; sourceSize: Qt.size(54, 48) }
    }
    Column {
        x: parent.width - 684 + 612
        y: 171
        spacing: 4
        Repeater {
            model: [{ up: true, v: root.d.hi }, { up: false, v: root.d.lo }]
            Row {
                id: hl
                required property var modelData
                spacing: 8
                opacity: 0.64
                LIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 16
                    name: "tabler-arrow-up"
                    rotation: hl.modelData.up ? 0 : 180
                    color: Theme.colors.onDark
                }
                Light { text: hl.modelData.v + "°"; font.pixelSize: 16 }
            }
        }
    }

    Rectangle {
        x: Theme.space.framePad
        y: -50
        width: Theme.size.titlePill
        height: Theme.size.titlePill
        radius: height / 2
        color: Theme.colors.surface
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#0D000000"
            shadowBlur: 0.5
            shadowOpacity: 1
        }
        LIcon { anchors.centerIn: parent; size: 24; name: "lucide-plus"; color: Theme.colors.text }
    }

    // forecast ----------------------------------------------------------------------------
    Rectangle {
        x: 17
        y: 263
        width: 274
        height: 237
        radius: 10
        color: Theme.colors.surface
        border.width: 1
        border.color: "#1A000000"
        Column {
            x: 0
            y: 22
            spacing: 13.5
            Repeater {
                model: root.d.days
                Item {
                    id: day
                    required property var modelData
                    required property int index
                    width: 274
                    height: 19
                    component Temp: Text {
                        y: 0
                        width: 18
                        horizontalAlignment: Text.AlignHCenter
                        font.family: Theme.font.family
                        font.pixelSize: 14
                        font.weight: Theme.font.weightRegular
                        color: "#000000"
                    }
                    Temp { x: 24; width: 43; horizontalAlignment: Text.AlignLeft; text: day.modelData[0] }
                    Image { x: 114; y: -1; width: 24; height: 20; source: "images/forecast-1.svg"; sourceSize: Qt.size(48, 40) }
                    Temp { x: 200; text: day.modelData[1] + "°" }
                    Rectangle {
                        id: track
                        readonly property real fillW: 35
                        readonly property real start: Math.max(0, Math.min(1, (day.modelData[3] - 0.1) / 0.4)) * (width - fillW)
                        x: 235; y: 7; width: 53; height: 6; radius: 3
                        color: "#1A000000"
                        Rectangle {
                            x: track.start
                            width: track.fillW
                            height: 6
                            radius: 3
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: "#FFE100" }
                                GradientStop { position: 1; color: "#FF9D00" }
                            }
                        }
                        Rectangle {
                            visible: day.index < 2
                            x: track.start + track.fillW * 0.45 - 3
                            width: 6
                            height: 6
                            radius: 3
                            color: "#000000"
                        }
                    }
                    Temp { x: 304; text: day.modelData[2] + "°" }
                }
            }
        }
    }
}
