pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Files sidebar (Figma 248:305): Recents, Favorites, Tags. Tag rows show a 16px dot.
Item {
    id: root
    property string selected: "Documents"
    signal picked(string name)
    signal addTag

    readonly property string folderIcon: "material-symbols-folder-outline-rounded"

    LSidebar {
        anchors.fill: parent

        LSidebarItem {
            text: "Recents"
            iconName: "folder-recents"
            selected: root.selected === "Recents"
            onClicked: root.picked("Recents")
        }
        LSidebarItem { header: true; text: "Favorites" }
        Repeater {
            model: ["Applications", "Desktop", "Documents", "Folder 4"]
            LSidebarItem {
                required property string modelData
                text: modelData
                iconName: root.folderIcon
                selected: root.selected === modelData
                onClicked: root.picked(modelData)
            }
        }
        LSidebarItem { header: true; text: "Tags" }
        Repeater {
            model: [
                { name: "Random", color: "#F32F23" },
                { name: "Designs", color: "#F38800" },
                { name: "Photos", color: "#F2BF00" }
            ]
            LSidebarItem {
                required property var modelData
                text: modelData.name
                dotColor: modelData.color
                selected: root.selected === modelData.name
                onClicked: root.picked(modelData.name)
            }
        }
        LSidebarItem {
            text: "Add"
            dotColor: "#BDBDBD"
            onClicked: root.addTag()
        }
    }
}
