pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Notification server. MINIMAL for now (keeps the session usable without plasmashell);
// full popups, center, history and Do Not Disturb are M2.
Singleton {
    readonly property var list: server.trackedNotifications

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        bodyMarkupSupported: true
        imageSupported: true
        onNotification: n => { n.tracked = true; }
    }
}
