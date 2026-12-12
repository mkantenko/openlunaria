pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Lunaria.Ui

// About PC (Figma 507:9). Values come from the system when the files are readable and
// fall back to the design copy otherwise.
Flickable {
    id: root
    anchors.fill: parent
    contentWidth: width
    contentHeight: 163 + 5 * 67 + 4 * 8 + 24
    boundsBehavior: Flickable.StopAtBounds
    clip: true

    property string deviceName: "desktop"
    property string osName: "lunariaOS 1.0.0"
    property string hardware: "QEMU Standard PC_i440FX + PIIX, 1996_"
    property string memory: "4.0 GiB"
    property string disk: "Unknown"

    function read(path: string): string {
        try {
            const x = new XMLHttpRequest()
            x.open("GET", "file://" + path, false)
            x.send()
            return x.status === 0 || x.status === 200 ? x.responseText.trim() : ""
        } catch (e) {
            return ""
        }
    }
    Component.onCompleted: {
        const host = read("/etc/hostname")
        if (host !== "") deviceName = host
        const model = read("/sys/devices/virtual/dmi/id/product_name")
        if (model !== "") hardware = model
        const mem = read("/proc/meminfo").match(/MemTotal:\s+(\d+) kB/)
        if (mem) memory = (parseInt(mem[1]) / 1048576).toFixed(1) + " GiB"
    }

    Image {
        x: (parent.width - width) / 2
        y: 14
        width: 381
        height: 123
        source: "images/about-logo.png"
        smooth: true
        mipmap: true
    }

    Column {
        x: 26
        y: 163
        width: parent.width - 52
        spacing: 8
        Repeater {
            model: [
                { label: "Device Name", value: root.deviceName, edit: true },
                { label: "Operating System", value: root.osName, edit: false },
                { label: "Hardware Model", value: root.hardware, edit: false },
                { label: "Memory", value: root.memory, edit: false },
                { label: "Disk Capacity", value: root.disk, edit: false }
            ]
            Item {
                id: card
                required property var modelData
                width: parent.width
                height: 67
                Rectangle {
                    anchors.fill: parent
                    radius: 16
                    color: Theme.colors.surface
                    border.width: card.modelData.edit && field.activeFocus ? 1.8 : 0
                    border.color: "#008CFF"
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowColor: "#1C000000"
                        shadowBlur: 0.3
                        shadowVerticalOffset: 1
                        shadowOpacity: 1
                    }
                }
                Text {
                    x: 16
                    y: 11
                    text: card.modelData.label
                    font.family: Theme.font.family
                    font.pixelSize: 15
                    font.weight: Theme.font.weight
                    color: Theme.colors.textMuted
                }
                Text {
                    visible: !card.modelData.edit
                    x: 16
                    y: 31
                    width: parent.width - 32
                    elide: Text.ElideRight
                    text: card.modelData.value
                    font.family: Theme.font.family
                    font.pixelSize: 18
                    font.weight: Theme.font.weight
                    color: Theme.colors.text
                }
                TextInput {
                    id: field
                    visible: card.modelData.edit
                    x: 16
                    y: 31
                    width: parent.width - 32
                    text: card.modelData.value
                    font.family: Theme.font.family
                    font.pixelSize: 18
                    font.weight: Theme.font.weight
                    font.italic: true
                    color: Theme.colors.text
                    selectionColor: "#30009DFF"
                    selectedTextColor: Theme.colors.text
                    selectByMouse: true
                    Component.onCompleted: { if (card.modelData.edit) { forceActiveFocus(); selectAll() } }
                }
            }
        }
    }
}
