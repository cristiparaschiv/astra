import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import org.kde.kirigami as Kirigami
import qs.style
import qs.services
import qs.surfaces.welcome

// Appearance & layout (PRD §6.14): style (dark/light), accent, wallpaper, layout preset.
// Opens from quick settings, the launcher and the desktop menu. Changes apply immediately.
PanelWindow {
    id: page
    required property string screenName
    readonly property bool open: ShellState.popup === "appearance" && ShellState.screenName === screenName

    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "astra-appearance"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: open || dim.opacity > 0

    // Wallpapers: Astra's own + KDE's (thumbnail, light file, dark file) — listed once when opened.
    property var kdeWallpapers: []
    onOpenChanged: if (open && kdeWallpapers.length === 0) lister.running = true
    Process {
        id: lister
        command: ["sh", "-c", `
            for d in /usr/share/wallpapers/*/contents; do
              n=$(basename qsTr("$(dirname ")$d")")
              light=$(ls -S "$d"/images/* 2>/dev/null | head -1)
              dark=$(ls -S "$d"/images_dark/* 2>/dev/null | head -1)
              thumb="$d/screenshot.png"; [ -f "$thumb" ] || thumb=$(ls -Sr "$d"/images/* 2>/dev/null | head -1)
              [ -n "$light" ] && echo "$n|$thumb|$light|$dark"
            done`]
        stdout: StdioCollector {
            onStreamFinished: page.kdeWallpapers = text.split("\n").filter(l => l.includes("|")).map(l => {
                const f = l.split("|"); return { name: f[0], thumb: f[1], light: f[2], dark: f[3] };
            })
        }
    }
    Process {
        id: chooser
        command: ["kdialog", "--title", "Choose a wallpaper", "--getopenfilename", Quickshell.env("HOME") + "/Pictures",
                  qsTr("Images (*.png *.jpg *.jpeg *.webp *.jxl *.svg)")]
        stdout: StdioCollector { onStreamFinished: { const p = text.trim(); if (p !== "") AppearanceControl.setWallpaper(p); } }
    }

    Rectangle {
        id: dim
        anchors.fill: parent
        color: "#000000"
        opacity: page.open ? 0.45 : 0
        Behavior on opacity { NumberAnimation { duration: Tokens.motionNormal } }
        MouseArea { anchors.fill: parent; onClicked: ShellState.close() }
    }

    // Test hook: scroll the page to a fraction (0..1) of its length.
    function scrollTo(f) { scroller.ScrollBar.vertical.position = f * (1 - scroller.ScrollBar.vertical.size); }
    Connections { target: ShellState; function onTestScrollChanged() { if (ShellState.testScroll >= 0) page.scrollTo(ShellState.testScroll); } }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(820, parent.width - 48); height: Math.min(640, parent.height - 48)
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

        RowLayout {
            id: header
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Tokens.spaceLg; leftMargin: 28 }
            Text { Layout.fillWidth: true; text: qsTr("Appearance & layout"); color: Tokens.text; font.pixelSize: 22; font.weight: Font.Bold }
            IconButton { icon: "window-close"; accessibleName: qsTr("Close"); onClicked: ShellState.close() }
        }

        ScrollView {
            id: scroller
            anchors { left: parent.left; right: parent.right; top: header.bottom; bottom: footer.top; topMargin: Tokens.spaceSm; leftMargin: 28; rightMargin: 12 }
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            // Always show the scrollbar when there's more below, so it's clear the page continues.
            ScrollBar.vertical.policy: contentHeight > height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
            ColumnLayout {
                width: card.width - 56
                spacing: Tokens.spaceLg

                component SectionTitle: Text { color: Tokens.text; font.pixelSize: Tokens.fontLg; font.weight: Font.DemiBold; Layout.topMargin: Tokens.spaceSm }

                // ---- Style ----
                SectionTitle { text: qsTr("Style") }
                RowLayout {
                    spacing: Tokens.spaceMd
                    Repeater {
                        model: [{ mode: "dark", label: "Dark", key: "ember" }, { mode: "light", label: "Light", key: "emberlight" }]
                        delegate: Rectangle {
                            id: styleCard
                            required property var modelData
                            readonly property var th: Themes.all[modelData.key]
                            readonly property bool selected: Tokens.t.mode === modelData.mode
                            activeFocusOnTab: true
                            Keys.onReturnPressed: AppearanceControl.setStyle(styleCard.modelData.mode)
                            Keys.onSpacePressed: AppearanceControl.setStyle(styleCard.modelData.mode)
                            Accessible.role: Accessible.Button
                            Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
                            Accessible.name: styleCard.modelData.label
                            Accessible.onPressAction: AppearanceControl.setStyle(styleCard.modelData.mode)
                            FocusRing {}
                            implicitWidth: 220; implicitHeight: 150
                            radius: Tokens.radiusMd
                            color: "transparent"
                            border.width: selected ? 2 : 1
                            border.color: selected ? Tokens.accent : Tokens.border
                            Rectangle {   // mini preview in that theme's colours
                                anchors { fill: parent; margins: 8; bottomMargin: 34 }
                                radius: Tokens.radiusSm
                                color: styleCard.th.surface
                                border.color: styleCard.th.border
                                Rectangle { width: parent.width; height: 12; radius: Tokens.radiusSm; color: styleCard.th.surfaceRaised }
                                Rectangle { x: 12; y: 24; width: parent.width * 0.55; height: 8; radius: 4; color: styleCard.th.text; opacity: 0.85 }
                                Rectangle { x: 12; y: 40; width: parent.width * 0.4; height: 8; radius: 4; color: styleCard.th.textMuted }
                                Rectangle { x: 12; y: 62; width: 58; height: 18; radius: 6; color: AppearanceControl.accentHex(AppearanceControl.accentKey, styleCard.modelData.mode) }
                            }
                            Text { anchors { left: parent.left; bottom: parent.bottom; margins: 10 } text: styleCard.modelData.label; color: Tokens.text; font.pixelSize: Tokens.fontMd; font.weight: Font.DemiBold }
                            MouseArea { anchors.fill: parent; onClicked: AppearanceControl.setStyle(styleCard.modelData.mode) }
                        }
                    }
                }

                // ---- Accent ----
                SectionTitle { text: qsTr("Accent colour") }
                RowLayout {
                    spacing: Tokens.spaceMd
                    Repeater {
                        model: Themes.accents
                        delegate: ColumnLayout {
                            id: acc
                            required property var modelData
                            readonly property bool selected: AppearanceControl.accentKey === modelData.key
                            spacing: 6
                            Rectangle {
                                Layout.alignment: Qt.AlignHCenter
                                width: 36; height: 36; radius: 18
                                color: acc.modelData[Tokens.t.mode]
                                border.width: acc.selected ? 3 : 0
                                border.color: Tokens.text
                                MouseArea { anchors.fill: parent; onClicked: AppearanceControl.setAccent(acc.modelData.key) }
                                activeFocusOnTab: true
                                Keys.onReturnPressed: AppearanceControl.setAccent(acc.modelData.key)
                                Keys.onSpacePressed: AppearanceControl.setAccent(acc.modelData.key)
                                Accessible.role: Accessible.RadioButton
                                Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
                                Accessible.name: acc.modelData.label
                                Accessible.checked: acc.selected
                                FocusRing {}
                            }
                            Text { Layout.alignment: Qt.AlignHCenter; text: acc.modelData.label; color: acc.selected ? Tokens.text : Tokens.textMuted; font.pixelSize: Tokens.fontSm }
                        }
                    }
                }

                // ---- Wallpaper ----
                // ---- App icons: uniform tiles or as drawn ----
                RowLayout {
                    spacing: Tokens.spaceSm
                    Text { text: qsTr("App icons"); color: Tokens.text; font.pixelSize: Tokens.fontMd; font.weight: Font.DemiBold; Layout.rightMargin: Tokens.spaceMd }
                    Repeater {
                        model: [{ label: qsTr("Uniform tiles"), key: "tiles" }, { label: qsTr("As designed"), key: "natural" }]
                        delegate: Rectangle {
                            id: ic
                            required property var modelData
                            readonly property bool selected: Appearance.iconStyle === modelData.key
                            implicitWidth: icLabel.implicitWidth + 28; implicitHeight: 34
                            radius: Tokens.radiusSm
                            color: selected ? Tokens.accent : (icMouse.containsMouse ? Tokens.surfaceHover : Tokens.surfaceRaised)
                            Text { id: icLabel; anchors.centerIn: parent; text: ic.modelData.label; color: ic.selected ? Tokens.textOnAccent : Tokens.text; font.pixelSize: Tokens.fontMd }
                            activeFocusOnTab: true
                            Keys.onReturnPressed: Appearance.setIconStyle(ic.modelData.key)
                            Keys.onSpacePressed: Appearance.setIconStyle(ic.modelData.key)
                            Accessible.role: Accessible.RadioButton
                            Accessible.ignored: !visible
                            Accessible.name: qsTr("App icons: %1").arg(ic.modelData.label)
                            Accessible.checked: ic.selected
                            FocusRing {}
                            MouseArea { id: icMouse; anchors.fill: parent; hoverEnabled: true; onClicked: Appearance.setIconStyle(ic.modelData.key) }
                        }
                    }
                }

                SectionTitle { text: qsTr("Wallpaper") }
                Flow {
                    Layout.fillWidth: true
                    spacing: Tokens.spaceSm
                    component WallTile: Rectangle {
                        id: tile
                        property string thumb: ""
                        property string file: ""
                        property string label: ""
                        property bool selected: false
                        signal chosen()
                        width: 168; height: 112
                        radius: Tokens.radiusSm
                        color: Tokens.surfaceRaised
                        activeFocusOnTab: true
                        Keys.onReturnPressed: tile.chosen()
                        Keys.onSpacePressed: tile.chosen()
                        Accessible.role: Accessible.RadioButton
                        Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
                        Accessible.name: qsTr("Wallpaper: %1").arg(tile.label)
                        Accessible.checked: tile.selected
                        FocusRing {}
                        border.width: selected ? 2 : 1
                        border.color: selected ? Tokens.accent : Tokens.border
                        Image {
                            anchors { fill: parent; margins: 3; bottomMargin: 22 }
                            source: tile.thumb !== "" ? "file://" + tile.thumb : ""
                            sourceSize: Qt.size(320, 180)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            clip: true
                        }
                        Text { anchors { left: parent.left; bottom: parent.bottom; margins: 5; leftMargin: 7 } text: tile.label; color: Tokens.textMuted; font.pixelSize: Tokens.fontSm; elide: Text.ElideRight; width: parent.width - 14 }
                        MouseArea { anchors.fill: parent; onClicked: tile.chosen() }
                    }
                    WallTile {   // theme default
                        thumb: Tokens.wallpaperDir + "/" + Tokens.t.wallpaper
                        label: qsTr("Astra (follows style)")
                        selected: Appearance.wallpaper === ""
                        onChosen: AppearanceControl.setWallpaper("")
                    }
                    Repeater {
                        model: page.kdeWallpapers
                        delegate: WallTile {
                            required property var modelData
                            readonly property string fileForMode: !Tokens.dark || modelData.dark === "" ? modelData.light : modelData.dark
                            thumb: modelData.thumb
                            label: modelData.name
                            selected: Appearance.wallpaper !== "" && (Appearance.wallpaper === modelData.light || Appearance.wallpaper === modelData.dark)
                            onChosen: AppearanceControl.setWallpaper(fileForMode)
                        }
                    }
                    Rectangle {   // choose your own
                        width: 168; height: 112
                        radius: Tokens.radiusSm
                        color: ownMouse.containsMouse ? Tokens.surfaceHover : Tokens.surfaceRaised
                        border.color: Tokens.border
                        ColumnLayout {
                            anchors.centerIn: parent
                            Kirigami.Icon { Layout.alignment: Qt.AlignHCenter; width: 24; height: 24; source: "list-add-symbolic"; fallback: "list-add"; isMask: true; color: Tokens.text }
                            Text { text: qsTr("Choose your own…"); color: Tokens.text; font.pixelSize: Tokens.fontSm }
                        }
                        MouseArea { id: ownMouse; anchors.fill: parent; hoverEnabled: true; onClicked: chooser.running = true }
                    }
                }

                // ---- Layout ----
                SectionTitle { text: qsTr("Layout") }
                RowLayout {
                    spacing: Tokens.spaceMd
                    Repeater {
                        model: ["windows", "mac", "astra"]
                        delegate: ColumnLayout {
                            id: lay
                            required property string modelData
                            spacing: 6
                            LayoutPreview {
                                layout: lay.modelData
                                activeFocusOnTab: true
                                Keys.onReturnPressed: DesktopLayout.setLayout(lay.modelData)
                                Keys.onSpacePressed: DesktopLayout.setLayout(lay.modelData)
                                Accessible.role: Accessible.RadioButton
                                Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
                                Accessible.name: qsTr("Layout: %1").arg(DesktopLayout.presets[lay.modelData].label)
                                Accessible.checked: selected
                                FocusRing {}
                                selected: DesktopLayout.layout === lay.modelData
                                MouseArea { anchors.fill: parent; onClicked: DesktopLayout.setLayout(lay.modelData) }
                            }
                            Text { text: DesktopLayout.presets[lay.modelData].label; color: Tokens.text; font.pixelSize: Tokens.fontMd }
                        }
                    }
                }
                // Dock position (layouts with a dock)
                RowLayout {
                    visible: DesktopLayout.dock
                    spacing: Tokens.spaceSm
                    Text { text: qsTr("Dock position"); color: Tokens.text; font.pixelSize: Tokens.fontMd; font.weight: Font.DemiBold; Layout.rightMargin: Tokens.spaceMd }
                    Repeater {
                        model: [{ label: qsTr("Bottom"), key: "bottom" }, { label: qsTr("Left"), key: "left" }, { label: qsTr("Right"), key: "right" }]
                        delegate: Rectangle {
                            id: de
                            required property var modelData
                            readonly property bool selected: DesktopLayout.dockEdge === modelData.key
                            implicitWidth: deLabel.implicitWidth + 28; implicitHeight: 34
                            radius: Tokens.radiusSm
                            color: selected ? Tokens.accent : (deMouse.containsMouse ? Tokens.surfaceHover : Tokens.surfaceRaised)
                            Text { id: deLabel; anchors.centerIn: parent; text: de.modelData.label; color: de.selected ? Tokens.textOnAccent : Tokens.text; font.pixelSize: Tokens.fontMd }
                            activeFocusOnTab: visible
                            Keys.onReturnPressed: DesktopLayout.setDockEdge(de.modelData.key)
                            Keys.onSpacePressed: DesktopLayout.setDockEdge(de.modelData.key)
                            Accessible.role: Accessible.RadioButton
                            Accessible.ignored: !visible
                            Accessible.name: qsTr("Dock position: %1").arg(de.modelData.label)
                            Accessible.checked: de.selected
                            FocusRing {}
                            MouseArea { id: deMouse; anchors.fill: parent; hoverEnabled: true; onClicked: DesktopLayout.setDockEdge(de.modelData.key) }
                        }
                    }
                }

                // ---- Apps ----
                SectionTitle { text: qsTr("Apps") }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spaceMd
                    Text {
                        Layout.fillWidth: true; wrapMode: Text.Wrap
                        text: AppearanceControl.manageApps
                            ? qsTr("Apps use Astra's look and follow the style above.")
                            : qsTr("Apps keep your own look (%1). The style above changes only the desktop.").arg(AppearanceControl.appsScheme)
                        color: Tokens.textMuted; font.pixelSize: Tokens.fontMd
                    }
                    Rectangle {
                        readonly property bool restore: AppearanceControl.manageApps
                        visible: !restore || AppearanceControl.backupExists
                        implicitWidth: appsBtn.implicitWidth + 28; implicitHeight: 34
                        radius: Tokens.radiusSm
                        color: appsMouse.containsMouse ? Tokens.surfaceHover : Tokens.surfaceRaised
                        activeFocusOnTab: visible
                        Keys.onReturnPressed: appsMouse.clicked(null)
                        Keys.onSpacePressed: appsMouse.clicked(null)
                        Accessible.role: Accessible.Button
                        Accessible.ignored: !visible
                        Accessible.name: appsBtn.text
                        FocusRing {}
                        Text { id: appsBtn; anchors.centerIn: parent; text: parent.restore ? qsTr("Restore my previous look") : qsTr("Use Astra's look for apps"); color: Tokens.text; font.pixelSize: Tokens.fontMd }
                        MouseArea { id: appsMouse; anchors.fill: parent; hoverEnabled: true; onClicked: parent.restore ? AppearanceControl.restorePreviousLook() : AppearanceControl.useAstraLook() }
                    }
                }

                // ---- Accessibility ----
                SectionTitle { text: qsTr("Accessibility") }
                SwitchRow {
                    Layout.fillWidth: true
                    title: qsTr("Reduce motion")
                    description: qsTr("Turn off animations in the desktop and in windows.")
                    checked: Appearance.reduceMotion
                    onToggled: AppearanceControl.setAccessibility(!Appearance.reduceMotion, Appearance.highContrast, Appearance.textScale)
                }
                SwitchRow {
                    Layout.fillWidth: true
                    title: qsTr("High contrast")
                    description: qsTr("Black and white with strong borders, for easier reading.")
                    checked: Appearance.highContrast
                    onToggled: AppearanceControl.setAccessibility(Appearance.reduceMotion, !Appearance.highContrast, Appearance.textScale)
                }
                RowLayout {
                    spacing: Tokens.spaceSm
                    Text { text: qsTr("Text size"); color: Tokens.text; font.pixelSize: Tokens.fontMd; font.weight: Font.DemiBold; Layout.rightMargin: Tokens.spaceMd }
                    Repeater {
                        model: [{ label: qsTr("Small"), scale: 0.9 }, { label: qsTr("Default"), scale: 1.0 },
                                { label: qsTr("Large"), scale: 1.15 }, { label: qsTr("Larger"), scale: 1.3 }]
                        delegate: Rectangle {
                            id: ts
                            required property var modelData
                            readonly property bool selected: Math.abs(Appearance.textScale - modelData.scale) < 0.01
                            implicitWidth: tsLabel.implicitWidth + 28; implicitHeight: 34
                            radius: Tokens.radiusSm
                            color: selected ? Tokens.accent : (tsMouse.containsMouse ? Tokens.surfaceHover : Tokens.surfaceRaised)
                            Text { id: tsLabel; anchors.centerIn: parent; text: ts.modelData.label; color: ts.selected ? Tokens.textOnAccent : Tokens.text; font.pixelSize: Tokens.fontMd }
                            activeFocusOnTab: true
                            Keys.onReturnPressed: AppearanceControl.setAccessibility(Appearance.reduceMotion, Appearance.highContrast, ts.modelData.scale)
                            Keys.onSpacePressed: AppearanceControl.setAccessibility(Appearance.reduceMotion, Appearance.highContrast, ts.modelData.scale)
                            Accessible.role: Accessible.RadioButton
                            Accessible.ignored: !visible
                            Accessible.name: qsTr("Text size: %1").arg(ts.modelData.label)
                            Accessible.checked: ts.selected
                            FocusRing {}
                            MouseArea { id: tsMouse; anchors.fill: parent; hoverEnabled: true; onClicked: AppearanceControl.setAccessibility(Appearance.reduceMotion, Appearance.highContrast, ts.modelData.scale) }
                        }
                    }
                }
                Item { implicitHeight: Tokens.spaceMd }
            }
        }

        RowLayout {
            id: footer
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Tokens.spaceLg; leftMargin: 28 }
            Text {
                text: qsTr("Fonts, cursors, window behaviour and more are in System Settings.")
                color: Tokens.textMuted; font.pixelSize: Tokens.fontSm; Layout.fillWidth: true
            }
            Rectangle {
                implicitWidth: more.implicitWidth + 28; implicitHeight: 34
                radius: Tokens.radiusSm
                color: moreMouse.containsMouse ? Tokens.surfaceHover : Tokens.surfaceRaised
                Text { id: more; anchors.centerIn: parent; text: "More settings…"; color: Tokens.text; font.pixelSize: Tokens.fontMd }
                MouseArea { id: moreMouse; anchors.fill: parent; hoverEnabled: true; onClicked: { ShellState.close(); Apps.launch("systemsettings"); } }
            }
        }
    }
}
