pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Pinned app ids, persisted to ~/.config/lunaria/pins.json.
Singleton {
    id: root
    readonly property var defaults: ["lunaria-files", "lunaria-music", "lunaria-calculator", "org.kde.gwenview", "lunaria-settings"]
    property var ids: defaults

    function isPinned(id) { return ids.indexOf(id) >= 0; }
    function pin(id) { if (!isPinned(id)) { ids = ids.concat([id]); _save(); } }
    function unpin(id) { ids = ids.filter(x => x !== id); _save(); }
    function toggle(id) { isPinned(id) ? unpin(id) : pin(id); }
    function _save() { file.setText(JSON.stringify(ids, null, 2) + "\n"); }

    FileView {
        id: file
        path: Paths.configDir + "/pins.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const v = JSON.parse(text());
                if (Array.isArray(v)) root.ids = v;
            } catch (e) { console.warn("pins.json invalid, using defaults"); }
        }
    }
}
