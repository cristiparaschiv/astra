// Astra Shell entry point (ARCHITECTURE §3.3). Run: qs -p <this file>
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.surfaces.panel
import qs.surfaces.dock
import qs.surfaces.desktop
import qs.surfaces.notifications

ShellRoot {
    Variants {
        model: Quickshell.screens
        Scope {
            id: perScreen
            required property var modelData
            Wallpaper { screen: perScreen.modelData }
            Panel { screen: perScreen.modelData }
            Dock { screen: perScreen.modelData }
        }
    }
    Popups {}

    // Test hooks (session-local), e.g.: qs -p ~/astra/shell/shell.qml ipc call astra dock
    IpcHandler {
        target: "astra"
        function dock(): string {
            return Windows.apps.map(a => a.appId + (a.active ? "*" : "") + "×" + a.rows.length).join(" ")
                + " | pinned: " + Apps.pinned.join(" ");
        }
        function desktops(): string { return Desktops.currentIndex + 1 + "/" + Desktops.count; }
        function switchDesktop(n: int): void { Desktops.switchTo(n); }
        function launch(id: string): void { Apps.launch(id); }
        function activate(appId: string): void {
            Windows.activateApp(Windows.apps.find(a => a.appId === appId));
        }
    }
}
