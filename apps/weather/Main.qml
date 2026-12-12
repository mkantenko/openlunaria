import QtQuick
import QtQuick.Controls.Basic

ApplicationWindow {
    width: 918
    height: 585
    visible: true
    title: "Weather"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"

    Shell { anchors.fill: parent }
}
