pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Launcher window wrapper. S0's shell.qml instantiates `Launcher {}` and calls
// toggle() when Compositor emits the "launcher.toggle" shell action.
Scope {
    id: root

    property bool open: false
    function toggle() { open = !open }
    function show() { open = true }
    function hide() { open = false }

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
        function onControlCenterToggle() { root.hide() }
        function onPowerShow() { root.hide() }
        function onLockRequested() { root.hide() }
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
        anchors.top: true
        margins.top: Math.round((screen ? screen.height : 1080) * 0.22)
        implicitWidth: content.implicitWidth
        implicitHeight: content.implicitHeight
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "lunaria-popup"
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
