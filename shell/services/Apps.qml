pragma Singleton
import QtQuick
import Quickshell

// Desktop entry search + launch.
Singleton {
    readonly property var entries: {
        const l = [];
        for (const e of DesktopEntries.applications.values) if (!e.noDisplay) l.push(e);
        l.sort((a, b) => a.name.localeCompare(b.name));
        return l;
    }

    function byId(id) {
        const e = DesktopEntries.byId(id);
        return e ?? null;
    }

    // Case-insensitive substring search on name/generic name/keywords; prefix matches first.
    function search(q) {
        q = (q ?? "").trim().toLowerCase();
        if (q === "") return entries;
        const pre = [], sub = [];
        for (const e of entries) {
            const n = e.name.toLowerCase();
            if (n.startsWith(q)) pre.push(e);
            else if (n.includes(q) || (e.genericName ?? "").toLowerCase().includes(q)
                     || (e.keywords ?? []).some(k => k.toLowerCase().includes(q))) sub.push(e);
        }
        return pre.concat(sub);
    }

    function launch(entry) { if (entry) entry.execute(); }
    function launchId(id) { const e = byId(id); if (e) e.execute(); return !!e; }
}
