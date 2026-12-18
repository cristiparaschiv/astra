pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Astra.Bridge as Bridge

// System updates, from astra-update-agent (org.astra.Updates1, system bus; PRD §6.7, H1).
// Tells the user when an update is ready ("restart when convenient") and explains rollbacks.
// Never reboots by itself: "Restart now" opens KDE's restart confirmation.
Singleton {
    id: root

    readonly property bool available: stateProp.valid
    readonly property string state: stateProp.valid ? stateProp.value : "unavailable"
    readonly property string stagedVersion: staged.valid ? staged.value : ""
    readonly property string bootedVersion: booted.valid ? booted.value : ""
    readonly property bool rolledBack: rolled.valid && rolled.value === true
    readonly property string failedVersion: failed.valid ? failed.value : ""
    readonly property int lastCheck: lastCheckProp.valid ? lastCheckProp.value : 0
    readonly property bool ready: stagedVersion !== ""

    readonly property string summary: rolledBack ? qsTr("Previous version restored")
        : ready ? qsTr("Update ready — restart to finish")
        : state === "checking" ? qsTr("Checking for updates…")
        : state === "downloading" ? qsTr("Downloading update…")
        : state === "error" ? qsTr("Couldn't check for updates")
        : lastCheck > 0 ? qsTr("Up to date · checked %1").arg(Qt.formatDateTime(new Date(lastCheck * 1000), "ddd HH:mm"))
        : qsTr("Up to date")

    function checkNow() { call("CheckNow"); }
    function restart() {
        Quickshell.execDetached(["qdbus-qt6", "org.kde.LogoutPrompt", "/LogoutPrompt", "org.kde.LogoutPrompt.promptReboot"]);
    }
    function acknowledgeRollback() { call("AcknowledgeRollback"); }
    function call(method) {
        Bridge.DBus.call("org.astra.Updates1", "/org/astra/Updates1", "org.astra.Updates1", method, [], "", true);
    }

    // ---- notifications (through our own notification server, so they land in history) ----
    // Remember what we already announced, so a new login doesn't repeat it.
    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.local/state/astra/updates.json"
        printErrors: false
        JsonAdapter { id: seen; property string announcedStaged: ""; property string announcedRollback: "" }
    }
    // Properties arrive one by one; wait until related ones have settled before deciding.
    onStagedVersionChanged: settle.restart()
    onRolledBackChanged: settle.restart()
    onFailedVersionChanged: settle.restart()
    Timer { id: settle; interval: 400; onTriggered: root.maybeAnnounce() }
    function maybeAnnounce() {
        if (rolledBack && failedVersion !== "" && seen.announcedRollback !== failedVersion && !rollbackNotice.running) {
            seen.announcedRollback = failedVersion; store.writeAdapter();
            rollbackNotice.running = true;
        } else if (!rolledBack && ready && seen.announcedStaged !== stagedVersion && !readyNotice.running) {
            seen.announcedStaged = stagedVersion; store.writeAdapter();
            readyNotice.running = true;
        }
    }
    // notify-send --action waits and prints the chosen action (empty if dismissed).
    Process {
        id: readyNotice
        command: ["notify-send", "-a", "System updates", "-i", "system-software-update",
                  qsTr("--action=restart=Restart now"), "--action=later=Later",
                  qsTr("An update is ready"),
                  qsTr("Restart when it suits you to finish updating. Your open apps will close; your files stay as they are.")]
        stdout: StdioCollector { onStreamFinished: if (text.trim() === "restart") root.restart() }
    }
    Process {
        id: rollbackNotice
        command: ["notify-send", "-a", "System updates", "-i", "dialog-information", "--action=ok=OK",
                  qsTr("Your computer went back to the previous version"),
                  qsTr("The latest update didn't start correctly, so Astra restored the version that worked. Nothing was lost. The update will be tried again when a fixed version is available.")]
        stdout: StdioCollector { onStreamFinished: root.acknowledgeRollback() }   // OK or dismissed
    }

    // ---- live properties ------------------------------------------------------------------
    component AgentProp: Bridge.DBusProperty {
        systemBus: true
        service: "org.astra.Updates1"; path: "/org/astra/Updates1"; iface: "org.astra.Updates1"
    }
    AgentProp { id: stateProp; name: "State" }
    AgentProp { id: staged; name: "StagedVersion" }
    AgentProp { id: booted; name: "BootedVersion" }
    AgentProp { id: rolled; name: "RolledBack" }
    AgentProp { id: failed; name: "FailedVersion" }
    AgentProp { id: lastCheckProp; name: "LastCheck" }
}
