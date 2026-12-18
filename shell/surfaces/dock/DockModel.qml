pragma Singleton
import QtQuick
import Quickshell
import qs.services

// Items shown by the dock (and the Windows-like taskbar): pinned apps, then running apps
// that aren't pinned. [{ id, pinned, entry, run }]
Singleton {
    readonly property var items: {
        const running = Windows.apps;
        const pinned = Apps.pinned;
        const out = [];
        for (const id of pinned) {
            const entry = Apps.entry(id);
            const run = running.find(a => a.appId === id) || null;
            if (entry === null && run === null) continue;   // pinned app no longer installed
            out.push({ id: id, pinned: true, entry: entry, run: run });
        }
        for (const a of running)
            if (!pinned.includes(a.appId))
                out.push({ id: a.appId, pinned: false, entry: Apps.entry(a.appId), run: a });
        return out;
    }
}
