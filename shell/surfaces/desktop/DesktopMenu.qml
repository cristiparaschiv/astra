import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import org.kde.kirigami as Kirigami
import qs.style
import qs.services

// Right-click menu on the desktop: wallpaper, appearance, displays, settings.
PanelWindow {
    id: menu
    required property string screenName
    readonly property bool open: ShellState.popup === "desktopmenu" && ShellState.screenName === screenName
    visible: open
    anchors { top: true; left: true }
    margins { left: ShellState.menuX; top: ShellState.menuY }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "astra-desktopmenu"
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 230
    implicitHeight: column.implicitHeight + Tokens.spaceSm * 2
    color: "transparent"

    component Entry: Rectangle {
        id: e
        property string icon: ""
        property string text: ""
        signal triggered()
        Layout.fillWidth: true
        implicitHeight: 32
        radius: Tokens.radiusSm
        color: m.containsMouse ? Tokens.surfaceHover : "transparent"
        RowLayout {
            anchors { fill: parent; leftMargin: Tokens.spaceSm; rightMargin: Tokens.spaceSm }
            spacing: Tokens.spaceSm
            Kirigami.Icon { Layout.preferredWidth: 16; Layout.preferredHeight: 16; source: Tokens.symbolic(e.icon); fallback: e.icon; isMask: true; color: Tokens.text }
            Text { Layout.fillWidth: true; text: e.text; color: Tokens.text; font.pixelSize: Tokens.fontMd }
        }
        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: e.triggered() }
    }

    Rectangle {
        anchors.fill: parent
        radius: Tokens.radiusMd
        color: Tokens.surface
        border.color: Tokens.border
        ColumnLayout {
            id: column
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Tokens.spaceSm }
            spacing: 0
            Entry { icon: "preferences-desktop-wallpaper"; text: "Change wallpaper…"; onTriggered: ShellState.toggle("appearance", menu.screenName) }
            Entry { icon: "applications-graphics"; text: "Appearance & layout…"; onTriggered: ShellState.toggle("appearance", menu.screenName) }
            Rectangle { Layout.fillWidth: true; Layout.topMargin: 4; Layout.bottomMargin: 4; height: 1; color: Tokens.border }
            Entry { icon: "video-display"; text: "Display settings"; onTriggered: { ShellState.close(); Quickshell.execDetached(["systemsettings", "kcm_kscreen"]); } }
            Entry { icon: "configure"; text: "System settings"; onTriggered: { ShellState.close(); Apps.launch("systemsettings"); } }
        }
    }
}
