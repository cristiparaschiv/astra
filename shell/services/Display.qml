pragma Singleton
import QtQuick
import Quickshell
import Astra.Bridge as Bridge

// Brightness (KDE PowerDevil org.kde.ScreenBrightness) and night light (KWin), via Astra.Bridge:
// live D-Bus properties, no polling.
Singleton {
    id: root

    readonly property string brightnessDisplay: displays.valid && displays.value && displays.value.length > 0 ? displays.value[0] : ""
    readonly property bool brightnessAvailable: brightnessDisplay !== "" && maxBrightness.valid && maxBrightness.value > 0
    readonly property real brightness: brightnessAvailable && current.valid ? current.value / maxBrightness.value : 1.0
    readonly property bool nightLightAvailable: nlAvailable.valid && nlAvailable.value === true
    readonly property bool nightLightEnabled: nlEnabled.valid && nlEnabled.value === true

    function refresh() { displays.refresh(); current.refresh(); nlEnabled.refresh(); }

    property real pending: -1
    function setBrightness(v) {
        pending = Math.max(0.05, Math.min(1, v));
        writeThrottle.restart();
    }
    function setNightLight(on) {
        // KWin has no D-Bus setter for the night light switch; it's a config key + reconfigure.
        Quickshell.execDetached(["kwriteconfig6", "--file", "kwinrc", "--group", "NightColor", "--key", "Active", on ? "true" : "false"]);
        reconfigureLater.restart();
    }

    Timer {
        id: writeThrottle
        interval: 30
        onTriggered: Bridge.DBus.call("org.kde.ScreenBrightness", "/org/kde/ScreenBrightness/" + root.brightnessDisplay,
                                      "org.kde.ScreenBrightness.Display", "SetBrightness",
                                      [Math.round(root.pending * maxBrightness.value), 0], "iu")
    }
    Timer { id: reconfigureLater; interval: 150; onTriggered: Bridge.KWin.reconfigure() }

    Bridge.DBusProperty {
        id: displays
        service: "org.kde.ScreenBrightness"; path: "/org/kde/ScreenBrightness"
        iface: "org.kde.ScreenBrightness"; name: "DisplaysDBusNames"
    }
    Bridge.DBusProperty {
        id: current
        service: "org.kde.ScreenBrightness"; path: "/org/kde/ScreenBrightness/" + root.brightnessDisplay
        iface: "org.kde.ScreenBrightness.Display"; name: "Brightness"
    }
    Bridge.DBusProperty {
        id: maxBrightness
        service: "org.kde.ScreenBrightness"; path: "/org/kde/ScreenBrightness/" + root.brightnessDisplay
        iface: "org.kde.ScreenBrightness.Display"; name: "MaxBrightness"
    }
    Bridge.DBusProperty {
        id: nlAvailable
        service: "org.kde.KWin"; path: "/org/kde/KWin/NightLight"; iface: "org.kde.KWin.NightLight"; name: "available"
    }
    Bridge.DBusProperty {
        id: nlEnabled
        service: "org.kde.KWin"; path: "/org/kde/KWin/NightLight"; iface: "org.kde.KWin.NightLight"; name: "enabled"
    }
}
