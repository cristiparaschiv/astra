pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Installed applications, settings pages, search, recents and pinned apps.
// Pinned apps: user's ~/.config/astra/dock.json, else the defaults below.
// TODO: system defaults from /usr/share/astra/defaults (ARCHITECTURE §3.3 rule 3).
Singleton {
    id: root

    readonly property var defaultPinned: [
        "org.mozilla.firefox",
        "org.kde.dolphin",
        "org.kde.konsole",
        "org.kde.discover",
        "systemsettings"
    ]
    readonly property var pinned: dockConfig.pinned !== null && dockConfig.pinned !== undefined ? dockConfig.pinned : defaultPinned

    function isPinned(id) { return pinned.includes(id); }
    function pin(id) {
        if (isPinned(id) || DesktopEntries.byId(id) === null) return;   // only installed apps
        dockConfig.pinned = pinned.concat([id]);
        dockStore.writeAdapter();
    }
    function unpin(id) {
        dockConfig.pinned = pinned.filter(x => x !== id);
        dockStore.writeAdapter();
    }

    // Visible applications, A–Z.
    readonly property var all: DesktopEntries.applications.values
        .filter(e => !e.noDisplay && e.name !== "")
        .sort((a, b) => a.name.localeCompare(b.name))
    // KDE settings pages: kcm_*.desktop are NoDisplay, so DesktopEntries.applications skips them;
    // list their ids once and resolve each with byId().
    property var settingsIds: []
    readonly property var settingsPages: settingsIds.map(id => DesktopEntries.byId(id))
        .filter(e => e !== null && e.name !== "" && !e.id.startsWith("kcm_mobile_"))   // Plasma Mobile pages
    readonly property var recent: state.recent.map(id => DesktopEntries.byId(id)).filter(e => e !== null)

    function entry(id) { return DesktopEntries.byId(id); }

    function launch(id) {
        const e = DesktopEntries.byId(id);
        if (!e) return;
        e.execute();
        if (!id.startsWith("kcm_")) {
            state.recent = [id].concat(state.recent.filter(x => x !== id)).slice(0, 8);
            store.writeAdapter();
        }
    }

    // Ranked search over apps and settings pages. Returns [{ entry, kind: "app"|"setting" }].
    function search(query) {
        const q = query.trim().toLowerCase();
        if (q === "") return [];
        const rank = list => list.map(e => ({ e: e, s: score(e, q) }))
                                 .filter(x => x.s > 0)
                                 .sort((a, b) => (b.s - a.s) || a.e.name.localeCompare(b.e.name));
        const apps = rank(all).slice(0, 24);
        const settings = rank(settingsPages).slice(0, 6);
        const a = apps.map(x => ({ entry: x.e, kind: "app" }));
        const st = settings.map(x => ({ entry: x.e, kind: "setting" }));
        // Settings first when their best match is clearly better than the best app match.
        const settingsFirst = settings.length > 0 && (apps.length === 0 || settings[0].s > apps[0].s);
        return settingsFirst ? st.concat(a) : a.concat(st);
    }

    function norm(s) { return s.toLowerCase().replace(/[^a-z0-9]/g, ""); }

    function score(e, q) {
        const name = e.name.toLowerCase();
        if (name === q) return 100;
        if (name.startsWith(q)) return 90;
        if (name.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 80;
        if (name.includes(q)) return 60;
        if ((e.genericName || "").toLowerCase().includes(q)) return 50;
        if ((e.keywords || []).some(k => k.toLowerCase().startsWith(q))) return 40;
        if ((e.comment || "").toLowerCase().includes(q)) return 20;
        // Ignore punctuation and spaces: "wifi" matches "Wi-Fi".
        const nq = norm(q);
        if (nq.length >= 3 && norm([e.name, e.genericName || "", (e.keywords || []).join(" ")].join(" ")).includes(nq)) return 30;
        return 0;
    }

    // User dock configuration, ~/.config/astra/dock.json
    FileView {
        id: dockStore
        path: Quickshell.env("HOME") + "/.config/astra/dock.json"
        printErrors: false
        JsonAdapter {
            id: dockConfig
            property int schema: 1
            property var pinned: null     // null = use defaults
        }
    }

    // Recently launched apps, persisted in ~/.local/state/astra/launcher.json
    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.local/state/astra/launcher.json"
        printErrors: false
        JsonAdapter {
            id: state
            property var recent: []
        }
    }
    Process {
        id: listSettings
        command: ["sh", "-c", "ls /usr/share/applications/kcm_*.desktop \"$HOME\"/.local/share/applications/kcm_*.desktop 2>/dev/null | xargs -r -n1 basename | sed 's/\\.desktop$//' | sort -u"]
        stdout: StdioCollector { onStreamFinished: root.settingsIds = text.split("\n").filter(s => s !== "") }
    }
    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", Quickshell.env("HOME") + "/.local/state/astra", Quickshell.env("HOME") + "/.config/astra"]);
        listSettings.running = true;
    }
}
