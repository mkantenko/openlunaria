pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Networking
import "../services"

// Taskbar window wrapper (layer surfaces); visuals live in TaskbarContent.qml.
Scope {
    id: root

    readonly property int barHeight: 56

    // ---- apps ----
    property var entries: []
    readonly property var toplevels: ToplevelManager.toplevels

    function iconFor(appId, desktopEntry) {
        if (appId.startsWith("lunaria-"))
            return Paths.asset("icons/apps/" + appId.slice(8) + ".png");
        const name = desktopEntry && desktopEntry.icon ? desktopEntry.icon : appId;
        return Quickshell.iconPath(name, "application-x-executable");
    }

    function rebuild() {
        const byApp = {};
        const order = [];
        for (const id of Pins.ids) {
            byApp[id] = { appId: id, pinned: true, toplevels: [] };
            order.push(id);
        }
        for (const t of ToplevelManager.toplevels.values) {
            let id = t.appId;
            if (!id) continue;
            if (!byApp[id]) {
                // match against pinned ids case-insensitively before adding a new entry
                const hit = order.find(o => o.toLowerCase() === id.toLowerCase());
                if (hit) id = hit;
                else { byApp[id] = { appId: id, pinned: false, toplevels: [] }; order.push(id); }
            }
            byApp[id].toplevels.push(t);
        }
        entries = order.map(id => {
            const e = byApp[id];
            const de = Apps.byId(id) ?? DesktopEntries.heuristicLookup(id);
            e.name = de ? de.name : id;
            e.icon = iconFor(id, de);
            return e;
        });
    }

    // Per-entry state is derived from the Toplevel objects, so it stays live.
    function stateOf(e) {
        const ts = e.toplevels;
        const running = ts.length > 0;
        return {
            appId: e.appId, name: e.name, icon: e.icon, pinned: e.pinned, toplevels: ts,
            running: running,
            active: ts.some(t => t.activated && !t.minimized),
            minimized: running && ts.every(t => t.minimized)
        };
    }

    Connections {
        target: ToplevelManager.toplevels
        function onValuesChanged() { root.rebuild(); }
    }
    Connections {
        target: Pins
        function onIdsChanged() { root.rebuild(); }
    }
    Instantiator {
        model: ToplevelManager.toplevels
        delegate: QtObject {
            required property var modelData
            property Connections c: Connections {
                target: modelData
                function onAppIdChanged() { root.rebuild(); }
            }
        }
    }
    Component.onCompleted: rebuild()

    // Live-state snapshot for the content (re-evaluates when any toplevel flag changes).
    readonly property var viewEntries: {
        void ToplevelManager.activeToplevel;
        for (const e of entries) for (const t of e.toplevels) { void t.activated; void t.minimized; }
        return entries.map(e => stateOf(e));
    }

    function activateEntry(e) {
        const ts = e.toplevels;
        if (ts.length === 0) {
            if (!Apps.launchId(e.appId)) {
                if (e.appId.startsWith("lunaria-")) Quickshell.execDetached(["lunaria-app", e.appId.slice(8)]);
                else { const de = DesktopEntries.heuristicLookup(e.appId); if (de) de.execute(); }
            }
            return;
        }
        const active = ts.find(t => t.activated && !t.minimized);
        if (active) { active.minimized = true; return; }
        const target = ts.find(t => !t.minimized) ?? ts[0];
        target.minimized = false;
        target.activate();
    }

    // ---- minimize-animation targets ----
    function updateRectangles() {
        for (let i = 0; i < entries.length; i++) {
            const r = content.entryRect(i);
            for (const t of entries[i].toplevels) t.setRectangle(bar, r);
        }
    }
    Timer { id: rectTimer; interval: 50; onTriggered: root.updateRectangles() }
    onEntriesChanged: rectTimer.restart()

    // ---- media / status data ----
    readonly property var player: {
        const ps = Mpris.players.values;
        return ps.find(p => p.isPlaying) ?? ps[0] ?? null;
    }
    readonly property bool wifiConnected: {
        if (!Networking.wifiEnabled) return false;
        for (const d of Networking.devices.values) if (d.connected) return true;
        return false;
    }
    function symbolic(name) { return Quickshell.iconPath(name + "-symbolic", true); }

    // ---- taskbar bar ----
    PanelWindow {
        id: bar
        anchors { left: true; right: true; bottom: true }
        implicitHeight: root.barHeight
        exclusiveZone: root.barHeight
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "lunaria-taskbar"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        TaskbarContent {
            id: content
            anchors.fill: parent
            entries: root.viewEntries
            layoutShort: Compositor.layoutShort
            volume: Audio.volume
            muted: Audio.muted
            batteryPercent: Battery.present ? Battery.percent : -1
            charging: Battery.charging
            wifiConnected: root.wifiConnected
            timeText: Clock.format("HH:mm")
            dateText: Clock.format("ddd d MMM")
            dnd: Notifs.dnd
            mediaVisible: root.player !== null
            mediaPlaying: root.player?.isPlaying ?? false
            mediaTitle: root.player?.trackTitle ?? ""
            wifiIcon: root.symbolic(root.wifiConnected ? "network-wireless-signal-good" : "network-wireless-offline")
            volumeIcon: root.symbolic(muted || volume <= 0 ? "audio-volume-muted"
                : volume < 0.34 ? "audio-volume-low" : volume < 0.67 ? "audio-volume-medium" : "audio-volume-high")
            batteryIcon: root.symbolic(charging ? "battery-full-charging" : "battery-full")
            mediaIcon: root.symbolic(root.player?.isPlaying ? "media-playback-pause" : "media-playback-start")

            onLauncherClicked: Compositor.launcherToggle()
            onEntryClicked: e => { preview.hide(); root.activateEntry(e); }
            onEntryHovered: (e, cx) => preview.hover(e, cx)
            onEntryUnhovered: preview.scheduleHide()
            onLayoutClicked: Compositor.layoutNext()
            onStatusClicked: Compositor.controlCenterToggle()
            onClockClicked: Compositor.notificationsToggle()
            onMediaClicked: player.shown = !player.shown
            onDndClicked: Notifs.dnd = false
            onWidthChanged: rectTimer.restart()
            onHeightChanged: rectTimer.restart()
        }
    }

    // ---- hover window preview ----
    QtObject {
        id: preview
        property var entry: null
        property real centerX: 0
        property bool cardHovered: false
        readonly property bool shown: entry !== null && entry.toplevels.length > 0

        function hover(e, cx) { hideTimer.stop(); showTimer.pending = e; showTimer.cx = cx; if (shown) { entry = e; centerX = cx; } else showTimer.restart(); }
        function scheduleHide() { showTimer.stop(); hideTimer.restart(); }
        function hide() { showTimer.stop(); hideTimer.stop(); entry = null; }
    }
    Timer {
        id: showTimer
        property var pending: null
        property real cx: 0
        interval: 400
        onTriggered: { preview.entry = pending; preview.centerX = cx; }
    }
    Timer {
        id: hideTimer
        interval: 250
        onTriggered: if (!preview.cardHovered) preview.entry = null
    }

    PanelWindow {
        id: previewWin
        visible: preview.shown
        anchors { left: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        margins {
            bottom: root.barHeight + 8
            left: Math.max(8, Math.min((bar.screen?.width ?? 1920) - width - 8, preview.centerX - width / 2))
        }
        implicitWidth: card.implicitWidth
        implicitHeight: card.implicitHeight
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "lunaria-popup"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        WindowPreviewContent {
            id: card
            name: preview.entry?.name ?? ""
            icon: preview.entry?.icon ?? ""
            windows: (preview.entry?.toplevels ?? []).map(t => ({ title: t.title, source: t }))
            thumbnail: Component { ScreencopyView { live: true } }
            onHoverChanged: h => { preview.cardHovered = h; if (!h) hideTimer.restart(); }
            onWindowClicked: w => { w.source.minimized = false; w.source.activate(); preview.hide(); }
        }
    }

    // ---- expandable mini player ----
    Scope {
        id: player
        property bool shown: false
        PanelWindow {
            visible: player.shown && root.player !== null
            anchors { right: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            margins { bottom: root.barHeight + 8; right: 16 }
            implicitWidth: mini.implicitWidth
            implicitHeight: mini.implicitHeight
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "lunaria-popup"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            MiniPlayerContent {
                id: mini
                title: root.player?.trackTitle ?? ""
                artist: root.player?.trackArtist ?? ""
                artUrl: root.player?.trackArtUrl ?? ""
                playing: root.player?.isPlaying ?? false
                canPrev: root.player?.canGoPrevious ?? false
                canNext: root.player?.canGoNext ?? false
                prevIcon: root.symbolic("media-skip-backward")
                nextIcon: root.symbolic("media-skip-forward")
                playIcon: root.symbolic("media-playback-start")
                pauseIcon: root.symbolic("media-playback-pause")
                onPrev: root.player?.previous()
                onNext: root.player?.next()
                onToggle: root.player?.togglePlaying()
                HoverHandler { id: miniHover; onHoveredChanged: if (!hovered) miniHide.restart(); else miniHide.stop() }
            }
            Timer { id: miniHide; interval: 1500; onTriggered: player.shown = false }
        }
    }
}
