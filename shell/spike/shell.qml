// Spike step 2: can Quickshell drive a panel + dock on KWin using KDE's
// task manager QML models (org_kde_plasma_window_management under the hood)?
// Run in the VM session:  qs -p ~/astra/shell/spike/shell.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import org.kde.taskmanager as TaskManager

ShellRoot {
    TaskManager.VirtualDesktopInfo { id: desktops }

    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterByVirtualDesktop: false
        filterByScreen: false
        filterMinimized: false
        sortMode: TaskManager.TasksModel.SortManual
        virtualDesktop: desktops.currentDesktop
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: perScreen
            required property var modelData

            // ---- Top panel: virtual desktops + clock --------------------
            PanelWindow {
                screen: perScreen.modelData
                anchors { top: true; left: true; right: true }
                implicitHeight: 32
                color: "#1e1f24"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 6

                    Repeater {
                        model: desktops.desktopIds
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            readonly property bool current: modelData === desktops.currentDesktop
                            width: 26; height: 20; radius: 6
                            color: current ? "#7aa2f7" : "#2e3038"
                            Text {
                                anchors.centerIn: parent
                                text: index + 1
                                color: current ? "#1e1f24" : "#c0c4d0"
                                font.pixelSize: 12
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: desktops.requestActivate(parent.modelData)
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        id: clock
                        color: "#e6e8ef"
                        font.pixelSize: 13
                        text: Qt.formatDateTime(new Date(), "ddd d MMM  HH:mm")
                        Timer {
                            interval: 1000; running: true; repeat: true
                            onTriggered: clock.text = Qt.formatDateTime(new Date(), "ddd d MMM  HH:mm")
                        }
                    }
                }
            }

            // ---- Bottom dock: live windows from KWin --------------------
            PanelWindow {
                screen: perScreen.modelData
                anchors { bottom: true }
                margins { bottom: 8 }
                exclusiveZone: 64
                implicitWidth: Math.max(dockRow.implicitWidth + 20, 120)
                implicitHeight: 56
                color: "transparent"

                Rectangle {
                    anchors.fill: parent
                    radius: 16
                    color: "#d01e1f24"
                    border.color: "#3a3c46"

                    Row {
                        id: dockRow
                        anchors.centerIn: parent
                        spacing: 8

                        Repeater {
                            model: tasks
                            delegate: Rectangle {
                                id: tile
                                required property int index
                                required property var model
                                width: 44; height: 44; radius: 10
                                color: tile.model.IsActive ? "#3b3f4c" : "transparent"

                                Image {
                                    anchors.centerIn: parent
                                    width: 32; height: 32
                                    sourceSize: Qt.size(64, 64)
                                    source: "image://icon/" + (tile.model.AppId ? tile.model.AppId : "application-x-executable")
                                }
                                Rectangle {   // running indicator
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    width: tile.model.IsActive ? 14 : 5; height: 3; radius: 2
                                    color: "#7aa2f7"
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: tasks.requestActivate(tasks.makeModelIndex(tile.index))
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
