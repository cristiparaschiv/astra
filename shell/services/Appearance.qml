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
    readonly property bool reduceMotion: config.reduceMotion
    readonly property bool highContrast: config.highContrast
    readonly property real textScale: config.textScale > 0 ? config.textScale : 1.0
    // Apps' look (KDE colour scheme, icons, fonts): Astra changes it only with consent (PRD §6.1).
    // "" = not decided yet, "astra" = Astra manages it, "own" = keep the user's own look.
    readonly property string appsLook: config.appsLook
    // App icons: "tiles" (default: uniform rounded squares) or "natural" (as the icon theme draws them)
    readonly property string iconStyle: config.iconStyle || "tiles"
    function setIconStyle(v) { config.iconStyle = v; store.writeAdapter(); }
    function setAppsLook(v) { config.appsLook = v; store.writeAdapter(); }
    function setAccessibility(reduceMotion, highContrast, textScale) {
        config.reduceMotion = reduceMotion; config.highContrast = highContrast; config.textScale = textScale;
        store.writeAdapter();
    }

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
            property bool reduceMotion: false
            property bool highContrast: false
            property real textScale: 1.0
            property string appsLook: ""
            property string iconStyle: ""
        }
    }
}
