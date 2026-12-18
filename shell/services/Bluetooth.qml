pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Bluetooth adapter and known devices. Provider: Quickshell Bluetooth (BlueZ).
Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool enabled: available && adapter.enabled
    readonly property var devices: available
        ? adapter.devices.values.filter(d => d.paired || d.connected)
              .sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name))
        : []
    readonly property var connectedDevices: devices.filter(d => d.connected)
    readonly property string summary: !available ? qsTr("Unavailable")
        : !enabled ? qsTr("Off")
        : connectedDevices.length === 1 ? connectedDevices[0].name
        : connectedDevices.length > 1 ? qsTr("%n device(s)", "", connectedDevices.length)
        : qsTr("On")

    function setEnabled(on) { if (available) adapter.enabled = on; }
    function toggleDevice(d) { if (d.connected) d.disconnect(); else d.connect(); }
    // Pairing new devices: KDE's Bluetooth settings for now.
    function openSettings() { Quickshell.execDetached(["systemsettings", "kcm_bluetooth"]); }
}
