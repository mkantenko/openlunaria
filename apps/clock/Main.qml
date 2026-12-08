pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import Lunaria.Ui

// Clock window, Figma 1173:4069 (826x585, 217px sidebar with the app name on top).
ApplicationWindow {
    id: win
    visible: true
    width: 826
    height: 585
    minimumWidth: 640
    minimumHeight: 420
    title: "Clock"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"

    property int page: 0

    AppWindowFrame {
        anchors.fill: parent
        title: ""
        sidebarWidth: 217
        sidebar: Component {
            // the frame pads its sidebar by 18px, Figma by 12px (rows then sit 14px from the right edge)
            Item {
                Item {
                    x: -18
                    y: -18
                    width: parent.width + 36
                    height: parent.height + 36
                    Text {
                        x: 12
                        y: 12
                        text: "Clock"
                        font.family: Theme.font.family
                        font.pixelSize: 21
                        font.weight: Theme.font.weightStrong
                        color: Theme.colors.text
                    }
                    Column {
                        x: 12
                        y: 55
                        width: parent.width - 26
                        spacing: 10
                        Repeater {
                            model: [
                                { t: "World Clock", i: "lucide-globe-2" },
                                { t: "Alarms", i: "lucide-alarm-clock" },
                                { t: "Stopwatch", i: "lucide-timer" },
                                { t: "Timers", i: "lucide-hourglass" }
                            ]
                            Item {
                                id: row
                                required property var modelData
                                required property int index
                                readonly property bool selected: win.page === index
                                width: parent.width
                                height: 41
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 12
                                    color: row.selected ? Theme.colors.accent
                                        : area.containsMouse ? Theme.colors.surfaceAlt : "transparent"
                                    border.width: row.selected ? 1 : 0
                                    border.color: Theme.colors.selectedStroke
                                }
                                LIcon {
                                    x: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: row.modelData.i
                                    size: 24
                                    color: row.selected ? Theme.colors.accentText : Theme.colors.text
                                }
                                Text {
                                    x: 45
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: row.modelData.t
                                    font.family: Theme.font.family
                                    font.pixelSize: 18
                                    font.weight: Theme.font.weight
                                    color: row.selected ? Theme.colors.accentText : Theme.colors.text
                                }
                                MouseArea {
                                    id: area
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: win.page = row.index
                                }
                            }
                        }
                    }
                }
            }
        }
        content: Component { Content { page: win.page } }
    }
}
