import QtQuick
import QtQuick.Controls.Basic

// Calculator window, Figma 1173:4533: 387x566 glass frame (radius 35, 5px pad), inner panel
// 376x555 (radius 29), 48px title bar with a round "more" button, centred title and a
// minimise/close pill, then the display and keypad 8px below it.
ApplicationWindow {
    id: win
    visible: true
    width: 387
    height: 566
    minimumWidth: width
    maximumWidth: width
    minimumHeight: height
    maximumHeight: height
    title: "Calculator"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"

    CalculatorFrame { anchors.fill: parent }
}
