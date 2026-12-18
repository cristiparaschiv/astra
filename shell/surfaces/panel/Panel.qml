import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Wayland
import org.kde.kirigami as Kirigami
import qs.style
import qs.services
import qs.surfaces.dock

// The panel, arranged by the layout preset (services/Layout.qml):
//   astra   — top:    Applications · desktops ··· clock ··· tray · status
//   mac     — top:    Applications · desktops ············ tray · status · clock
//   windows — bottom: start · app icons ··················· tray · status · clock (two lines)
PanelWindow {
    id: panel
    required property string screenName
    anchors { top: !DesktopLayout.panelAtBottom; bottom: DesktopLayout.panelAtBottom; left: true; right: true }
    implicitHeight: DesktopLayout.panelHeight
    color: Tokens.surfaceGlass
    BackgroundEffect.blurRegion: Region { item: Tokens.blur ? panel.contentItem : null }

    readonly property int controlHeight: DesktopLayout.panelHeight - 8

    Rectangle {   // hairline on the edge facing the desktop
        anchors { left: parent.left; right: parent.right }
        y: DesktopLayout.panelAtBottom ? 0 : parent.height - 1
        height: 1
        color: Tokens.border
    }

    RowLayout {
        anchors { fill: parent; leftMargin: Tokens.spaceSm; rightMargin: Tokens.spaceSm }
        spacing: Tokens.spaceXs

        // Apps: "Applications" (top bar) or a start button with the Astra mark (taskbar)
        PanelButton {
            visible: !DesktopLayout.taskbar
            icon: "search"
            label: qsTr("Applications")
            implicitHeight: panel.controlHeight
            highlighted: ShellState.isOpen("launcher", panel.screenName)
            onClicked: ShellState.toggle("launcher", panel.screenName)
        }
        Rectangle {
            visible: DesktopLayout.taskbar
            implicitWidth: panel.controlHeight; implicitHeight: panel.controlHeight
            radius: Tokens.radiusSm
            color: ShellState.isOpen("launcher", panel.screenName) ? Tokens.surfaceRaised
                 : startMouse.containsMouse ? Tokens.surfaceHover : "transparent"
            activeFocusOnTab: visible
            Keys.onReturnPressed: ShellState.toggle("launcher", panel.screenName)
            Keys.onSpacePressed: ShellState.toggle("launcher", panel.screenName)
            Accessible.role: Accessible.Button
            Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
            Accessible.name: qsTr("Applications")
            Accessible.description: qsTr("Search for apps and settings")
            Accessible.onPressAction: ShellState.toggle("launcher", panel.screenName)
            FocusRing {}
            AstraMark { anchors.centerIn: parent; size: 26; scale: startMouse.pressed ? 0.92 : 1 }
            MouseArea { id: startMouse; anchors.fill: parent; hoverEnabled: true; onClicked: ShellState.toggle("launcher", panel.screenName) }
        }

        // Taskbar: pinned + running apps inline (Windows-like)
        Row {
            visible: DesktopLayout.taskbar
            Layout.leftMargin: Tokens.spaceXs
            spacing: 2
            Repeater {
                model: DesktopLayout.taskbar ? DockModel.items : []
                delegate: DockItem {
                    id: task
                    required property var modelData
                    item: modelData
                    iconSize: 28
                    height: panel.height
                    onMenuRequested: {
                        const x = task.mapToItem(panel.contentItem, task.width / 2, 0).x;
                        ShellState.openDockMenu(task.item, x, panel.screenName);
                    }
                }
            }
        }

        // Virtual desktops (top bar only; hidden when there is only one)
        Row {
            visible: !DesktopLayout.taskbar && Desktops.count > 1
            spacing: Tokens.spaceXs
            Layout.leftMargin: Tokens.spaceSm
            Repeater {
                model: Desktops.count
                delegate: Rectangle {
                    required property int index
                    readonly property bool current: index === Desktops.currentIndex
                    width: current ? 22 : 8; height: 8; radius: 4
                    anchors.verticalCenter: parent.verticalCenter
                    color: current ? Tokens.accent : Tokens.textMuted
                    opacity: current ? 1 : 0.6
                    Behavior on width { NumberAnimation { duration: Tokens.motionNormal; easing.type: Easing.OutCubic } }
                    MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: Desktops.switchTo(parent.index) }
                }
            }
        }

        Item { Layout.fillWidth: true }
        Loader { active: DesktopLayout.clockCentered; sourceComponent: clockComponent }
        Item { Layout.fillWidth: DesktopLayout.clockCentered }

        // System tray (StatusNotifierItem; watcher is kded6)
        Row {
            spacing: Tokens.spaceXs
            Repeater {
                model: SystemTray.items
                delegate: Item {
                    id: trayItem
                    required property var modelData
                    width: 26; height: panel.height
                    Accessible.role: Accessible.Button
                    Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
                    Accessible.name: trayItem.modelData.tooltipTitle || trayItem.modelData.title || trayItem.modelData.id
                    Accessible.onPressAction: trayItem.modelData.activate()
                    Rectangle {
                        anchors.centerIn: parent
                        width: 26; height: 26; radius: Tokens.radiusSm
                        color: trayMouse.containsMouse ? Tokens.surfaceHover : "transparent"
                    }
                    Image {
                        anchors.centerIn: parent
                        width: 16; height: 16
                        sourceSize: Qt.size(32, 32)
                        source: trayItem.modelData.icon
                    }
                    MouseArea {
                        id: trayMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton || trayItem.modelData.onlyMenu) {
                                const p = trayItem.mapToItem(null, 0, DesktopLayout.panelAtBottom ? 0 : trayItem.height);
                                trayItem.modelData.display(panel, p.x, p.y);
                            } else {
                                trayItem.modelData.activate();
                            }
                        }
                    }
                }
            }
        }

        // Status icons: opens quick settings
        Rectangle {
            implicitWidth: statusRow.implicitWidth + Tokens.spaceMd * 2
            implicitHeight: panel.controlHeight
            radius: Tokens.radiusSm
            color: ShellState.isOpen("quicksettings", panel.screenName) ? Tokens.surfaceRaised
                 : statusMouse.containsMouse ? Tokens.surfaceHover : "transparent"
            Row {
                id: statusRow
                anchors.centerIn: parent
                spacing: Tokens.spaceSm + 2
                Kirigami.Icon { width: 16; height: 16; source: Tokens.symbolic(Network.icon); fallback: Network.icon; isMask: true; color: Tokens.text; anchors.verticalCenter: parent.verticalCenter }
                Kirigami.Icon { visible: Bluetooth.connectedDevices.length > 0; width: 16; height: 16; source: "network-bluetooth-symbolic"; fallback: "network-bluetooth"; isMask: true; color: Tokens.text; anchors.verticalCenter: parent.verticalCenter }
                Kirigami.Icon { width: 16; height: 16; source: Tokens.symbolic(Audio.icon); fallback: Audio.icon; isMask: true; color: Tokens.text; anchors.verticalCenter: parent.verticalCenter }
                Text { visible: Power.hasBattery; text: Power.percent + "%"; color: Tokens.text; font.pixelSize: Tokens.fontSm; anchors.verticalCenter: parent.verticalCenter }
            }
            MouseArea { id: statusMouse; anchors.fill: parent; hoverEnabled: true; onClicked: ShellState.toggle("quicksettings", panel.screenName) }
            activeFocusOnTab: true
            Keys.onReturnPressed: ShellState.toggle("quicksettings", panel.screenName)
            Keys.onSpacePressed: ShellState.toggle("quicksettings", panel.screenName)
            Accessible.role: Accessible.Button
            Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
            Accessible.name: qsTr("Quick settings")
            Accessible.description: qsTr("Network: %1. Volume: %2").arg(Network.summary).arg(Audio.muted ? qsTr("muted") : qsTr("%1 %").arg(Math.round(Audio.volume * 100)))
            Accessible.onPressAction: ShellState.toggle("quicksettings", panel.screenName)
            FocusRing {}
        }

        Loader { active: !DesktopLayout.clockCentered; sourceComponent: clockComponent }
    }

    // Clock: opens the notification center. Dot = notifications since the center was last opened.
    Component {
        id: clockComponent
        Rectangle {
            implicitWidth: clockRow.implicitWidth + Tokens.spaceMd * 2
            implicitHeight: panel.controlHeight
            radius: Tokens.radiusSm
            color: ShellState.isOpen("notifications", panel.screenName) ? Tokens.surfaceRaised
                 : clockMouse.containsMouse ? Tokens.surfaceHover : "transparent"
            SystemClock { id: clock; precision: SystemClock.Minutes }
            Row {
                id: clockRow
                anchors.centerIn: parent
                spacing: Tokens.spaceSm
                Column {   // one line on top bars, two lines (time over date) on the taskbar
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        anchors.right: parent.right
                        text: DesktopLayout.taskbar ? Qt.formatDateTime(clock.date, "HH:mm")
                            : DesktopLayout.clockCentered ? Qt.formatDateTime(clock.date, "ddd d MMM   HH:mm")
                            : Qt.formatDateTime(clock.date, "ddd d MMM  HH:mm")
                        color: Tokens.text; font.pixelSize: Tokens.fontMd; font.weight: Font.DemiBold
                    }
                    Text {
                        visible: DesktopLayout.taskbar
                        anchors.right: parent.right
                        text: Qt.formatDateTime(clock.date, "d MMM yyyy")
                        color: Tokens.textMuted; font.pixelSize: Tokens.fontSm
                    }
                }
                Kirigami.Icon {
                    visible: Notifications.dnd
                    width: 14; height: 14; source: "notifications-disabled-symbolic"; fallback: "notifications-disabled"; isMask: true; color: Tokens.textMuted
                    anchors.verticalCenter: parent.verticalCenter
                }
                Rectangle {
                    visible: Notifications.unread > 0 && !Notifications.dnd
                    width: 7; height: 7; radius: 4; color: Tokens.accent
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea { id: clockMouse; anchors.fill: parent; hoverEnabled: true; onClicked: ShellState.toggle("notifications", panel.screenName) }
            activeFocusOnTab: true
            Keys.onReturnPressed: ShellState.toggle("notifications", panel.screenName)
            Keys.onSpacePressed: ShellState.toggle("notifications", panel.screenName)
            Accessible.role: Accessible.Button
            Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
            Accessible.name: qsTr("Notifications")
            Accessible.description: Qt.formatDateTime(clock.date, "dddd d MMMM, HH:mm") + (Notifications.unread > 0 ? qsTr(". %n new notification(s)", "", Notifications.unread) : "")
            Accessible.onPressAction: ShellState.toggle("notifications", panel.screenName)
            FocusRing {}
        }
    }
}
