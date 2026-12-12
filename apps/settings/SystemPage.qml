import QtQuick

// System Info list (Figma 1149:233).
Item {
    id: root
    signal open(string name)

    Column {
        x: 26
        y: 9
        width: parent.width - 63
        spacing: 11
        SettingsRow { text: "About PC"; iconName: "akar-icons-info-fill"; onClicked: root.open("About PC") }
        SettingsRow { text: "Software Update"; iconName: "material-symbols-deployed-code-update-rounded"; onClicked: root.open("Software Update") }
        SettingsRow { text: "Factory Reset"; iconName: "icon-park-solid-install"; onClicked: root.open("Factory Reset") }
    }
}
