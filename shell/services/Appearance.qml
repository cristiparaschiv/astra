pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The user's appearance choices, persisted in ~/.config/astra/appearance.json.
// Applying them to KDE/apps is done by style/AppearanceControl.qml (which knows the themes).
Singleton {
    id: root

    readonly property string theme: config.theme          // theme key ("" = design default)
    readonly property string accent: config.accent        // accent key ("" = theme's own)
    readonly property string wallpaper: config.wallpaper  // file path ("" = theme default)

    function set(theme, accent, wallpaper) {
        config.theme = theme; config.accent = accent; config.wallpaper = wallpaper;
        store.writeAdapter();
    }
    // Kept for older callers (theme preview IPC)
    function setTheme(key, label) { set(key, config.accent, config.wallpaper); }

    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.config/astra/appearance.json"
        printErrors: false
        JsonAdapter {
            id: config
            property int schema: 2
            property string theme: ""
            property string accent: ""
            property string wallpaper: ""
        }
    }
}
