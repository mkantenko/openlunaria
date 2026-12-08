import QtQuick
import Lunaria.Ui

// Terminal pane (Figma 1173:4629): translucent #1E1E1E @0.5 body over the blurred wallpaper
// (the compositor supplies the blur for app_id lunaria-terminal), JetBrains Mono prompt.
Item {
    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: 5
        anchors.rightMargin: 5
        anchors.bottomMargin: 5
        radius: 13
        color: "#801E1E1E"

        Text {
            x: 17
            y: 15
            text: "user@lunaria:/home/$"
            font.family: Theme.font.mono
            font.pixelSize: 17
            lineHeight: 1.0
            color: "#FFFFFF"
        }
    }
}
