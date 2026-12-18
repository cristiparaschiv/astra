pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

// Network status and Wi-Fi. Provider: Quickshell Networking (NetworkManager backend).
// Chosen over KDE plasma-nm (private API) — see docs/adr/0011-quick-settings-providers.md.
// Wi-Fi password prompts for known networks are still handled by KDE's NM secret agent (kded6).
Singleton {
    id: root

    readonly property var devices: Networking.devices.values
    readonly property var wifiDevice: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wiredDevice: devices.find(d => d.type === DeviceType.Wired) ?? null

    readonly property bool wifiAvailable: wifiDevice !== null
    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool wiredConnected: wiredDevice !== null && wiredDevice.connected
    readonly property var networks: wifiDevice
        ? wifiDevice.networks.values.slice().sort((a, b) => (b.connected - a.connected) || (b.signalStrength - a.signalStrength))
        : []
    readonly property var activeWifi: networks.find(n => n.connected) ?? null

    readonly property string title: wiredConnected && !activeWifi ? qsTr("Ethernet") : qsTr("Wi-Fi")
    readonly property string summary: wiredConnected && !activeWifi ? qsTr("Connected")
        : activeWifi ? activeWifi.name
        : !wifiAvailable ? qsTr("No Wi-Fi adapter")
        : wifiEnabled ? qsTr("Not connected") : qsTr("Off")
    readonly property string icon: wiredConnected && !activeWifi ? "network-wired"
        : activeWifi ? signalIcon(activeWifi.signalStrength)
        : wifiEnabled && wifiAvailable ? "network-wireless-disconnected" : "network-wireless-offline"

    function signalIcon(s) {   // s: 0..1
        return s > 0.75 ? "network-wireless-signal-excellent"
             : s > 0.5  ? "network-wireless-signal-good"
             : s > 0.25 ? "network-wireless-signal-ok"
             : "network-wireless-signal-weak";
    }
    function isSecured(net) { return net.security !== WifiSecurityType.Open && net.security !== WifiSecurityType.Unknown; }
    function setWifiEnabled(on) { Networking.wifiEnabled = on; }
    function setScanning(on) { if (wifiDevice) wifiDevice.scannerEnabled = on; }
    function connect(net, password) {
        if (password) net.connectWithPsk(password);
        else net.connect();
    }
    function disconnect(net) { net.disconnect(); }
}
