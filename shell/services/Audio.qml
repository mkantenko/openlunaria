pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Default sink volume/mute. volume is 0..1 (may exceed 1 up to 1.5).
Singleton {
    id: root
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink !== null && sink.audio !== null
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property bool muted: ready ? sink.audio.muted : false
    // Emitted whenever volume or mute changes (drives the volume OSD).
    signal changed()

    function setVolume(v) { if (ready) sink.audio.volume = Math.max(0, Math.min(1.5, v)); }
    function toggleMute() { if (ready) sink.audio.muted = !sink.audio.muted; }

    PwObjectTracker { objects: [root.sink] }
    Connections {
        target: root.ready ? root.sink.audio : null
        function onVolumeChanged() { root.changed(); }
        function onMutedChanged() { root.changed(); }
    }
}
