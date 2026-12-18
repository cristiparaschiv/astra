import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import org.kde.kirigami as Kirigami
import qs.style
import qs.services

// First-login welcome (PRD §6.6, H2): welcome · layout preset · apps · where things are.
// Shown until completed (~/.local/state/astra/welcome.json); reopen from the launcher ("Welcome to Astra").
PanelWindow {
    id: welcome
    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "astra-welcome"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: open || dim.opacity > 0

    property bool open: false
    property int step: 0
    readonly property int steps: 5

    function show() { step = 0; open = true; }
    function finish() {
        open = false;
        state.completed = true;
        store.writeAdapter();
    }

    // Open automatically on first login, once the desktop has settled.
    Timer { id: firstRun; interval: 1500; onTriggered: if (!state.completed) welcome.show() }
    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.local/state/astra/welcome.json"
        printErrors: false
        onLoaded: firstRun.start()
        onLoadFailed: firstRun.start()          // no file yet = first login
        JsonAdapter { id: state; property int schema: 1; property bool completed: false }
    }

    Rectangle {   // dim the desktop behind the card
        id: dim
        anchors.fill: parent
        color: "#000000"
        opacity: welcome.open ? 0.55 : 0
        Behavior on opacity { NumberAnimation { duration: Tokens.motionNormal } }
        MouseArea { anchors.fill: parent }      // modal
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: 720; height: 500
        radius: Tokens.radiusLg
        color: Tokens.surface
        border.color: Tokens.border
        opacity: welcome.open ? 1 : 0
        scale: welcome.open ? 1 : 0.97
        Behavior on opacity { NumberAnimation { duration: Tokens.motionNormal } }
        Behavior on scale { NumberAnimation { duration: Tokens.motionNormal; easing.type: Easing.OutCubic } }

        // progress
        Row {
            anchors { top: parent.top; topMargin: Tokens.spaceLg; horizontalCenter: parent.horizontalCenter }
            spacing: 6
            Repeater {
                model: welcome.steps
                delegate: Rectangle {
                    required property int index
                    width: index === welcome.step ? 22 : 8; height: 6; radius: 3
                    color: index <= welcome.step ? Tokens.accent : Tokens.surfaceHover
                    Behavior on width { NumberAnimation { duration: Tokens.motionNormal } }
                }
            }
        }

        Item {
            id: pages
            anchors { fill: parent; topMargin: 44; bottomMargin: 72; leftMargin: 40; rightMargin: 40 }

            // ---- 0: welcome ---------------------------------------------------------
            ColumnLayout {
                anchors.centerIn: parent
                visible: welcome.step === 0
                spacing: Tokens.spaceLg
                AstraMark { Layout.alignment: Qt.AlignHCenter; size: 72 }
                Text { Layout.alignment: Qt.AlignHCenter; text: qsTr("Welcome to Astra"); color: Tokens.text; font.pixelSize: 30; font.weight: Font.Bold }
                Text {
                    Layout.alignment: Qt.AlignHCenter; Layout.maximumWidth: 460
                    horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                    text: qsTr("Let's set up your desktop the way you like it. It takes about a minute, and you can change everything later.")
                    color: Tokens.textMuted; font.pixelSize: Tokens.fontLg
                }
            }

            // ---- 1: layout --------------------------------------------------------------
            ColumnLayout {
                anchors.fill: parent
                visible: welcome.step === 1
                spacing: Tokens.spaceMd
                Text { text: qsTr("Where are you coming from?"); color: Tokens.text; font.pixelSize: 24; font.weight: Font.Bold }
                Text {
                    Layout.fillWidth: true; wrapMode: Text.Wrap
                    text: qsTr("Astra can arrange the desktop the way you're used to. Pick one — it changes right away, behind this window.")
                    color: Tokens.textMuted; font.pixelSize: Tokens.fontMd
                }
                RowLayout {
                    Layout.topMargin: Tokens.spaceMd
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Tokens.spaceMd
                    Repeater {
                        model: ["windows", "mac", "astra"]
                        delegate: Rectangle {
                            id: choice
                            required property string modelData
                            readonly property bool selected: DesktopLayout.layout === modelData
                            activeFocusOnTab: true
                            Keys.onReturnPressed: DesktopLayout.setLayout(choice.modelData)
                            Keys.onSpacePressed: DesktopLayout.setLayout(choice.modelData)
                            Accessible.role: Accessible.Button
                            Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
                            Accessible.name: DesktopLayout.presets[choice.modelData].label
                            Accessible.onPressAction: DesktopLayout.setLayout(choice.modelData)
                            FocusRing {}
                            implicitWidth: 204; implicitHeight: 196
                            radius: Tokens.radiusMd
                            color: selected ? Tokens.surfaceRaised : (choiceMouse.containsMouse ? Tokens.surfaceHover : "transparent")
                            border.color: selected ? Tokens.accent : "transparent"
                            ColumnLayout {
                                anchors { fill: parent; margins: 4 }
                                spacing: Tokens.spaceSm
                                LayoutPreview { Layout.alignment: Qt.AlignHCenter; layout: choice.modelData; selected: choice.selected }
                                Text { Layout.leftMargin: 6; text: DesktopLayout.presets[choice.modelData].label; color: Tokens.text; font.pixelSize: Tokens.fontMd; font.weight: Font.DemiBold }
                                Text {
                                    Layout.fillWidth: true; Layout.leftMargin: 6; Layout.rightMargin: 6
                                    text: DesktopLayout.presets[choice.modelData].description
                                    color: Tokens.textMuted; font.pixelSize: Tokens.fontSm; wrapMode: Text.Wrap
                                }
                            }
                            MouseArea { id: choiceMouse; anchors.fill: parent; hoverEnabled: true; onClicked: DesktopLayout.setLayout(choice.modelData) }
                        }
                    }
                }
            }

            // ---- 2: style -------------------------------------------------------------------
            ColumnLayout {
                anchors.fill: parent
                visible: welcome.step === 2
                spacing: Tokens.spaceMd
                Text { text: qsTr("Choose your style"); color: Tokens.text; font.pixelSize: 24; font.weight: Font.Bold }
                // Existing user with their own look: ask before changing how apps look (PRD §6.1)
                Rectangle {
                    visible: AppearanceControl.needsConsent
                    Layout.fillWidth: true
                    implicitHeight: consentCol.implicitHeight + Tokens.spaceMd * 2
                    radius: Tokens.radiusMd
                    color: Tokens.surfaceRaised
                    border.color: Tokens.accent
                    ColumnLayout {
                        id: consentCol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Tokens.spaceMd }
                        spacing: Tokens.spaceSm
                        Text {
                            Layout.fillWidth: true; wrapMode: Text.Wrap
                            text: qsTr("Your apps use a different look (%1). Use Astra's look for them too? Your current settings are backed up first, and you can restore them any time in Appearance.").arg(AppearanceControl.appsScheme)
                            color: Tokens.text; font.pixelSize: Tokens.fontMd
                        }
                        RowLayout {
                            spacing: Tokens.spaceSm
                            WButton { primary: true; text: qsTr("Use Astra's look"); onClicked: AppearanceControl.useAstraLook() }
                            WButton { text: qsTr("Keep my current look"); onClicked: Appearance.setAppsLook("own") }
                        }
                    }
                }
                Text {
                    visible: !AppearanceControl.needsConsent      // make room for the consent card
                    Layout.fillWidth: true; wrapMode: Text.Wrap
                    text: qsTr("Dark or light, and a colour for highlights. Apps follow along. You can change this any time in Appearance.")
                    color: Tokens.textMuted; font.pixelSize: Tokens.fontMd
                }
                RowLayout {
                    Layout.topMargin: Tokens.spaceMd
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Tokens.spaceMd
                    Repeater {
                        model: [{ mode: "dark", label: "Dark", key: "ember" }, { mode: "light", label: "Light", key: "emberlight" }]
                        delegate: Rectangle {
                            id: sc
                            required property var modelData
                            readonly property var th: Themes.all[modelData.key]
                            readonly property bool selected: Tokens.t.mode === modelData.mode
                            activeFocusOnTab: true
                            Keys.onReturnPressed: AppearanceControl.setStyle(sc.modelData.mode)
                            Keys.onSpacePressed: AppearanceControl.setStyle(sc.modelData.mode)
                            Accessible.role: Accessible.Button
                            Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
                            Accessible.name: sc.modelData.label
                            Accessible.onPressAction: AppearanceControl.setStyle(sc.modelData.mode)
                            FocusRing {}
                            implicitWidth: AppearanceControl.needsConsent ? 200 : 240
                            implicitHeight: AppearanceControl.needsConsent ? 124 : 160
                            radius: Tokens.radiusMd
                            color: "transparent"
                            border.width: selected ? 2 : 1
                            border.color: selected ? Tokens.accent : Tokens.border
                            Rectangle {
                                anchors { fill: parent; margins: 8; bottomMargin: 34 }
                                radius: Tokens.radiusSm; color: sc.th.surface; border.color: sc.th.border
                                Rectangle { width: parent.width; height: 12; radius: Tokens.radiusSm; color: sc.th.surfaceRaised }
                                Rectangle { x: 12; y: 26; width: parent.width * 0.55; height: 8; radius: 4; color: sc.th.text; opacity: 0.85 }
                                Rectangle { x: 12; y: 42; width: parent.width * 0.4; height: 8; radius: 4; color: sc.th.textMuted }
                                Rectangle { x: 12; y: 66; width: 64; height: 20; radius: 6; color: AppearanceControl.accentHex(AppearanceControl.accentKey, sc.modelData.mode) }
                            }
                            Text { anchors { left: parent.left; bottom: parent.bottom; margins: 10 } text: sc.modelData.label; color: Tokens.text; font.pixelSize: Tokens.fontMd; font.weight: Font.DemiBold }
                            MouseArea { anchors.fill: parent; onClicked: AppearanceControl.setStyle(sc.modelData.mode) }
                        }
                    }
                }
                RowLayout {
                    Layout.topMargin: AppearanceControl.needsConsent ? Tokens.spaceXs : Tokens.spaceLg
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Tokens.spaceMd
                    Repeater {
                        model: Themes.accents
                        delegate: ColumnLayout {
                            id: ac
                            required property var modelData
                            readonly property bool selected: AppearanceControl.accentKey === modelData.key
                            spacing: 6
                            Rectangle {
                                Layout.alignment: Qt.AlignHCenter
                                width: 32; height: 32; radius: 16
                                color: ac.modelData[Tokens.t.mode]
                                border.width: ac.selected ? 3 : 0; border.color: Tokens.text
                                MouseArea { anchors.fill: parent; onClicked: AppearanceControl.setAccent(ac.modelData.key) }
                                activeFocusOnTab: true
                                Keys.onReturnPressed: AppearanceControl.setAccent(ac.modelData.key)
                                Keys.onSpacePressed: AppearanceControl.setAccent(ac.modelData.key)
                                Accessible.role: Accessible.RadioButton
                                Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
                                Accessible.name: ac.modelData.label
                                Accessible.checked: ac.selected
                                FocusRing {}
                            }
                            Text { Layout.alignment: Qt.AlignHCenter; text: ac.modelData.label; color: ac.selected ? Tokens.text : Tokens.textMuted; font.pixelSize: Tokens.fontSm }
                        }
                    }
                }
            }

            // ---- 3: apps ----------------------------------------------------------------
            ColumnLayout {
                anchors.fill: parent
                visible: welcome.step === 3
                spacing: Tokens.spaceMd
                Text { text: qsTr("Get your apps"); color: Tokens.text; font.pixelSize: 24; font.weight: Font.Bold }
                Text {
                    Layout.fillWidth: true; wrapMode: Text.Wrap
                    text: qsTr("Astra installs apps from Flathub, the app store for Linux. Firefox is already here. Pick any app to open it in Discover — or find more there any time.")
                    color: Tokens.textMuted; font.pixelSize: Tokens.fontMd
                }
                GridLayout {
                    Layout.topMargin: Tokens.spaceSm
                    Layout.alignment: Qt.AlignHCenter
                    columns: 4; rowSpacing: Tokens.spaceSm; columnSpacing: Tokens.spaceSm
                    Repeater {
                        model: [
                            { id: "org.libreoffice.LibreOffice", name: "LibreOffice", what: "Documents & spreadsheets", icon: "libreoffice-startcenter" },
                            { id: "org.mozilla.Thunderbird", name: "Thunderbird", what: "Email", icon: "thunderbird" },
                            { id: "org.videolan.VLC", name: "VLC", what: "Videos & music", icon: "vlc" },
                            { id: "com.spotify.Client", name: "Spotify", what: "Music streaming", icon: "spotify" },
                            { id: "org.gimp.GIMP", name: "GIMP", what: "Photo editing", icon: "gimp" },
                            { id: "com.valvesoftware.Steam", name: "Steam", what: "Games", icon: "steam" },
                            { id: "com.obsproject.Studio", name: "OBS Studio", what: "Recording & streaming", icon: "com.obsproject.Studio" },
                            { id: "org.kde.krita", name: "Krita", what: "Drawing", icon: "krita" }
                        ]
                        delegate: Rectangle {
                            id: app
                            required property var modelData
                            implicitWidth: 152; implicitHeight: 64
                            activeFocusOnTab: true
                            Keys.onReturnPressed: Quickshell.execDetached(["plasma-discover", "appstream://" + app.modelData.id])
                            Keys.onSpacePressed: Quickshell.execDetached(["plasma-discover", "appstream://" + app.modelData.id])
                            Accessible.role: Accessible.Button
                            Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
                            Accessible.name: qsTr("%1, %2").arg(app.modelData.name).arg(app.modelData.what)
                            Accessible.onPressAction: Quickshell.execDetached(["plasma-discover", "appstream://" + app.modelData.id])
                            FocusRing {}
                            radius: Tokens.radiusMd
                            color: appMouse.containsMouse ? Tokens.surfaceHover : Tokens.surfaceRaised
                            RowLayout {
                                anchors { fill: parent; margins: Tokens.spaceSm }
                                spacing: Tokens.spaceSm
                                Kirigami.Icon { Layout.preferredWidth: 32; Layout.preferredHeight: 32; source: app.modelData.icon; fallback: "applications-other" }
                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 0
                                    Text { Layout.fillWidth: true; text: app.modelData.name; color: Tokens.text; font.pixelSize: Tokens.fontMd; font.weight: Font.DemiBold; elide: Text.ElideRight }
                                    Text { Layout.fillWidth: true; text: app.modelData.what; color: Tokens.textMuted; font.pixelSize: Tokens.fontSm; elide: Text.ElideRight }
                                }
                            }
                            MouseArea {
                                id: appMouse; anchors.fill: parent; hoverEnabled: true
                                onClicked: Quickshell.execDetached(["plasma-discover", "appstream://" + app.modelData.id])
                            }
                        }
                    }
                }
            }

            // ---- 4: where things are ----------------------------------------------------
            ColumnLayout {
                anchors.fill: parent
                visible: welcome.step === 4
                spacing: Tokens.spaceMd
                Text { text: qsTr("Where things are"); color: Tokens.text; font.pixelSize: 24; font.weight: Font.Bold }
                Repeater {
                    model: [
                        { icon: "search", title: "Apps and search",
                          text: DesktopLayout.taskbar ? qsTr("Click the Astra button at the bottom left — or press the Windows key — then type to find apps and settings.")
                                               : qsTr("Click Applications at the top left — or press the Windows key — then type to find apps and settings.") },
                        { icon: "audio-volume-high", title: "Wi-Fi, sound and more",
                          text: DesktopLayout.panelAtBottom
                              ? qsTr("Click the icons at the bottom right for Wi-Fi, Bluetooth, volume, brightness, updates, and to lock or shut down.")
                              : qsTr("Click the icons at the top right for Wi-Fi, Bluetooth, volume, brightness, updates, and to lock or shut down.") },
                        { icon: "applications-graphics", title: "Make it yours",
                          text: qsTr("Right-click the desktop, or use the brush in quick settings, to change the style, colour, wallpaper or layout.") },
                        { icon: "notifications", title: "Notifications",
                          text: qsTr("Click the clock to see your notifications and to turn on Do Not Disturb.") },
                        { icon: "software-update-available", title: "Updates look after themselves",
                          text: qsTr("Astra updates in the background and asks you to restart when it suits you. If an update ever fails, your computer goes back to the version that worked.") }
                    ]
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.topMargin: Tokens.spaceXs
                        spacing: Tokens.spaceMd
                        Rectangle {
                            Layout.preferredWidth: 40; Layout.preferredHeight: 40; radius: Tokens.radiusMd; color: Tokens.surfaceRaised
                            Kirigami.Icon { anchors.centerIn: parent; width: 20; height: 20; source: Tokens.symbolic(modelData.icon); fallback: modelData.icon; isMask: true; color: Tokens.accent }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 2
                            Text { text: modelData.title; color: Tokens.text; font.pixelSize: Tokens.fontMd; font.weight: Font.DemiBold }
                            Text { Layout.fillWidth: true; text: modelData.text; color: Tokens.textMuted; font.pixelSize: Tokens.fontMd; wrapMode: Text.Wrap }
                        }
                    }
                }
            }
        }

        // ---- buttons ------------------------------------------------------------------
        component WButton: Rectangle {
            id: btn
            property string text: ""
            property bool primary: false
            signal clicked()
            implicitWidth: label.implicitWidth + 36; implicitHeight: 38
            activeFocusOnTab: true
            Keys.onReturnPressed: btn.clicked()
            Keys.onSpacePressed: btn.clicked()
            Accessible.role: Accessible.Button
            Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
            Accessible.name: btn.text
            Accessible.onPressAction: btn.clicked()
            FocusRing {}
            radius: Tokens.radiusSm
            color: primary ? (bm.containsMouse ? Tokens.accentHover : Tokens.accent) : (bm.containsMouse ? Tokens.surfaceHover : Tokens.surfaceRaised)
            Text { id: label; anchors.centerIn: parent; text: btn.text; color: btn.primary ? Tokens.textOnAccent : Tokens.text; font.pixelSize: Tokens.fontMd; font.weight: Font.DemiBold }
            MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; onClicked: btn.clicked() }
        }
        RowLayout {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Tokens.spaceLg + 4 }
            WButton { visible: welcome.step > 0; text: qsTr("Back"); onClicked: welcome.step-- }
            Item { Layout.fillWidth: true }
            Text {
                visible: welcome.step === 0
                text: qsTr("Skip"); color: Tokens.textMuted; font.pixelSize: Tokens.fontMd
                MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: welcome.finish() }
            }
            WButton {
                primary: true
                text: welcome.step === 0 ? qsTr("Get started") : welcome.step === welcome.steps - 1 ? qsTr("Start using Astra") : qsTr("Next")
                onClicked: welcome.step === welcome.steps - 1 ? welcome.finish() : welcome.step++
            }
        }
    }
}
