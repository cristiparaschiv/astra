pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Notification server, history and Do Not Disturb.
// History = tracked notifications (kept until dismissed, max `historyLimit`).
// Popups = the subset currently shown on screen; hiding a popup keeps it in history.
Singleton {
    id: root

    property bool dnd: false
    readonly property int historyLimit: 50

    readonly property var history: server.trackedNotifications.values.slice().reverse()   // newest first
    readonly property int count: server.trackedNotifications.values.length
    property var popupIds: []
    readonly property var popups: server.trackedNotifications.values.filter(n => popupIds.includes(n.id))

    function hidePopup(n) { popupIds = popupIds.filter(id => id !== n.id); }
    function dismiss(n) { hidePopup(n); n.dismiss(); }
    function clearAll() {
        popupIds = [];
        for (const n of server.trackedNotifications.values.slice()) n.dismiss();
    }
    function isCritical(n) { return n.urgency === NotificationUrgency.Critical; }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true;
            if (!root.dnd || root.isCritical(n))
                root.popupIds = root.popupIds.filter(id => id !== n.id).concat([n.id]);
            const all = server.trackedNotifications.values;
            if (all.length > root.historyLimit) all[0].dismiss();   // drop the oldest
        }
    }
}
