pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic as C
import Lunaria.Ui

// New Tag dialog (Figma 233:116): name field, six colour swatches, Cancel / Create.
LDialog {
    id: root
    property string tagName: nameField.text
    property color tagColor: swatches[chosen]
    property int chosen: 0
    readonly property var swatches: ["#FF453A", "#FF9F0A", "#FFD60A", "#30D158", "#0A84FF", "#BF5AF2"]
    signal created(string name, color tagColor)
    signal cancelled

    title: "New Tag"

    C.TextField {
        id: nameField
        width: parent.width
        height: 61
        placeholderText: "Tag name"
        leftPadding: 17
        verticalAlignment: TextInput.AlignVCenter
        font.family: Theme.font.family
        font.pixelSize: Theme.font.sizeM
        font.weight: Theme.font.weight
        color: Theme.colors.text
        placeholderTextColor: Theme.colors.placeholder
        selectByMouse: true
        background: Rectangle {
            radius: 15
            color: Theme.colors.surfaceAlt
            border.width: 3
            border.color: Theme.colors.focusRing
        }
        onAccepted: if (text !== "") root.created(text, root.tagColor)
    }
    Row {
        spacing: 17
        Repeater {
            model: root.swatches
            Rectangle {
                id: swatch
                required property string modelData
                required property int index
                width: 37; height: 37; radius: 18.5
                color: modelData
                border.width: 3
                border.color: "#26000000"
                LIcon {
                    visible: root.chosen === swatch.index
                    anchors.centerIn: parent
                    name: "lucide-check"
                    size: 24
                    color: Theme.colors.accentText
                }
                TapHandler { onTapped: root.chosen = swatch.index }
            }
        }
    }

    buttons: [
        LButton {
            text: "Create"
            kind: "primary"
            enabled: nameField.text !== ""
            onClicked: root.created(nameField.text, root.tagColor)
        },
        LButton {
            text: "Cancel"
            onClicked: root.cancelled()
        }
    ]
}
