pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Alt+Tab switcher window wrapper. Driven entirely by Compositor switcher.* events:
// next/prev open (or advance) the switcher, commit activates the selection, cancel closes.
Scope {
    id: root

    property bool open: false     // switcher is active (selection tracked)
    property bool shown: false    // overlay visible (delayed so a quick Alt+Tab never flashes)
    property int index: 0
    property var snapshot: []     // Toplevel objects in MRU order, frozen while open

    // Most recently focused first. Windows never seen focused keep model order at the end.
    property var _mru: []

    function _live() { return ToplevelManager.toplevels.values.filter(t => t); }

    function _ordered() {
        const live = _live();
        const out = [];
        for (const t of _mru) if (live.includes(t)) out.push(t);
        for (const t of live) if (!out.includes(t)) out.push(t);
        return out;
    }

    function _touch(t) {
        if (!t) return;
        _mru = [t].concat(_mru.filter(x => x && x !== t));
    }

    function _activate(t) {
        if (!t) return;
        if (t.minimized) t.minimized = false;
        t.activate();
    }

    function _begin(startIndex) {
        const list = _ordered();
        snapshot = list;
        index = startIndex(list.length);
        open = true;
        reveal.restart();
    }

    function _close() {
        open = false;
        shown = false;
        reveal.stop();
        snapshot = [];
    }

    function next() {
        if (open) { index = (index + 1) % snapshot.length; return; }
        const list = _ordered();
        if (list.length === 0) return;
        if (list.length === 1) {
            // Nothing to switch between; just make sure the one window is up front.
            if (!list[0].activated || list[0].minimized) _activate(list[0]);
            return;
        }
        _begin(n => 1);
    }

    function prev() {
        if (open) { index = (index - 1 + snapshot.length) % snapshot.length; return; }
        const list = _ordered();
        if (list.length === 0) return;
        if (list.length === 1) { next(); return; }
        _begin(n => n - 1);
    }

    function commit() {
        if (!open) return;
        const t = snapshot[index];
        _close();
        _activate(t);
    }

    function cancel() { if (open) _close(); }

    Connections {
        target: Compositor
        function onSwitcherNext() { root.next(); }
        function onSwitcherPrev() { root.prev(); }
        function onSwitcherCommit() { root.commit(); }
        function onSwitcherCancel() { root.cancel(); }
    }

    Connections {
        target: ToplevelManager
        function onActiveToplevelChanged() { root._touch(ToplevelManager.activeToplevel); }
    }

    // A window closing while the switcher is open: drop it, keep the selection sensible.
    Connections {
        target: ToplevelManager.toplevels
        function onValuesChanged() {
            if (!root.open) return;
            const live = root._live();
            const kept = root.snapshot.filter(t => t && live.includes(t));
            if (kept.length === root.snapshot.length) return;
            const selected = root.snapshot[root.index];
            root.snapshot = kept;
            if (kept.length < 2) { root._close(); return; }
            const at = kept.indexOf(selected);
            root.index = at >= 0 ? at : Math.min(root.index, kept.length - 1);
        }
    }

    Timer { id: reveal; interval: 120; onTriggered: root.shown = root.open }

    readonly property var entries: snapshot.map(t => {
        const app = t ? DesktopEntries.heuristicLookup(t.appId) : null;
        return {
            title: t ? t.title : "",
            appName: app ? app.name : (t && t.title ? t.title : (t ? t.appId : "")),
            iconUrl: Quickshell.iconPath(app ? app.icon : (t ? t.appId : ""), "application-x-executable"),
            source: t
        };
    })

    PanelWindow {
        visible: root.shown
        color: "#87000000"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "lunaria-dim"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        MouseArea { anchors.fill: parent; onClicked: root.cancel() }
    }

    PanelWindow {
        id: card
        visible: root.shown
        color: "transparent"
        implicitWidth: content.implicitWidth
        implicitHeight: content.implicitHeight
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "lunaria-switcher"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None   // Alt is held in the compositor

        SwitcherContent {
            id: content
            anchors.fill: parent
            entries: root.entries
            currentIndex: root.index
            availableWidth: Math.round((card.screen ? card.screen.width : 1920) * 0.92)
            onPicked: i => { root.index = i; root.commit(); }
            thumbnail: Component {
                Item {
                    property var source
                    ScreencopyView {
                        id: view
                        readonly property real ratio: sourceSize.width > 0 && sourceSize.height > 0
                            ? sourceSize.width / sourceSize.height : 1.6
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height * ratio)
                        height: width / ratio
                        captureSource: parent.source
                        live: true
                    }
                }
            }
        }
    }
}
