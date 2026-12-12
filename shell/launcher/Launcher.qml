pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Launcher window wrapper. S0's shell.qml instantiates `Launcher {}` and calls
// toggle() when Compositor emits the "launcher.toggle" shell action.
Scope {
    id: root

    readonly property bool open: Popups.current === "launcher"
    function toggle() { Popups.toggle("launcher") }
    function hide() { Popups.close("launcher") }

    function toItem(e) {
        return {
            key: e.id,
            name: e.name,
            genericName: e.genericName,
            comment: e.comment,
            iconUrl: Quickshell.iconPath(e.icon, "application-x-executable"),
            categories: e.categories,
            entry: e
        }
    }
    readonly property var entries: Apps.entries.map(toItem)

    Connections {
        target: Compositor
        function onLauncherToggle() { root.toggle() }
    }

    // Invisible full-screen catcher so a click outside the card closes the launcher.
    PanelWindow {
        visible: root.open
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "lunaria-dim"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        MouseArea { anchors.fill: parent; onClicked: root.hide() }
    }

    // The card itself: surface is exactly the visible card (compositor blurs it).
    PanelWindow {
        id: card
        visible: root.open
        color: "transparent"
        // unanchored: the compositor centres the card on screen, as in the design
        implicitWidth: content.implicitWidth
        implicitHeight: content.implicitHeight
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "lunaria-launcher"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        LauncherContent {
            id: content
            anchors.fill: parent
            entries: root.entries
            searchFn: q => Apps.search(q).map(root.toItem)
            onLaunch: entry => { Apps.launch(entry.entry); root.hide() }
            onDismissed: root.hide()
        }

        onVisibleChanged: if (visible) content.reset()
    }
}
