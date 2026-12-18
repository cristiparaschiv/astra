pragma Singleton
import QtQuick
import Quickshell

// Which popover is open, and on which screen. One at a time.
Singleton {
    id: root
    property string popup: ""        // "", "quicksettings", "notifications"
    property string screenName: ""

    // `screen` is a screen name (string)
    function isOpen(name, screen) { return popup === name && screenName === screen; }
    function toggle(name, screen) {
        if (isOpen(name, screen)) close();
        else { screenName = screen; popup = name; }
    }
    function close() { popup = ""; }
}
