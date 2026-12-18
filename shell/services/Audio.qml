pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Output volume and device. Provider: Quickshell PipeWire (public API; ARCHITECTURE §3.3 table).
Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink !== null && sink.audio !== null
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property bool muted: ready ? sink.audio.muted : true
    readonly property var outputs: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio !== null)
    readonly property string icon: !ready || muted || volume <= 0.001 ? "audio-volume-muted"
                                  : volume < 0.34 ? "audio-volume-low"
                                  : volume < 0.67 ? "audio-volume-medium" : "audio-volume-high"

    function setVolume(v) {
        if (!ready) return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1, v));
    }
    function toggleMute() { if (ready) sink.audio.muted = !sink.audio.muted; }
    function setOutput(node) { Pipewire.preferredDefaultAudioSink = node; }
    function label(node) { return node ? (node.description || node.nickname || node.name) : ""; }

    // Audio properties are only populated for tracked nodes.
    PwObjectTracker { objects: [root.sink].concat(root.outputs) }
}
