import QtQuick
import QtQuick.Layouts
import Lunaria.Ui

// Gallery of every Lunaria.Ui control, for visual checks.
Rectangle {
    color: Theme.colors.windowBg
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.space.xl
        spacing: Theme.space.l

        RowLayout {
            spacing: Theme.space.m
            LButton { text: "Default" }
            LButton { text: "Primary"; kind: "primary" }
            LButton { text: "Danger"; kind: "danger" }
            LButton { text: "Disabled"; enabled: false }
            LIconButton { iconSource: Qt.resolvedUrl("../../assets/icons/apps/files.png") }
            LIconButton { iconSource: Qt.resolvedUrl("../../assets/icons/apps/music.png"); }
            LToggle { checked: true }
            LToggle { }
            LPill { text: "Do not disturb" }
            LWindowControls { }
        }
        RowLayout {
            spacing: Theme.space.l
            LSlider { value: 0.6 }
            LSearchField { }
            LTabBar { model: ["World Clock", "Alarms", "Stopwatch"] }
        }
        RowLayout {
            spacing: Theme.space.l
            Layout.fillHeight: true
            LSidebar {
                Layout.preferredWidth: 180
                Layout.fillHeight: true
                LSidebarItem { text: "Recents"; icon: Qt.resolvedUrl("../../assets/icons/apps/files.png") }
                LSidebarItem { text: "Documents"; selected: true }
                LSidebarItem { text: "Red"; dotColor: Theme.colors.danger }
            }
            LCard {
                Layout.preferredWidth: 220
                Layout.fillHeight: true
                padding: 0
                Column {
                    anchors.fill: parent
                    LListItem { title: "Alarm"; subtitle: "07:00 weekdays"; trailing: [LToggle { checked: true }] }
                    LListItem { title: "Music"; subtitle: "Player"; icon: Qt.resolvedUrl("../../assets/icons/apps/music.png"); selected: true }
                }
            }
            LDialog {
                Layout.preferredWidth: 340
                title: "New Tag"
                message: "Name the tag you want to create."
                buttons: [LButton { text: "Cancel" }, LButton { text: "Create"; kind: "primary" }]
            }
        }
    }
}
