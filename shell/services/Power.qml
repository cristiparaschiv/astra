pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Power profile, battery, session actions.
Singleton {
    id: root

    readonly property int profile: PowerProfiles.profile
    readonly property string profileName: nameOf(profile)          // translated: display only
    readonly property bool customProfile: profile !== PowerProfile.Balanced   // for logic
    readonly property string profileIcon: profile === PowerProfile.PowerSaver ? "battery-profile-powersave"
        : profile === PowerProfile.Performance ? "battery-profile-performance" : "speedometer"

    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: battery !== null && battery.isLaptopBattery
    readonly property int percent: hasBattery ? Math.round(battery.percentage > 1 ? battery.percentage : battery.percentage * 100) : 0
    readonly property bool charging: hasBattery && battery.state === UPowerDeviceState.Charging

    function nameOf(p) {
        return p === PowerProfile.PowerSaver ? qsTr("Power saver")
             : p === PowerProfile.Performance ? qsTr("Performance") : qsTr("Balanced");
    }
    function cycleProfile() {
        const order = PowerProfiles.hasPerformanceProfile
            ? [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance]
            : [PowerProfile.PowerSaver, PowerProfile.Balanced];
        PowerProfiles.profile = order[(order.indexOf(profile) + 1) % order.length];
    }

    function lock() { Quickshell.execDetached(["loginctl", "lock-session"]); }
    // KDE's logout prompt: log out / restart / shut down, with confirmation.
    function sessionMenu() {
        Quickshell.execDetached(["qdbus-qt6", "org.kde.LogoutPrompt", "/LogoutPrompt", "org.kde.LogoutPrompt.promptAll"]);
    }
}
