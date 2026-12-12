pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Lunaria.Ui

// Content panel body. Sits below the title bar: y = 0 is 56px under the panel top, so the
// sub-page back button lives at y = -50.
Item {
    id: root
    property string page: "Appearance"
    property string sub: ""
    signal open(string name)
    signal back

    readonly property Component current: {
        if (page === "Appearance")
            return sub === "Additional Settings" ? additional : sub === "Lock Screen" ? lockScreen
                 : sub === "" ? appearance : placeholder
        if (page === "System Info")
            return sub === "About PC" ? about : sub === "" ? system : placeholder
        return placeholder
    }

    Loader {
        id: loader
        anchors.fill: parent
        sourceComponent: root.current
    }
    Connections {
        target: loader.item
        ignoreUnknownSignals: true
        function onOpen(name: string): void { root.open(name) }
    }

    Rectangle {
        visible: root.sub !== ""
        x: Theme.space.framePad
        y: -50
        width: Theme.size.titlePill
        height: Theme.size.titlePill
        radius: height / 2
        color: Theme.colors.surface
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#0D000000"
            shadowBlur: 0.5
            shadowOpacity: 1
        }
        LIcon { anchors.centerIn: parent; size: 26; name: "weui-back-filled"; color: Theme.colors.text }
        MouseArea { anchors.fill: parent; onClicked: root.back() }
    }

    Component { id: appearance; AppearancePage {} }
    Component { id: additional; AdditionalPage {} }
    Component { id: lockScreen; LockScreenPage {} }
    Component { id: system; SystemPage {} }
    Component { id: about; AboutPage {} }
    Component {
        id: placeholder
        Item {
            Text {
                anchors.centerIn: parent
                text: (root.sub !== "" ? root.sub : root.page) + " settings are not available yet"
                font.family: Theme.font.family
                font.pixelSize: 18
                font.weight: Theme.font.weight
                color: Theme.colors.textMuted
            }
        }
    }
}
