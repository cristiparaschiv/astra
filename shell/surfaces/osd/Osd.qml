import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import org.kde.kirigami as Kirigami
import qs.style
import qs.services
import Astra.Bridge as Bridge

// On-screen display for volume, brightness and short messages (keyboard layout, Wi-Fi on/off, …).
// Driven by KDE components calling org.kde.osdService, which Astra.Bridge provides.
PanelWindow {
    id: osd
    anchors { bottom: true }
    margins { bottom: 110 }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "astra-osd"
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 300
    implicitHeight: 56
    visible: card.opacity > 0
    color: "transparent"
    mask: Region {}   // never takes input

    property string kind: ""
    property int value: 0
    property int maximum: 100
    property string text: ""
    property string icon: ""
    readonly property bool isLevel: kind !== "text"

    function iconFor(kind, v) {
        if (kind === "volume") return v <= 0 ? "audio-volume-muted" : v < 34 ? "audio-volume-low" : v < 67 ? "audio-volume-medium" : "audio-volume-high";
        if (kind === "microphone") return v <= 0 ? "microphone-sensitivity-muted" : "audio-input-microphone";
        return "";
    }

    Connections {
        target: Bridge.ShellCompat
        function onOsd(kind, value, maximum, text, icon) {
            osd.kind = kind; osd.value = value; osd.maximum = maximum > 0 ? maximum : 100;
            osd.text = text; osd.icon = icon !== "" ? icon : osd.iconFor(kind, value);
            card.opacity = 1;
            hideTimer.restart();
        }
        function onHideOsd() { card.opacity = 0; }
    }
    Timer { id: hideTimer; interval: 1500; onTriggered: card.opacity = 0 }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: height / 2
        color: Tokens.surface
        border.color: Tokens.border
        opacity: 0
        Behavior on opacity { NumberAnimation { duration: Tokens.motionNormal } }

        RowLayout {
            anchors { fill: parent; leftMargin: Tokens.spaceLg; rightMargin: Tokens.spaceLg }
            spacing: Tokens.spaceMd
            Kirigami.Icon { Layout.preferredWidth: 22; Layout.preferredHeight: 22; source: Tokens.symbolic(osd.icon); fallback: osd.icon; isMask: true; color: Tokens.text }
            Rectangle {   // level bar
                visible: osd.isLevel
                Layout.fillWidth: true
                implicitHeight: 6; radius: 3
                color: Tokens.surfaceHover
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, osd.value / osd.maximum)); height: parent.height; radius: 3
                    color: Tokens.accent
                    Behavior on width { NumberAnimation { duration: Tokens.motionFast } }
                }
            }
            Text {
                visible: osd.isLevel
                Layout.preferredWidth: 34
                horizontalAlignment: Text.AlignRight
                text: Math.round(osd.value) + ""
                color: Tokens.text; font.pixelSize: Tokens.fontMd; font.weight: Font.DemiBold
            }
            Text {
                visible: !osd.isLevel
                Layout.fillWidth: true
                text: osd.text
                color: Tokens.text; font.pixelSize: Tokens.fontMd
                elide: Text.ElideRight
            }
        }
    }
}
