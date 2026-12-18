pragma Singleton
import QtQuick
import Quickshell
import org.kde.taskmanager as TaskManager
import Astra.Bridge as Bridge

// Virtual desktops. Data: KDE VirtualDesktopInfo. Switching: Astra.Bridge → KWin D-Bus
// (VirtualDesktopInfo has no QML-callable switch).
Singleton {
    id: root

    readonly property var ids: info.desktopIds
    readonly property var names: info.desktopNames
    readonly property int count: info.numberOfDesktops
    readonly property int currentIndex: info.desktopIds.indexOf(info.currentDesktop)
    readonly property var currentId: info.currentDesktop

    function switchTo(index) {
        if (index < 0 || index >= count) return;
        Bridge.KWin.setCurrentDesktop(index + 1);
    }

    TaskManager.VirtualDesktopInfo { id: info }
}
