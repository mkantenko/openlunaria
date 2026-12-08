import QtQuick
import Lunaria.Ui

// Static terminal pane: translucent dark body, JetBrains Mono, fixed prompt.
Item {
    Rectangle {
        anchors.fill: parent
        anchors.margins: Theme.space.s
        anchors.topMargin: 0
        radius: Theme.radius.control
        color: "#99202833"
        border.width: 1
        border.color: "#33FFFFFF"

        Text {
            x: Theme.space.m
            y: Theme.space.m
            text: "user@lunaria:/home/$"
            font.family: Theme.font.mono
            font.pixelSize: Theme.font.sizeS
            color: "#E6EDF3"
        }
        Rectangle {   // block cursor
            x: Theme.space.m + 21 * 7.3
            y: Theme.space.m
            width: 7; height: Theme.font.sizeS + 4
            color: "#E6EDF3"
            opacity: 0.8
        }
    }
}
