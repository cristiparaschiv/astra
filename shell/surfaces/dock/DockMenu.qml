import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import org.kde.kirigami as Kirigami
import qs.style
import qs.services

// Right-click menu for a dock item: app actions, new window, pin/unpin, close.
PanelWindow {
    id: menu
    required property string screenName
    readonly property bool open: ShellState.popup === "dockmenu" && ShellState.screenName === screenName
    readonly property var item: ShellState.dockMenuItem
    readonly property bool running: item !== null && item.run !== null
    readonly property var appActions: item && item.entry ? item.entry.actions : []

    visible: open
    // Bottom dock / taskbar: above the item. Side dock: beside the dock, level with the item.
    readonly property string edge: DesktopLayout.taskbar ? "bottom" : DesktopLayout.dockEdge
    readonly property int dockThickness: Tokens.dockIconSize + Tokens.spaceMd + Tokens.dockPadding * 2 + Tokens.dockMargin + Tokens.spaceSm
    anchors { bottom: edge === "bottom"; left: edge !== "right"; right: edge === "right"; top: edge !== "bottom" }
    margins {
        bottom: edge !== "bottom" ? 0 : DesktopLayout.taskbar ? DesktopLayout.panelHeight + Tokens.spaceSm : dockThickness
        left: edge === "bottom" ? Math.max(Tokens.spaceSm, ShellState.dockMenuX - implicitWidth / 2)
            : edge === "left" ? dockThickness : 0
        right: edge === "right" ? dockThickness : 0
        top: edge === "bottom" ? 0 : Math.max(Tokens.spaceSm, ShellState.dockMenuY - implicitHeight / 2)
    }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "astra-dockmenu"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 240
    implicitHeight: column.implicitHeight + Tokens.spaceSm * 2
    color: "transparent"

    component MenuEntry: Rectangle {
        id: entry
        property string icon: ""
        property string text: ""
        signal triggered()
        Layout.fillWidth: true
        implicitHeight: 32
        radius: Tokens.radiusSm
        color: mouse.containsMouse ? Tokens.surfaceHover : "transparent"
        RowLayout {
            anchors { fill: parent; leftMargin: Tokens.spaceSm; rightMargin: Tokens.spaceSm }
            spacing: Tokens.spaceSm
            Kirigami.Icon { Layout.preferredWidth: 16; Layout.preferredHeight: 16; source: Tokens.symbolic(entry.icon); fallback: entry.icon; isMask: true; color: Tokens.text; visible: entry.icon !== "" }
            Item { Layout.preferredWidth: 16; visible: entry.icon === "" }
            Text { Layout.fillWidth: true; text: entry.text; color: Tokens.text; font.pixelSize: Tokens.fontMd; elide: Text.ElideRight }
        }
        MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: { ShellState.close(); entry.triggered(); } }
    }

    Rectangle {
        anchors.fill: parent
        radius: Tokens.radiusMd
        color: Tokens.surface
        border.color: Tokens.border
        focus: true
        Keys.onEscapePressed: ShellState.close()

        ColumnLayout {
            id: column
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Tokens.spaceSm }
            spacing: 0

            Text {   // header: app name
                Layout.fillWidth: true
                Layout.leftMargin: Tokens.spaceSm; Layout.bottomMargin: Tokens.spaceXs
                text: menu.item ? (menu.item.entry ? menu.item.entry.name : (menu.item.run ? menu.item.run.appName : menu.item.id)) : ""
                color: Tokens.textMuted; font.pixelSize: Tokens.fontSm; font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Repeater {   // the app's own actions (e.g. "New private window")
                model: menu.appActions
                delegate: MenuEntry {
                    required property var modelData
                    icon: modelData.icon || ""
                    text: modelData.name
                    onTriggered: modelData.execute()
                }
            }
            MenuEntry {
                visible: menu.item !== null && menu.item.entry !== null && menu.appActions.length === 0
                icon: "window-new"; text: "New window"
                onTriggered: Apps.launch(menu.item.id)
            }
            Rectangle { Layout.fillWidth: true; Layout.topMargin: Tokens.spaceXs; Layout.bottomMargin: Tokens.spaceXs; height: 1; color: Tokens.border; visible: menu.item !== null && menu.item.entry !== null }
            MenuEntry {
                visible: menu.item !== null && menu.item.entry !== null
                icon: menu.item && Apps.isPinned(menu.item.id) ? "window-unpin" : "window-pin"
                text: menu.item && Apps.isPinned(menu.item.id) ? qsTr("Unpin from dock") : qsTr("Pin to dock")
                onTriggered: Apps.isPinned(menu.item.id) ? Apps.unpin(menu.item.id) : Apps.pin(menu.item.id)
            }
            MenuEntry {
                visible: menu.running
                icon: "window-close"
                text: menu.running ? qsTr("Close %n window(s)", "", menu.item.run.rows.length) : ""
                onTriggered: Windows.closeApp(menu.item.run)
            }
        }
    }
}
