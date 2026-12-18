pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The user's appearance choice (theme key), persisted in ~/.config/astra/appearance.json.
// Theme definitions live in style/Themes.qml (generated from design/themes.json); applying a theme
// also switches KDE apps to the matching colour scheme ("Astra<Label>").
Singleton {
    id: root

    readonly property string theme: config.theme

    function setTheme(key, label) {
        if (key === config.theme) return;
        config.theme = key;
        store.writeAdapter();
        Quickshell.execDetached(["plasma-apply-colorscheme", "Astra" + label]);
    }

    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.config/astra/appearance.json"
        printErrors: false
        JsonAdapter {
            id: config
            property int schema: 1
            property string theme: ""        // "" = design default
        }
    }
}
