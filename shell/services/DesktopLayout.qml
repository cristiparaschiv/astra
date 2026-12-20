pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Desktop layout preset (PRD H2, §6.6): where the panel, dock and popovers go.
//   astra   — top bar (clock centred) + floating dock
//   mac     — top bar (clock right) + floating dock
//   windows — one bottom taskbar (start button, app icons, tray, two-line clock); no dock
// Persisted in ~/.config/astra/layout.json.
Singleton {
    id: root

    readonly property var presets: ({
        astra:   { label: qsTr("Astra"),   description: qsTr("Top bar with the clock in the middle, apps in a dock") },
        mac:     { label: qsTr("macOS-like"), description: qsTr("Slim top bar, clock on the right, apps in a dock") },
        windows: { label: qsTr("Windows-like"), description: qsTr("Taskbar at the bottom with a start button") }
    })
    readonly property string layout: presets[config.layout] ? config.layout : "astra"

    readonly property bool taskbar: layout === "windows"
    readonly property bool dock: !taskbar
    readonly property bool panelAtBottom: taskbar
    readonly property bool clockCentered: layout === "astra"
    readonly property int panelHeight: taskbar ? 46 : 34

    // Dock edge (dock layouts only): "bottom" (default), "left" or "right".
    readonly property var dockEdges: ["bottom", "left", "right"]
    readonly property string dockEdge: dockEdges.indexOf(config.dockEdge) >= 0 ? config.dockEdge : "bottom"
    readonly property bool dockVertical: dock && dockEdge !== "bottom"
    function setDockEdge(edge) {
        if (dockEdges.indexOf(edge) < 0 || edge === config.dockEdge) return;
        config.dockEdge = edge;
        store.writeAdapter();
    }

    function setLayout(key) {
        if (!presets[key] || key === config.layout) return;
        config.layout = key;
        store.writeAdapter();
    }

    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.config/astra/layout.json"
        printErrors: false
        JsonAdapter {
            id: config
            property int schema: 1
            property string layout: ""
            property string dockEdge: ""
        }
    }
}
