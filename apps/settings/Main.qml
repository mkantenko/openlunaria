import QtQuick
import QtQuick.Controls.Basic

ApplicationWindow {
    id: win
    width: 1160
    height: 760
    visible: true
    title: "Settings"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"

    Shell { anchors.fill: parent }
}
