pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Sample forecast. Values are static per city.
Item {
    id: root
    property string city: "Warsaw"
    readonly property var cities: ({
        "Warsaw": { t: 5, feel: 4, hi: 6, lo: 2, desc: "Partly Sunny", days: [["Sun", 3, 2, 0.2], ["Mon", 2, 4, 0.5], ["Tue", 1, 0, 0.1], ["Wed", 4, 6, 0.6], ["Thu", 3, 5, 0.4]] },
        "Berlin": { t: 7, feel: 5, hi: 8, lo: 3, desc: "Cloudy", days: [["Sun", 4, 3, 0.3], ["Mon", 3, 5, 0.5], ["Tue", 2, 1, 0.1], ["Wed", 5, 7, 0.7], ["Thu", 4, 6, 0.5]] },
        "Tokyo": { t: 14, feel: 13, hi: 16, lo: 9, desc: "Clear", days: [["Sun", 9, 14, 0.4], ["Mon", 10, 15, 0.5], ["Tue", 8, 13, 0.3], ["Wed", 11, 16, 0.6], ["Thu", 9, 15, 0.5]] }
    })
    readonly property var d: cities[city] ?? cities["Warsaw"]

    Column {
        anchors.fill: parent
        anchors.margins: Theme.space.m
        spacing: Theme.space.m

        Rectangle {
            width: parent.width
            height: 170
            radius: Theme.radius.card
            gradient: Gradient {
                GradientStop { position: 0; color: "#5FB3F5" }
                GradientStop { position: 1; color: "#C9E6FF" }
            }
            Column {
                anchors.centerIn: parent
                spacing: 2
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Feels like " + root.d.feel + "°"; color: "#E8F4FF"; font.family: Theme.font.family; font.pixelSize: Theme.font.sizeS }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.d.t + "°"; color: "#FFFFFF"; font.family: Theme.font.family; font.pixelSize: 56; font.weight: Font.Light }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.d.desc; color: "#FFFFFF"; font.family: Theme.font.family; font.pixelSize: Theme.font.sizeM }
            }
            Column {
                anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: Theme.space.l
                Text { text: "↑ " + root.d.hi + "°"; color: "#FFFFFF"; font.family: Theme.font.family; font.pixelSize: Theme.font.sizeS }
                Text { text: "↓ " + root.d.lo + "°"; color: "#FFFFFF"; font.family: Theme.font.family; font.pixelSize: Theme.font.sizeS }
            }
        }

        Rectangle {
            width: 300
            height: forecast.height + 2 * Theme.space.m
            radius: Theme.radius.card
            color: Theme.colors.surface
            border.width: 1
            border.color: Theme.colors.divider
            Column {
                id: forecast
                x: Theme.space.m; y: Theme.space.m
                width: parent.width - 2 * Theme.space.m
                spacing: Theme.space.s
                Repeater {
                    model: root.d.days
                    Item {
                        id: day
                        required property var modelData
                        width: forecast.width
                        height: 22
                        Text { text: day.modelData[0]; anchors.verticalCenter: parent.verticalCenter; font.family: Theme.font.family; font.pixelSize: Theme.font.sizeS; color: Theme.colors.text; width: 40 }
                        Text { x: 48; text: day.modelData[1] + "°"; anchors.verticalCenter: parent.verticalCenter; font.family: Theme.font.family; font.pixelSize: Theme.font.sizeS; color: Theme.colors.textMuted }
                        Rectangle {
                            x: 90; width: 120; height: 4; radius: 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.colors.divider
                            Rectangle { x: parent.width * 0.15; width: parent.width * day.modelData[3]; height: 4; radius: 2; color: Theme.colors.warning }
                        }
                        Text { anchors.right: parent.right; text: day.modelData[2] + "°"; anchors.verticalCenter: parent.verticalCenter; font.family: Theme.font.family; font.pixelSize: Theme.font.sizeS; color: Theme.colors.text }
                    }
                }
            }
        }
    }
}
