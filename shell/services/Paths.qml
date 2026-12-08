pragma Singleton
import QtQuick
import Quickshell

// Resolves asset locations: LUNARIA_ASSETS_DIR, else <repo>/assets relative to the shell dir.
Singleton {
    readonly property string assetsDir: {
        const e = Quickshell.env("LUNARIA_ASSETS_DIR");
        if (e) return e;
        return Qt.resolvedUrl("../../assets").toString().replace("file://", "");
    }
    readonly property string home: Quickshell.env("HOME")
    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || (home + "/.config")) + "/lunaria"
    function asset(rel) { return "file://" + assetsDir + "/" + rel; }
}
