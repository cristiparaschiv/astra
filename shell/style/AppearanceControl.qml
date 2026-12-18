pragma Singleton
import QtQuick
import Quickshell
import qs.services

// Applies appearance choices everywhere: shell tokens (via Appearance state), KDE apps (colour
// scheme + accent), icons (Papirus light/dark), Konsole profile, lock-screen wallpaper.
Singleton {
    id: root

    readonly property string themeKey: Tokens.themeKey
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
            const t = Themes.all[root.themeKey];
            const cmd = ["plasma-apply-colorscheme", t.kdeScheme];
            if (Appearance.accent !== "") cmd.push("--accent-color", root.accentHex(Appearance.accent, t.mode));
            const konsoleProfile = Quickshell.env("HOME") + "/.local/share/konsole/Astra.profile";
            Quickshell.execDetached(["sh", "-c",
                (Appearance.accent === "" ? "kwriteconfig6 --file kdeglobals --group General --key AccentColor --delete; " : "")
                + cmd.map(a => "'" + a + "'").join(" ") + "; "
                + "/usr/libexec/plasma-changeicons '" + t.iconTheme + "'; "
                + "mkdir -p ~/.local/share/konsole; [ -f '" + konsoleProfile + "' ] || cp /usr/share/konsole/Astra.profile '" + konsoleProfile + "' 2>/dev/null; "
                + "kwriteconfig6 --file '" + konsoleProfile + "' --group Appearance --key ColorScheme '" + t.kdeScheme + "'"]);
            root.applyLockScreen();
        }
    }
    function applyLockScreen() {
        Quickshell.execDetached(["kwriteconfig6", "--file", "kscreenlockerrc", "--group", "Greeter", "--group", "Wallpaper",
                                 "--group", "org.kde.image", "--group", "General", "--key", "Image", "file://" + Tokens.wallpaper]);
    }
}
