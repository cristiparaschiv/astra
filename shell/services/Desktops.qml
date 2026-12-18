pragma Singleton
import QtQuick
import Quickshell
import org.kde.taskmanager as TaskManager

// Virtual desktops. Data: KDE VirtualDesktopInfo. Switching: KWin D-Bus
// (VirtualDesktopInfo has no QML-callable switch; moves to Astra.Bridge in M1, ARCHITECTURE §3.4).
Singleton {
    id: root

    readonly property var ids: info.desktopIds
    readonly property var names: info.desktopNames
    readonly property int count: info.numberOfDesktops
    readonly property int currentIndex: info.desktopIds.indexOf(info.currentDesktop)
    readonly property var currentId: info.currentDesktop

    function switchTo(index) {
        if (index < 0 || index >= count) return;
        Quickshell.execDetached(["qdbus-qt6", "org.kde.KWin", "/KWin",
                                 "org.kde.KWin.setCurrentDesktop", String(index + 1)]);
    }

    TaskManager.VirtualDesktopInfo { id: info }
}
