pragma Singleton
import QtQuick
import Quickshell

// Which popover is open, and on which screen. One at a time.
Singleton {
    id: root
    property string popup: ""        // "", "quicksettings", "notifications", "launcher", "dockmenu"
    property string screenName: ""

    // Dock context menu: which dock item, and where (screen x of the item's centre)
    property var dockMenuItem: null
    property real dockMenuX: 0
    function openDockMenu(item, x, screen) {
        dockMenuItem = item; dockMenuX = x; screenName = screen; popup = "dockmenu";
    }

    // `screen` is a screen name (string)
    function isOpen(name, screen) { return popup === name && screenName === screen; }
    function toggle(name, screen) {
        if (isOpen(name, screen)) close();
        else { screenName = screen; popup = name; }
    }
    function close() { popup = ""; }
}
