pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Applies appearance choices everywhere: shell tokens (via Appearance state), KDE apps (colour
// scheme + accent), icons (WhiteSur red light/dark), Konsole profile, lock-screen wallpaper.
Singleton {
    id: root

    readonly property string themeKey: Tokens.themeKey

    // ---- Consent for existing users (PRD §6.1) ----------------------------------------------
    // Current KDE colour scheme of the user's apps (read once at start).
    property string appsScheme: ""
    property bool backupExists: false
    readonly property bool appsAreAstra: appsScheme.startsWith("Astra")
    // Astra may change the apps' look if the user agreed, or if apps already use Astra's look
    // (new users get it from the system defaults).
    readonly property bool manageApps: Appearance.appsLook === "astra" || (Appearance.appsLook === "" && appsAreAstra)
    readonly property bool needsConsent: Appearance.appsLook === "" && appsScheme !== "" && !appsAreAstra
    readonly property string backupDir: Quickshell.env("HOME") + "/.local/state/astra/look-backup"

    function refreshAppsLook() { reader.running = true; }
    Process {
        id: reader
        command: ["sh", "-c", "echo scheme=$(kreadconfig6 --file kdeglobals --group General --key ColorScheme); [ -d '" + root.backupDir + "' ] && echo backup=1 || echo backup=0"]
        stdout: StdioCollector {
            onStreamFinished: {
                for (const line of text.split("\n")) {
                    if (line.startsWith("scheme=")) root.appsScheme = line.slice(7) || "BreezeLight";
                    if (line.startsWith("backup=")) root.backupExists = line.endsWith("1");
                }
            }
        }
    }
    Component.onCompleted: refreshAppsLook()

    // Back up the user's KDE look (first time only), then apply Astra's look-and-feel and theme.
    function useAstraLook() {
        Appearance.setAppsLook("astra");
        Quickshell.execDetached(["sh", "-c",
            "d='" + backupDir + "'; if [ ! -d \"$d\" ]; then mkdir -p \"$d\" && cd ~/.config && "
            + "cp -a kdeglobals kwinrc ksplashrc kscreenlockerrc kcminputrc plasmarc konsolerc kdedefaults \"$d\"/ 2>/dev/null; fi; "
            + "plasma-apply-lookandfeel -a org.astra.ember.desktop"]);
        backupExists = true;
        applyKde();
        appsScheme = Themes.all[themeKey].kdeScheme;
    }
    // Put the user's previous look back (the shell itself stays Astra).
    function restorePreviousLook() {
        Appearance.setAppsLook("own");
        Quickshell.execDetached(["sh", "-c",
            "d='" + backupDir + "'; [ -d \"$d\" ] || exit 0; cd \"$d\" && cp -a kdeglobals kwinrc ksplashrc kscreenlockerrc kcminputrc plasmarc konsolerc ~/.config/ 2>/dev/null; "
            + "[ -d kdedefaults ] && rm -rf ~/.config/kdedefaults && cp -a kdedefaults ~/.config/; "
            + "s=$(kreadconfig6 --file \"$d/kdeglobals\" --group General --key ColorScheme); [ -n \"$s\" ] || s=$(kreadconfig6 --file \"$d/kdedefaults/kdeglobals\" --group General --key ColorScheme); "
            + "i=$(kreadconfig6 --file \"$d/kdeglobals\" --group Icons --key Theme); [ -n \"$i\" ] || i=$(kreadconfig6 --file \"$d/kdedefaults/kdeglobals\" --group Icons --key Theme); "
            + "plasma-apply-colorscheme \"${s:-BreezeLight}\"; /usr/libexec/plasma-changeicons \"${i:-breeze}\"; qdbus-qt6 org.kde.KWin /KWin reconfigure"]);
        restoreReread.restart();
    }
    Timer { id: restoreReread; interval: 1500; onTriggered: root.refreshAppsLook() }
    readonly property bool dark: Tokens.t.mode !== "light"
    readonly property string accentKey: Appearance.accent !== "" ? Appearance.accent : "crimson"

    function accentHex(key, mode) {
        const a = Themes.accents.find(x => x.key === key);
        return a ? a[mode] : "";
    }

    function setStyle(mode) {          // "dark" | "light"
        const cur = Themes.all[themeKey];
        const key = cur.mode === mode ? themeKey : cur.pair;
        if (!key || !Themes.all[key]) return;
        Appearance.set(key, Appearance.accent, Appearance.wallpaper);
        applyKde();
    }
    function setAccent(key) {
        Appearance.set(Appearance.theme !== "" ? Appearance.theme : themeKey, key === "crimson" ? "" : key, Appearance.wallpaper);
        applyKde();
    }
    // Accessibility: reduce motion, high contrast, text size (shell + KDE apps).
    function setAccessibility(reduceMotion, highContrast, textScale) {
        Appearance.setAccessibility(reduceMotion, highContrast, textScale);
        const pt = Math.round(10 * textScale), small = Math.max(7, Math.round(8 * textScale));
        const font = (family, size, weight) => family + "," + size + ",-1,5," + weight + ",0,0,0,0,0,0,0,0,0,0,1";
        const k = (group, key, value) => "kwriteconfig6 --file kdeglobals --group " + group + " --key " + key + " '" + value + "'; ";
        Quickshell.execDetached(["sh", "-c",
            k("KDE", "AnimationDurationFactor", reduceMotion ? "0" : "0.75")
            + k("General", "font", font("Inter", pt, 400)) + k("General", "menuFont", font("Inter", pt, 400))
            + k("General", "toolBarFont", font("Inter", pt, 400)) + k("General", "smallestReadableFont", font("Inter", small, 400))
            + k("General", "fixed", font("JetBrains Mono", pt, 400)) + k("WM", "activeFont", font("Inter", pt, 500))
            + "qdbus-qt6 org.kde.KWin /KWin reconfigure"]);
        applyKde();
    }

    function setWallpaper(path) {      // "" = the theme's own wallpaper
        Appearance.set(Appearance.theme !== "" ? Appearance.theme : themeKey, Appearance.accent, path);
        applyLockScreen();
    }

    // KDE side: colour scheme (+ accent), icon theme, Konsole colours.
    function applyKde() {
        applyTimer.restart();          // after Tokens has re-evaluated the new theme
    }
    Timer {
        id: applyTimer
        interval: 50
        onTriggered: {
            root.applyLockScreen();
            if (!root.manageApps) return;              // the user keeps their own look for apps
            const t = Themes.all[root.themeKey];
            const cmd = ["plasma-apply-colorscheme", t.kdeScheme];
            if (Appearance.accent !== "") cmd.push("--accent-color", root.accentHex(Appearance.accent, t.mode));
            const konsoleProfile = Quickshell.env("HOME") + "/.local/share/konsole/Astra.profile";
            Quickshell.execDetached(["sh", "-c",
                (Appearance.accent === "" ? "kwriteconfig6 --file kdeglobals --group General --key AccentColor --delete; " : "")
                + cmd.map(a => "'" + a + "'").join(" ") + "; "
                + "/usr/libexec/plasma-changeicons '" + t.iconTheme + "'; "
                + "mkdir -p ~/.local/share/konsole; [ -f '" + konsoleProfile + "' ] || cp /usr/share/konsole/Astra.profile '" + konsoleProfile + "' 2>/dev/null; "
                + "kwriteconfig6 --file '" + konsoleProfile + "' --group Appearance --key ColorScheme '" + t.kdeScheme + "'; "
                + root.appStyleCommands(t)]);
            root.appsScheme = t.kdeScheme;
        }
    }
    // ---- App style (ADR 0012): Astra's Kvantum theme (WhiteSur style, Astra colours) + WhiteSur title bars ----
    // Kvantum theme names match the KDE colour schemes (AstraEmber, AstraEmberLight, AstraEmberHighContrast).
    readonly property string libexecDir: Quickshell.env("ASTRA_LIBEXEC") || "/usr/libexec/astra"
    readonly property string kvantumMaps: Quickshell.env("ASTRA_KVANTUM_MAPS") || "/usr/share/astra/kvantum"
    readonly property string kvantumTemplates: Quickshell.env("ASTRA_KVANTUM_TEMPLATES") || "/usr/share/Kvantum/WhiteSur"
    function q(v) { return "'" + String(v).replace(/'/g, "") + "'"; }
    function appStyleCommands(t) {
        const name = t.kdeScheme;
        const accent = Appearance.accent !== "" ? root.accentHex(Appearance.accent, t.mode) : "";
        // A per-user copy only when it differs from the system theme (custom accent), so package updates
        // of the system theme still reach users with the default accent.
        const build = "python3 " + q(root.libexecDir + "/kvantum-theme") + " " + q(root.kvantumMaps + "/" + name + ".json")
            + " --templates " + q(root.kvantumTemplates) + (accent ? " --accent " + q(accent) : "")
            + (Quickshell.env("ASTRA_AURORAE_TEMPLATES") ? " --aurorae-templates " + q(Quickshell.env("ASTRA_AURORAE_TEMPLATES")) : "")
            + " >/dev/null";
        // (the per-user build also writes the title bars to ~/.local/share/aurorae; remove those too)
        const kvantum = accent
            ? build
            : "if [ -d /usr/share/Kvantum/" + name + " ]; then rm -rf ~/.config/Kvantum/" + name
              + " ~/.local/share/aurorae/themes/" + name + "; else " + build + "; fi";
        return kvantum + "; "
            + "kwriteconfig6 --file ~/.config/Kvantum/kvantum.kvconfig --group General --key theme " + q(name) + "; "
            + "kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle kvantum --notify; "
            + "kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.kwin.aurorae; "
            + "kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme "
            + q("__aurorae__svg__" + name) + "; "
            + root.buttonCommands() + "qdbus-qt6 org.kde.KWin /KWin reconfigure; "
            + root.gtkCommands(t, accent);
    }
    // GTK apps (and Flatpaks): Astra's GTK theme, built per user (~/.local/share/themes, which Flatpaks can
    // read) with the current accent; dark/light preference and title-bar buttons like the KDE side.
    readonly property string gtkSource: Quickshell.env("ASTRA_GTK_SOURCE") || "/usr/share/themes"
    function gtkCommands(t, accent) {
        const name = t.kdeScheme, dark = t.mode !== "light";
        const layout = DesktopLayout.taskbar ? "icon:minimize,maximize,close" : "close,minimize,maximize:icon";
        let c = "python3 " + q(root.libexecDir + "/gtk-theme") + " " + q(root.kvantumMaps + "/" + name + ".json")
              + " --source " + q(root.gtkSource) + (accent ? " --accent " + q(accent) : "") + " >/dev/null; ";
        for (const v of ["3.0", "4.0"]) {
            const f = "~/.config/gtk-" + v + "/settings.ini";
            c += "mkdir -p ~/.config/gtk-" + v + "; "
               + "kwriteconfig6 --file " + f + " --group Settings --key gtk-theme-name " + q(name) + "; "
               + "kwriteconfig6 --file " + f + " --group Settings --key gtk-application-prefer-dark-theme " + (dark ? "true" : "false") + "; "
               + "kwriteconfig6 --file " + f + " --group Settings --key gtk-decoration-layout " + q(layout) + "; ";
        }
        c += "gsettings set org.gnome.desktop.interface gtk-theme " + q(name) + " 2>/dev/null; "
           + "gsettings set org.gnome.desktop.interface color-scheme " + (dark ? "prefer-dark" : "default") + " 2>/dev/null; "
           + "gsettings set org.gnome.desktop.wm.preferences button-layout " + q(layout) + " 2>/dev/null; "
           // Flatpaks can't see system themes: let them read the user's theme folders and GTK/Kvantum settings
           // (classic GTK apps then follow the same choice; libadwaita apps ignore themes by design).
           + "flatpak override --user --filesystem=xdg-data/themes:ro --filesystem=xdg-config/gtk-3.0:ro"
           + " --filesystem=xdg-config/gtk-4.0:ro --filesystem=xdg-config/Kvantum:ro 2>/dev/null";
        return c;
    }
    // Window buttons: left (close, minimise, maximise) like macOS for the Astra and macOS-like layouts,
    // right (minimise, maximise, close) for the Windows-like layout.
    function buttonCommands() {
        const left = DesktopLayout.taskbar ? "" : "XIA", right = DesktopLayout.taskbar ? "IAX" : "";
        return "kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft " + q(left) + "; "
             + "kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight " + q(right) + "; ";
    }
    Connections {
        target: DesktopLayout
        function onLayoutChanged() {
            if (root.manageApps) root.applyKde();      // window buttons (KDE and GTK) follow the layout
        }
    }

    function applyLockScreen() {
        Quickshell.execDetached(["kwriteconfig6", "--file", "kscreenlockerrc", "--group", "Greeter", "--group", "Wallpaper",
                                 "--group", "org.kde.image", "--group", "General", "--key", "Image", "file://" + Tokens.wallpaper]);
    }
}
