import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Wayland
import org.kde.kirigami as Kirigami
import qs.style
import qs.services

// Top panel: apps/search · desktops ······ clock ······ tray · settings
PanelWindow {
    id: panel
    required property string screenName
    anchors { top: true; left: true; right: true }
    implicitHeight: Tokens.panelHeight
    color: Tokens.surfaceGlass
    BackgroundEffect.blurRegion: Region { item: Tokens.blur ? panel.contentItem : null }

    Rectangle {   // hairline at the bottom edge
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 1
        color: Tokens.border
    }

    RowLayout {
        anchors { fill: parent; leftMargin: Tokens.spaceSm; rightMargin: Tokens.spaceSm }
        spacing: Tokens.spaceXs

        PanelButton {
            icon: "search"
            label: "Applications"
            highlighted: ShellState.isOpen("launcher", panel.screenName)
            onClicked: ShellState.toggle("launcher", panel.screenName)
        }

        // Virtual desktops (hidden when there is only one)
        Row {
            visible: Desktops.count > 1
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
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        onClicked: Desktops.switchTo(parent.index)
                    }
                }
            }
        }

        Item { Layout.fillWidth: true }

        // Clock: opens the notification center. Dot = notifications since the center was last opened.
        Rectangle {
            implicitWidth: clockRow.implicitWidth + Tokens.spaceMd * 2
            implicitHeight: Tokens.panelHeight - 8
            radius: Tokens.radiusSm
            color: ShellState.isOpen("notifications", panel.screenName) ? Tokens.surfaceRaised
                 : clockMouse.containsMouse ? Tokens.surfaceHover : "transparent"
            Row {
                id: clockRow
                anchors.centerIn: parent
                spacing: Tokens.spaceSm
                Text {
                    SystemClock { id: clock; precision: SystemClock.Minutes }
                    text: Qt.formatDateTime(clock.date, "ddd d MMM   HH:mm")
                    color: Tokens.text
                    font.pixelSize: Tokens.fontMd
                    font.weight: Font.DemiBold
                    anchors.verticalCenter: parent.verticalCenter
                }
                Kirigami.Icon {
                    visible: Notifications.dnd
                    width: 14; height: 14; source: Tokens.symbolic("notifications-disabled"); fallback: "notifications-disabled"; isMask: true; color: Tokens.textMuted
                    anchors.verticalCenter: parent.verticalCenter
                }
                Rectangle {
                    visible: Notifications.unread > 0 && !Notifications.dnd
                    width: 7; height: 7; radius: 4; color: Tokens.accent
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea { id: clockMouse; anchors.fill: parent; hoverEnabled: true; onClicked: ShellState.toggle("notifications", panel.screenName) }
        }

        Item { Layout.fillWidth: true }

        // System tray (StatusNotifierItem host; watcher is kded6)
        Row {
            spacing: Tokens.spaceXs
            Repeater {
                model: SystemTray.items
                delegate: Item {
                    id: trayItem
                    required property var modelData
                    width: 26; height: Tokens.panelHeight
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
                                const p = trayItem.mapToItem(null, 0, trayItem.height);
                                trayItem.modelData.display(panel, p.x, p.y);
                            } else {
                                trayItem.modelData.activate();
                            }
                        }
                    }
                }
            }
        }

        // Status icons: opens quick settings.
        Rectangle {
            implicitWidth: statusRow.implicitWidth + Tokens.spaceMd * 2
            implicitHeight: Tokens.panelHeight - 8
            radius: Tokens.radiusSm
            color: ShellState.isOpen("quicksettings", panel.screenName) ? Tokens.surfaceRaised
                 : statusMouse.containsMouse ? Tokens.surfaceHover : "transparent"
            Row {
                id: statusRow
                anchors.centerIn: parent
                spacing: Tokens.spaceSm + 2
                Kirigami.Icon { width: 16; height: 16; source: Tokens.symbolic(Network.icon); fallback: Network.icon; isMask: true; color: Tokens.text; anchors.verticalCenter: parent.verticalCenter }
                Kirigami.Icon { visible: Bluetooth.connectedDevices.length > 0; width: 16; height: 16; source: Tokens.symbolic("network-bluetooth"); fallback: "network-bluetooth"; isMask: true; color: Tokens.text; anchors.verticalCenter: parent.verticalCenter }
                Kirigami.Icon { width: 16; height: 16; source: Tokens.symbolic(Audio.icon); fallback: Audio.icon; isMask: true; color: Tokens.text; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    visible: Power.hasBattery
                    text: Power.percent + "%"
                    color: Tokens.text; font.pixelSize: Tokens.fontSm
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea { id: statusMouse; anchors.fill: parent; hoverEnabled: true; onClicked: ShellState.toggle("quicksettings", panel.screenName) }
        }
    }
}
