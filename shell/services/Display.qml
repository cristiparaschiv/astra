pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Brightness (KDE PowerDevil org.kde.ScreenBrightness) and night light (KWin).
// Reads via busctl until Astra.Bridge provides D-Bus access (ARCHITECTURE §3.4).
Singleton {
    id: root

    property string brightnessDisplay: ""
    readonly property bool brightnessAvailable: brightnessDisplay !== ""
    property real brightness: 1.0          // 0..1
    property int maxBrightness: 1
    property bool nightLightAvailable: false
    property bool nightLightEnabled: false

    function refresh() { reader.running = true; }

    function setBrightness(v) {
        brightness = Math.max(0.05, Math.min(1, v));
        writeThrottle.restart();
    }
    function setNightLight(on) {
        nightLightEnabled = on;
        Quickshell.execDetached(["sh", "-c",
            "kwriteconfig6 --file kwinrc --group NightColor --key Active " + (on ? "true" : "false")
            + " && qdbus-qt6 org.kde.KWin /KWin reconfigure"]);
        refreshLater.restart();
    }

    Timer {
        id: writeThrottle
        interval: 40
        onTriggered: Quickshell.execDetached(["busctl", "--user", "call", "org.kde.ScreenBrightness",
            "/org/kde/ScreenBrightness/" + root.brightnessDisplay, "org.kde.ScreenBrightness.Display",
            "SetBrightness", "iu", String(Math.round(root.brightness * root.maxBrightness)), "0"])
    }
    Timer { id: refreshLater; interval: 800; onTriggered: root.refresh() }

    Process {
        id: reader
        command: ["sh", "-c", `
            p() { busctl --user get-property "$@" 2>/dev/null | cut -d' ' -f2- | tr -d '"'; }
            d=$(p org.kde.ScreenBrightness /org/kde/ScreenBrightness org.kde.ScreenBrightness DisplaysDBusNames | cut -d' ' -f2)
            echo "display=$d"
            if [ -n "$d" ]; then
              echo "brightness=$(p org.kde.ScreenBrightness /org/kde/ScreenBrightness/$d org.kde.ScreenBrightness.Display Brightness)"
              echo "max=$(p org.kde.ScreenBrightness /org/kde/ScreenBrightness/$d org.kde.ScreenBrightness.Display MaxBrightness)"
            fi
            echo "nlavailable=$(p org.kde.KWin /org/kde/KWin/NightLight org.kde.KWin.NightLight available)"
            echo "nlenabled=$(p org.kde.KWin /org/kde/KWin/NightLight org.kde.KWin.NightLight enabled)"
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                const kv = {};
                for (const line of text.split("\n")) {
                    const i = line.indexOf("=");
                    if (i > 0) kv[line.slice(0, i)] = line.slice(i + 1).trim();
                }
                root.brightnessDisplay = kv.display || "";
                const max = parseInt(kv.max || "0");
                if (max > 0) {
                    root.maxBrightness = max;
                    root.brightness = parseInt(kv.brightness || "0") / max;
                }
                root.nightLightAvailable = kv.nlavailable === "true";
                root.nightLightEnabled = kv.nlenabled === "true";
            }
        }
    }

    Component.onCompleted: refresh()
}
