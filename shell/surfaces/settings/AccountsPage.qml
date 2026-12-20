import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import org.kde.kirigami as Kirigami
import qs.style
import qs.services

// Online accounts: OneDrive and Google Drive as folders in Dolphin (rclone; /usr/libexec/astra/cloud-drive).
// Connect opens the provider's own sign-in page in the browser; nothing about the password passes through
// Astra. Opens from the launcher ("Online Accounts") and quick settings.
PanelWindow {
    id: page
    required property string screenName
    readonly property bool open: ShellState.popup === "accounts" && ShellState.screenName === screenName
    readonly property string helper: (Quickshell.env("ASTRA_LIBEXEC") || "/usr/libexec/astra") + "/cloud-drive"

    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "astra-accounts"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: open || dim.opacity > 0

    readonly property var drives: [
        { kind: "onedrive", name: qsTr("OneDrive"), provider: qsTr("Microsoft"), icon: "onedrive" },
        { kind: "gdrive", name: qsTr("Google Drive"), provider: qsTr("Google"), icon: "google-drive" }
    ]
    // kind -> { configured, mounted, folder }
    property var state: ({})
    property string busyKind: ""          // a sign-in in progress
    property string confirmKind: ""       // waiting for "Disconnect" to be confirmed
    property string message: ""

    function refresh() { if (!status.running) status.running = true; }
    onOpenChanged: if (open) { message = ""; confirmKind = ""; refresh(); }
    Timer { interval: 10000; repeat: true; running: page.open; onTriggered: page.refresh() }

    Process {
        id: status
        command: [page.helper, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const s = {};
                for (const line of text.split("\n")) {
                    const f = line.trim().split(" ");
                    if (f.length >= 4) s[f[0]] = { configured: f[1] === "yes", mounted: f[2] === "yes", folder: f.slice(3).join(" ") };
                }
                page.state = s;
            }
        }
    }
    Process {
        id: action
        property string kind: ""
        property string verb: ""
        command: [page.helper, verb, kind]
        stderr: StdioCollector { id: actionErr }
        onExited: (code, exitStatus) => {
            const d = page.drives.find(x => x.kind === action.kind);
            if (action.verb === "add" && page.busyKind !== "") {
                // The browser takes the screen during sign-in (this window gives up the keyboard), so the
                // result comes as a notification too.
                if (code === 0) {
                    page.message = qsTr("%1 is connected: it's in Dolphin's sidebar.").arg(d.name);
                    Quickshell.execDetached(["notify-send", "-a", "Astra", "-i", "folder-cloud", qsTr("%1 connected").arg(d.name),
                                             qsTr("Your files are in Dolphin's sidebar.")]);
                } else {
                    const why = actionErr.text.trim().split("\n").pop() || qsTr("sign-in was cancelled");
                    page.message = qsTr("Couldn't connect %1: %2").arg(d.name).arg(why);
                    Quickshell.execDetached(["notify-send", "-a", "Astra", "-i", "dialog-warning", qsTr("Couldn't connect %1").arg(d.name), why]);
                }
            }
            page.busyKind = "";
            page.refresh();
        }
    }
    function connect(kind) {
        message = ""; confirmKind = ""; busyKind = kind;
        action.kind = kind; action.verb = "add"; action.running = true;
    }
    function cancel() { busyKind = ""; action.running = false; message = qsTr("Sign-in cancelled."); }
    function disconnect(kind) {
        if (confirmKind !== kind) { confirmKind = kind; return; }
        confirmKind = ""; message = "";
        action.kind = kind; action.verb = "remove"; action.running = true;
    }

    Rectangle {
        id: dim
        anchors.fill: parent
        color: "#000000"
        opacity: page.open ? 0.45 : 0
        Behavior on opacity { NumberAnimation { duration: Tokens.motionNormal } }
        MouseArea { anchors.fill: parent; onClicked: ShellState.close() }
    }

    component ActionButton: Rectangle {
        id: btn
        property string text: ""
        property bool primary: false
        signal clicked()
        implicitWidth: label.implicitWidth + 28; implicitHeight: 34
        radius: Tokens.radiusSm
        color: primary ? (m.containsMouse ? Tokens.accentHover : Tokens.accent)
                       : (m.containsMouse ? Tokens.surfaceHover : Tokens.surfaceRaised)
        activeFocusOnTab: visible
        Keys.onReturnPressed: btn.clicked()
        Keys.onSpacePressed: btn.clicked()
        Accessible.role: Accessible.Button
        Accessible.ignored: !visible
        Accessible.name: text
        Accessible.onPressAction: btn.clicked()
        FocusRing {}
        Text { id: label; anchors.centerIn: parent; text: btn.text; color: btn.primary ? Tokens.textOnAccent : Tokens.text; font.pixelSize: Tokens.fontMd }
        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: btn.clicked() }
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(620, parent.width - 48)
        height: col.implicitHeight + 56
        radius: Tokens.radiusLg
        color: Tokens.surface
        border.color: Tokens.border
        opacity: page.open ? 1 : 0
        scale: page.open ? 1 : 0.97
        Behavior on opacity { NumberAnimation { duration: Tokens.motionNormal } }
        Behavior on scale { NumberAnimation { duration: Tokens.motionNormal; easing.type: Easing.OutCubic } }
        focus: page.open
        Keys.onEscapePressed: ShellState.close()
        MouseArea { anchors.fill: parent }      // keep clicks inside the card

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 28 }
            spacing: Tokens.spaceMd

            RowLayout {
                Layout.fillWidth: true
                Text { Layout.fillWidth: true; text: qsTr("Online accounts"); color: Tokens.text; font.pixelSize: 22; font.weight: Font.Bold }
                IconButton { icon: "window-close"; accessibleName: qsTr("Close"); onClicked: ShellState.close() }
            }
            Text {
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: qsTr("Your cloud drives as folders in Dolphin. Files download when you open them, and changes upload in the background. You sign in on Microsoft's or Google's own page; Astra never sees your password.")
                color: Tokens.textMuted; font.pixelSize: Tokens.fontMd
            }

            Repeater {
                model: page.drives
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    readonly property var st: page.state[modelData.kind] || ({ configured: false, mounted: false, folder: "" })
                    readonly property bool busy: page.busyKind === modelData.kind
                    Layout.fillWidth: true
                    implicitHeight: 76
                    radius: Tokens.radiusMd
                    color: Tokens.surfaceRaised
                    Accessible.role: Accessible.Grouping
                    Accessible.name: modelData.name + ", " + statusText.text

                    RowLayout {
                        anchors { fill: parent; leftMargin: Tokens.spaceMd; rightMargin: Tokens.spaceMd }
                        spacing: Tokens.spaceMd
                        Kirigami.Icon {
                            Layout.preferredWidth: 40; Layout.preferredHeight: 40
                            source: row.modelData.icon; fallback: "folder-cloud"
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 2
                            Text { text: row.modelData.name; color: Tokens.text; font.pixelSize: Tokens.fontLg; font.weight: Font.DemiBold }
                            Text {
                                id: statusText
                                Layout.fillWidth: true; elide: Text.ElideRight
                                text: row.busy ? qsTr("Waiting for you to sign in to %1 in your browser…").arg(row.modelData.provider)
                                    : row.st.mounted ? qsTr("Connected · in Dolphin's sidebar")
                                    : row.st.configured ? qsTr("Signed in · connecting…")
                                    : qsTr("Not connected")
                                color: row.st.mounted ? Tokens.text : Tokens.textMuted
                                font.pixelSize: Tokens.fontSm
                            }
                        }
                        ActionButton {
                            visible: row.busy
                            text: qsTr("Cancel")
                            onClicked: page.cancel()
                        }
                        ActionButton {
                            visible: !row.busy && !row.st.configured
                            primary: true
                            text: qsTr("Connect")
                            onClicked: page.connect(row.modelData.kind)
                        }
                        ActionButton {
                            visible: !row.busy && row.st.mounted
                            text: qsTr("Open")
                            onClicked: { ShellState.close(); Quickshell.execDetached(["dolphin", row.st.folder]); }
                        }
                        ActionButton {
                            visible: !row.busy && row.st.configured
                            text: page.confirmKind === row.modelData.kind ? qsTr("Disconnect?") : qsTr("Disconnect")
                            onClicked: page.disconnect(row.modelData.kind)
                        }
                    }
                }
            }

            Text {
                Layout.fillWidth: true; wrapMode: Text.Wrap
                visible: page.confirmKind !== "" || page.message !== ""
                text: page.confirmKind !== ""
                    ? qsTr("Click Disconnect? again to remove this account from this computer. Your files in the cloud stay as they are.")
                    : page.message
                color: Tokens.textMuted; font.pixelSize: Tokens.fontSm
            }
        }
    }
}
