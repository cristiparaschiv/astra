// Astra Shell entry point (ARCHITECTURE §3.3). Run: qs -p <this file>
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.surfaces.panel
import qs.surfaces.dock
import qs.surfaces.desktop
import qs.surfaces.notifications
import qs.surfaces.quicksettings
import qs.surfaces.launcher
import qs.surfaces.osd
import qs.surfaces.welcome
import qs.surfaces.settings
import Astra.Bridge as Bridge
import qs.style

ShellRoot {
    Variants {
        model: Quickshell.screens
        Scope {
            id: perScreen
            required property var modelData
            Wallpaper { screen: perScreen.modelData; screenName: perScreen.modelData.name }
            DesktopMenu { screen: perScreen.modelData; screenName: perScreen.modelData.name }
            AppearancePage { screen: perScreen.modelData; screenName: perScreen.modelData.name }
            AccountsPage { screen: perScreen.modelData; screenName: perScreen.modelData.name }
            Panel { screen: perScreen.modelData; screenName: perScreen.modelData.name }
            Dock { screen: perScreen.modelData; screenName: perScreen.modelData.name }
            DockMenu { screen: perScreen.modelData; screenName: perScreen.modelData.name }
            Scrim { screen: perScreen.modelData; screenName: perScreen.modelData.name }
            QuickSettings { screen: perScreen.modelData; screenName: perScreen.modelData.name }
            Center { screen: perScreen.modelData; screenName: perScreen.modelData.name }
            Launcher { screen: perScreen.modelData; screenName: perScreen.modelData.name }
        }
    }
    Popups { screen: Quickshell.screens[0] }
    Osd { id: osdSurface; screen: Quickshell.screens[0] }
    Welcome { id: welcomeSurface; screen: Quickshell.screens[0] }

    // Plasma shell compatibility (Astra.Bridge): Meta key → launcher. Referencing ShellCompat
    // here also creates it at startup, so it claims org.kde.plasmashell (OSD service) right away.
    Connections {
        target: Bridge.ShellCompat
        function onLauncherRequested() { ShellState.toggle("launcher", Quickshell.screens[0].name); }
    }
    // Translations (qsTr): astra_<locale>.qm next to the shell, if one exists for the system language.
    Component.onCompleted: Bridge.I18n.load(Quickshell.shellDir + "/translations")

    // Close the login splash once our surfaces have had a moment to map.
    Timer { interval: 300; running: true; onTriggered: Bridge.ShellCompat.notifySplashReady() }

    // Test hooks (session-local), e.g.: qs -p ~/astra/shell/shell.qml ipc call astra dock
    IpcHandler {
        target: "astra"
        function dock(): string {
            return Windows.apps.map(a => a.appId + (a.active ? "*" : "") + "×" + a.rows.length).join(" ")
                + " | pinned: " + Apps.pinned.join(" ");
        }
        function windows(): string {
            return Windows.apps.map(a => a.appId + " | " + a.appName + " | " + a.title).join("\n");
        }
        function desktops(): string { return Desktops.currentIndex + 1 + "/" + Desktops.count; }
        function switchDesktop(n: int): void { Desktops.switchTo(n); }
        function launch(id: string): void { Apps.launch(id); }
        function pin(id: string): void { Apps.pin(id); }
        function unpin(id: string): void { Apps.unpin(id); }
        function checkUpdates(): void { Updates.checkNow(); }
        function welcome(): void { welcomeSurface.show(); }
        function appearanceScroll(f: real): void { ShellState.testScroll = f; }
        function accounts(): void { ShellState.toggle("accounts", Quickshell.screens[0].name); }
        function appearance(): void { ShellState.toggle("appearance", Quickshell.screens[0].name); }
        function style(mode: string): void { AppearanceControl.setStyle(mode); }
        function accent(key: string): void { AppearanceControl.setAccent(key); }
        function wallpaper(path: string): void { AppearanceControl.setWallpaper(path); }
        function a11y(reduceMotion: bool, highContrast: bool, textScale: real): void { AppearanceControl.setAccessibility(reduceMotion, highContrast, textScale); }
        function welcomeStep(n: int): void { welcomeSurface.step = n; }
        function layout(key: string): void { DesktopLayout.setLayout(key); }
        function dockEdge(edge: string): void { DesktopLayout.setDockEdge(edge); }
        function iconStyle(v: string): void { Appearance.setIconStyle(v); }
        function appsLook(): string { return "appsScheme=" + AppearanceControl.appsScheme + " manage=" + AppearanceControl.manageApps + " consent=" + AppearanceControl.needsConsent + " backup=" + AppearanceControl.backupExists + " decision=" + Appearance.appsLook; }
        function useAstraLook(): void { AppearanceControl.useAstraLook(); }
        function restoreLook(): void { AppearanceControl.restorePreviousLook(); }
        function clearNotifications(): void { Notifications.clearAll(); }
        function theme(key: string): void { if (Themes.all[key]) Appearance.setTheme(key, Themes.all[key].label); }
        function currentTheme(): string { return Tokens.themeKey; }
        function ackRollback(): void { Updates.acknowledgeRollback(); }
        function pinned(): string { return Apps.pinned.join(" "); }
        function search(q: string): string { return Apps.search(q).map(r => r.kind + ":" + r.entry.id).join(" "); }
        function probe(id: string): string {
            const v = DesktopEntries.applications.values;
            const e = DesktopEntries.byId(id);
            return "total=" + v.length + " noDisplay=" + v.filter(x => x.noDisplay).length
                + " kcm=" + v.filter(x => x.id.indexOf("kcm") >= 0).length
                + " byId(" + id + ")=" + (e ? e.name + " nd=" + e.noDisplay : "null")
                + " sample=" + v.slice(0, 3).map(x => x.id).join(",");
        }
        function apps(): string { return Apps.all.length + " apps, " + Apps.settingsPages.length + " settings pages, recent: " + Apps.recent.map(e => e.id).join(","); }
        function toggle(popup: string): void { ShellState.toggle(popup, Quickshell.screens[0].name); }
        function dnd(on: bool): void { Notifications.dnd = on; }
        function status(): string {
            return "net=" + Network.summary + " wifi=" + Network.wifiAvailable + " bt=" + Bluetooth.summary
                + " vol=" + Math.round(Audio.volume * 100) + (Audio.muted ? "(muted)" : "")
                + " out=" + Audio.label(Audio.sink) + " outputs=" + Audio.outputs.length
                + " profile=" + Power.profileName + " battery=" + (Power.hasBattery ? Power.percent : "none")
                + " brightness=" + (Display.brightnessAvailable ? Math.round(Display.brightness * 100) : "n/a")
                + " nightlight=" + (Display.nightLightAvailable ? Display.nightLightEnabled : "n/a")
                + " compat=" + Bridge.ShellCompat.registered
                + " updates=" + Updates.state + "/" + (Updates.stagedVersion || "-") + (Updates.rolledBack ? "/rolledback" : "")
                + " lastOsd=" + osdSurface.kind + ":" + (osdSurface.isLevel ? osdSurface.value : osdSurface.text)
                + " popup=" + (ShellState.popup || "none") + " notifications=" + Notifications.count + " live=" + Notifications.live.length + " unread=" + Notifications.unread + " popups=" + Notifications.popups.length + " dnd=" + Notifications.dnd;
        }
        function activate(appId: string): void {
            Windows.activateApp(Windows.apps.find(a => a.appId === appId));
        }
    }
}
