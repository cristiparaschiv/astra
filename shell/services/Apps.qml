pragma Singleton
import QtQuick
import Quickshell

// Installed applications and the user's pinned apps.
// TODO(M1): pinned list from /usr/share/astra/defaults + ~/.config/astra (ARCHITECTURE §3.3 rule 3).
Singleton {
    id: root

    property var pinned: [
        "org.mozilla.firefox",
        "org.kde.dolphin",
        "org.kde.konsole",
        "org.kde.discover",
        "systemsettings"
    ]

    function entry(id) { return DesktopEntries.byId(id); }

    function launch(id) {
        const e = DesktopEntries.byId(id);
        if (e) e.execute();
    }

    // Temporary search until Astra's launcher (M3): KRunner.
    function openSearch() {
        Quickshell.execDetached(["qdbus-qt6", "org.kde.krunner", "/App", "org.kde.krunner.App.display"]);
    }
}
