pragma Singleton
import QtQuick
import Quickshell

// Which popover is open, and on which screen. One at a time.
Singleton {
    property real testScroll: -1        // test hook: Appearance page scroll position

    id: root
    property string popup: ""        // "", "quicksettings", "notifications", "launcher", "dockmenu"
    property string screenName: ""

    // Desktop context menu position (screen coordinates)
    property real menuX: 0
    property real menuY: 0
    function openDesktopMenu(x, y, screen) { menuX = x; menuY = y; screenName = screen; popup = "desktopmenu"; }

    // Dock context menu: which dock item, and where (screen x of the item's centre)
    property var dockMenuItem: null
    property real dockMenuX: 0
    property real dockMenuY: 0      // vertical dock: screen y of the item (menu opens beside the dock)
    function openDockMenu(item, x, screen, y) {
        dockMenuItem = item; dockMenuX = x; dockMenuY = y || 0; screenName = screen; popup = "dockmenu";
    }

    // `screen` is a screen name (string)
    function isOpen(name, screen) { return popup === name && screenName === screen; }
    function toggle(name, screen) {
        if (isOpen(name, screen)) close();
        else { screenName = screen; popup = name; }
    }
    function close() { popup = ""; }
}
