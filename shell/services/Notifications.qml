pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// Notification server, history and Do Not Disturb.
//
// Live notifications: Quickshell's tracked notifications (kept until dismissed); they keep their
//   actions. Popups are the subset currently shown on screen.
// Saved history: plain copies in ~/.local/state/astra/notifications.json, so the center still shows
//   earlier notifications after the shell restarts or the computer reboots (without actions: the apps
//   that sent them may be gone).
// Unread: notifications that arrived after the center was last opened.
Singleton {
    id: root

    property bool dnd: false
    readonly property int historyLimit: 50

    // ---- live --------------------------------------------------------------------
    property var arrived: ({})          // live notification id -> arrival time (ms)
    property var popupIds: []
    readonly property var live: server.trackedNotifications.values
    readonly property var popups: live.filter(n => popupIds.includes(n.id))

    // ---- combined history, newest first -------------------------------------------
    readonly property var history: {
        const liveItems = live.map(n => ({ notification: n, time: arrived[n.id] || 0, saved: false }));
        const liveKeys = liveItems.map(x => keyOf(x.notification, x.time));
        const savedItems = store.saved
            .filter(s => !liveKeys.includes(s.key))
            .map(s => ({ notification: s, time: s.time, saved: true }));
        return liveItems.concat(savedItems).sort((a, b) => b.time - a.time).slice(0, historyLimit);
    }
    readonly property int count: history.length
    readonly property int unread: history.filter(x => x.time > store.lastSeen).length

    function keyOf(n, time) { return (n.appName || "") + "|" + (n.summary || "") + "|" + time; }
    function isCritical(n) { return n.urgency === NotificationUrgency.Critical; }

    function hidePopup(n) { popupIds = popupIds.filter(id => id !== n.id); }
    function dismiss(n) {
        if (n.saved !== undefined && n.key !== undefined) {           // saved copy
            store.saved = store.saved.filter(s => s.key !== n.key);
        } else {                                                      // live notification
            const key = keyOf(n, arrived[n.id] || 0);
            store.saved = store.saved.filter(s => s.key !== key);
            hidePopup(n);
            n.dismiss();
        }
        persist();
    }
    function clearAll() {
        popupIds = [];
        for (const n of live.slice()) n.dismiss();
        store.saved = [];
        persist();
    }
    function markSeen() {
        store.lastSeen = Date.now();
        persist();
    }

    // Save live notifications as plain copies (debounced).
    function persist() { saveTimer.restart(); }
    Timer {
        id: saveTimer
        interval: 500
        onTriggered: {
            const copies = root.live.map(n => {
                const t = root.arrived[n.id] || Date.now();
                return { key: root.keyOf(n, t), time: t, saved: true,
                         appName: n.appName || "", appIcon: n.appIcon || "", summary: n.summary || "",
                         body: n.body || "", image: "", urgency: n.urgency, actions: [] };
            });
            const keys = copies.map(c => c.key);
            store.saved = copies.concat(store.saved.filter(s => !keys.includes(s.key)))
                                .sort((a, b) => b.time - a.time).slice(0, root.historyLimit);
            file.writeAdapter();
        }
    }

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
            const a = Object.assign({}, root.arrived); a[n.id] = Date.now(); root.arrived = a;
            if (!root.dnd || root.isCritical(n))
                root.popupIds = root.popupIds.filter(id => id !== n.id).concat([n.id]);
            if (root.live.length > root.historyLimit) root.live[0].dismiss();   // drop the oldest live one
            root.persist();
        }
    }

    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/state/astra/notifications.json"
        printErrors: false
        JsonAdapter {
            id: store
            property int schema: 1
            property var saved: []
            property real lastSeen: 0
        }
    }
}
