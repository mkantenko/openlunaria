import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

Variants {
    model: Quickshell.screens
    PanelWindow {
        id: win
        required property var modelData
        screen: modelData
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "lunaria-wallpaper"
        color: "#9CC7F2"
        Image {
            anchors.fill: parent
            source: Quickshell.env("LUNARIA_WALLPAPER")
                ? "file://" + Quickshell.env("LUNARIA_WALLPAPER") : Paths.asset("wallpapers/default.png")
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize: Qt.size(win.modelData.width, win.modelData.height)
        }
    }
}
