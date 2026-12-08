pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Backlight via sysfs (read) and logind SetBrightness (write). fraction is 0..1.
Singleton {
    id: root
    readonly property string device: "intel_backlight"
    readonly property string base: "/sys/class/backlight/" + device
    property int max: 0
    property int raw: 0
    readonly property bool available: max > 0
    readonly property real fraction: max > 0 ? raw / max : 0

    function set(f) {
        if (!available) return;
        const v = Math.max(Math.round(max * 0.01), Math.min(max, Math.round(f * max)));
        raw = v;
        setter.command = ["busctl", "call", "--system", "org.freedesktop.login1",
            "/org/freedesktop/login1/session/auto", "org.freedesktop.login1.Session",
            "SetBrightness", "ssu", "backlight", root.device, String(v)];
        setter.running = false;
        setter.running = true;
    }

    FileView { id: maxFile; path: root.base + "/max_brightness"; onLoaded: root.max = parseInt(text()) || 0 }
    FileView {
        id: curFile; path: root.base + "/brightness"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.raw = parseInt(text()) || 0
    }
    Process { id: setter }
}
