import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.style
import qs.services

// Quick settings: tiles + sliders + footer, with detail pages for Wi-Fi, Bluetooth, sound output.
Popover {
    id: qs
    name: "quicksettings"
    alignRight: true
    cardWidth: 380

    property string page: "main"     // main | wifi | bluetooth | audio
    property var pendingNetwork: null // Wi-Fi network waiting for a password

    onOpenChanged: {
        if (open) { page = "main"; Display.refresh(); }
        Network.setScanning(open && page === "wifi");
    }
    onPageChanged: Network.setScanning(open && page === "wifi")

    // ---- main page ---------------------------------------------------------------
    ColumnLayout {
        visible: qs.page === "main"
        width: parent.width
        spacing: Tokens.spaceMd

        GridLayout {
            Layout.fillWidth: true
            columns: 2; rowSpacing: Tokens.spaceSm; columnSpacing: Tokens.spaceSm
            Tile {
                Layout.fillWidth: true
                icon: Network.icon
                title: Network.title
                subtitle: Network.summary
                active: Network.wiredConnected || (Network.wifiAvailable && Network.wifiEnabled)
                available: Network.wifiAvailable || Network.wiredConnected
                hasDetails: Network.wifiAvailable
                onToggled: if (Network.wifiAvailable) Network.setWifiEnabled(!Network.wifiEnabled)
                onDetails: qs.page = "wifi"
            }
            Tile {
                Layout.fillWidth: true
                icon: "network-bluetooth"
                title: qsTr("Bluetooth")
                subtitle: Bluetooth.summary
                active: Bluetooth.enabled
                available: Bluetooth.available
                hasDetails: true
                onToggled: Bluetooth.setEnabled(!Bluetooth.enabled)
                onDetails: qs.page = "bluetooth"
            }
            Tile {
                Layout.fillWidth: true
                icon: Power.profileIcon
                title: qsTr("Power mode")
                subtitle: Power.profileName
                active: Power.customProfile
                onToggled: Power.cycleProfile()
            }
            Tile {
                Layout.fillWidth: true
                icon: "redshift-status-on"
                title: qsTr("Night light")
                subtitle: Display.nightLightEnabled ? qsTr("On") : qsTr("Off")
                active: Display.nightLightEnabled
                available: Display.nightLightAvailable
                onToggled: Display.setNightLight(!Display.nightLightEnabled)
            }
            Tile {
                Layout.fillWidth: true
                Layout.columnSpan: 2
                icon: Notifications.dnd ? "notifications-disabled" : "notifications"
                title: qsTr("Do Not Disturb")
                subtitle: Notifications.dnd ? qsTr("On") : qsTr("Off")
                active: Notifications.dnd
                onToggled: Notifications.dnd = !Notifications.dnd
            }
        }

        // Volume
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spaceSm
            IconButton { icon: Audio.icon; accessibleName: Audio.muted ? qsTr("Unmute") : qsTr("Mute"); onClicked: Audio.toggleMute() }
            ValueSlider {
                Layout.fillWidth: true
                accessibleName: qsTr("Volume")
                value: Audio.muted ? 0 : Audio.volume
                onMoved: v => Audio.setVolume(v)
            }
            IconButton { icon: "go-next"; iconSize: 14; accessibleName: qsTr("Sound output"); onClicked: qs.page = "audio" }
        }
        // Brightness (only when a display supports it)
        RowLayout {
            Layout.fillWidth: true
            visible: Display.brightnessAvailable
            spacing: Tokens.spaceSm
            IconButton { icon: "brightness-high"; accessibleName: qsTr("Full brightness"); onClicked: Display.setBrightness(1) }
            ValueSlider {
                Layout.fillWidth: true
                accessibleName: qsTr("Brightness")
                value: Display.brightness
                onMoved: v => Display.setBrightness(v)
            }
            Item { implicitWidth: 32 }
        }

        // System updates (astra-update-agent)
        ListRow {
            visible: Updates.available
            Layout.fillWidth: true
            icon: Updates.rolledBack ? "edit-undo" : Updates.ready ? "system-reboot" : "software-update-available"
            title: Updates.ready && !Updates.rolledBack ? qsTr("Restart to update") : qsTr("System updates")
            subtitle: Updates.summary
            selected: Updates.ready || Updates.rolledBack
            onClicked: {
                if (Updates.rolledBack) Updates.acknowledgeRollback();
                else if (Updates.ready) { ShellState.close(); Updates.restart(); }
                else Updates.checkNow();
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Tokens.border }

        // Footer: battery · settings · lock · power
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spaceXs
            Text {
                Layout.fillWidth: true
                visible: Power.hasBattery
                text: Power.charging ? qsTr("%1% · Charging").arg(Power.percent) : qsTr("%1%").arg(Power.percent)
                color: Tokens.textMuted; font.pixelSize: Tokens.fontSm
            }
            Item { Layout.fillWidth: true; visible: !Power.hasBattery }
            IconButton { icon: "applications-graphics"; accessibleName: qsTr("Appearance and layout"); onClicked: ShellState.toggle("appearance", qs.screenName) }
            IconButton { icon: "folder-cloud"; accessibleName: qsTr("Online accounts"); onClicked: ShellState.toggle("accounts", qs.screenName) }
            IconButton { icon: "configure"; accessibleName: qsTr("System settings"); onClicked: { ShellState.close(); Apps.launch("systemsettings"); } }
            IconButton { icon: "system-lock-screen"; accessibleName: qsTr("Lock screen"); onClicked: { ShellState.close(); Power.lock(); } }
            IconButton { icon: "system-shutdown"; accessibleName: qsTr("Log out, restart or shut down"); onClicked: { ShellState.close(); Power.sessionMenu(); } }
        }
    }

    // ---- Wi-Fi page --------------------------------------------------------------
    ColumnLayout {
        visible: qs.page === "wifi"
        width: parent.width
        spacing: Tokens.spaceSm
        PageHeader {
            Layout.fillWidth: true
            title: qsTr("Wi-Fi")
            showToggle: true; toggleOn: Network.wifiEnabled
            onBack: qs.page = "main"
            onToggle: Network.setWifiEnabled(!Network.wifiEnabled)
        }
        ScrollView {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(wifiList.implicitHeight, 360)
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            Column {
                id: wifiList
                width: parent.width
                spacing: 2
                Repeater {
                    model: Network.wifiEnabled ? Network.networks : []
                    delegate: ListRow {
                        required property var modelData
                        width: wifiList.width
                        icon: Network.signalIcon(modelData.signalStrength)
                        title: modelData.name
                        subtitle: modelData.connected ? qsTr("Connected") : (modelData.known ? qsTr("Saved") : "")
                        selected: modelData.connected
                        trailingIcon: Network.isSecured(modelData) ? "object-locked" : ""
                        onClicked: {
                            if (modelData.connected) Network.disconnect(modelData);
                            else if (modelData.known || !Network.isSecured(modelData)) Network.connect(modelData, "");
                            else { qs.pendingNetwork = modelData; password.text = ""; password.forceActiveFocus(); }
                        }
                    }
                }
            }
        }
        Text {
            visible: !Network.wifiEnabled || Network.networks.length === 0
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: !Network.wifiEnabled ? qsTr("Wi-Fi is off") : qsTr("Looking for networks…")
            color: Tokens.textMuted; font.pixelSize: Tokens.fontMd
            Layout.topMargin: Tokens.spaceMd; Layout.bottomMargin: Tokens.spaceMd
        }
        // Password for a new secured network
        ColumnLayout {
            visible: qs.pendingNetwork !== null
            Layout.fillWidth: true
            spacing: Tokens.spaceXs
            Text { text: qs.pendingNetwork ? qsTr("Password for “%1”").arg(qs.pendingNetwork.name) : ""; color: Tokens.text; font.pixelSize: Tokens.fontSm }
            RowLayout {
                Layout.fillWidth: true
                TextField {
                    id: password
                    Layout.fillWidth: true
                    echoMode: TextInput.Password
                    Accessible.ignored: !visible
                    Accessible.name: qsTr("Wi-Fi password")
                    placeholderText: qsTr("Password")
                    color: Tokens.text
                    background: Rectangle { radius: Tokens.radiusSm; color: Tokens.surfaceRaised; border.color: password.activeFocus ? Tokens.accent : Tokens.border }
                    onAccepted: connectButton.clicked()
                }
                IconButton {
                    id: connectButton
                    icon: "dialog-ok-apply"
                    accessibleName: qsTr("Connect")
                    onClicked: { Network.connect(qs.pendingNetwork, password.text); qs.pendingNetwork = null; }
                }
            }
        }
    }

    // ---- Bluetooth page ----------------------------------------------------------
    ColumnLayout {
        visible: qs.page === "bluetooth"
        width: parent.width
        spacing: Tokens.spaceSm
        PageHeader {
            Layout.fillWidth: true
            title: qsTr("Bluetooth")
            showToggle: Bluetooth.available; toggleOn: Bluetooth.enabled
            onBack: qs.page = "main"
            onToggle: Bluetooth.setEnabled(!Bluetooth.enabled)
        }
        Repeater {
            model: Bluetooth.enabled ? Bluetooth.devices : []
            delegate: ListRow {
                required property var modelData
                Layout.fillWidth: true
                icon: modelData.icon || "network-bluetooth"
                title: modelData.name
                subtitle: !modelData.connected ? qsTr("Not connected") : modelData.batteryAvailable ? qsTr("Connected · battery %1%").arg(Math.round(modelData.battery * 100)) : qsTr("Connected")
                selected: modelData.connected
                onClicked: Bluetooth.toggleDevice(modelData)
            }
        }
        Text {
            visible: !Bluetooth.available || !Bluetooth.enabled || Bluetooth.devices.length === 0
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: !Bluetooth.available ? qsTr("No Bluetooth adapter was found on this computer.")
                : !Bluetooth.enabled ? qsTr("Bluetooth is off") : qsTr("No paired devices yet")
            color: Tokens.textMuted; font.pixelSize: Tokens.fontMd
            Layout.topMargin: Tokens.spaceMd; Layout.bottomMargin: Tokens.spaceMd
        }
        ListRow {
            visible: Bluetooth.available && Bluetooth.enabled
            Layout.fillWidth: true
            icon: "list-add"; title: "Pair a new device…"
            onClicked: { ShellState.close(); Bluetooth.openSettings(); }
        }
    }

    // ---- Sound output page -------------------------------------------------------
    ColumnLayout {
        visible: qs.page === "audio"
        width: parent.width
        spacing: Tokens.spaceSm
        PageHeader { Layout.fillWidth: true; title: qsTr("Sound output"); onBack: qs.page = "main" }
        Repeater {
            model: Audio.outputs
            delegate: ListRow {
                required property var modelData
                Layout.fillWidth: true
                icon: "audio-speakers"
                title: Audio.label(modelData)
                selected: modelData === Audio.sink
                onClicked: Audio.setOutput(modelData)
            }
        }
        Text {
            visible: Audio.outputs.length === 0
            text: qsTr("No sound outputs found")
            color: Tokens.textMuted; font.pixelSize: Tokens.fontMd
        }
    }
}
