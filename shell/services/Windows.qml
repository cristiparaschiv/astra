pragma Singleton
import QtQuick
import Quickshell
import org.kde.taskmanager as TaskManager

// Open windows, grouped per application. Data: KDE TasksModel (org_kde_plasma_window_management).
// Surfaces use `apps` and the functions below, never TasksModel directly (ARCHITECTURE §3.3 rule 1).
Singleton {
    id: root

    // [{ appId, appName, title, icon, rows: [int], active: bool }]
    property var apps: []

    function activateApp(app) {
        if (!app || app.rows.length === 0) return;
        if (app.rows.length === 1) {
            const idx = tasks.makeModelIndex(app.rows[0]);
            if (app.active) tasks.requestToggleMinimized(idx);
            else tasks.requestActivate(idx);
            return;
        }
        // several windows: cycle to the next one after the active window
        let next = 0;
        for (let i = 0; i < app.rows.length; i++)
            if (isActive(app.rows[i])) { next = (i + 1) % app.rows.length; break; }
        tasks.requestActivate(tasks.makeModelIndex(app.rows[next]));
    }

    function closeApp(app) {
        for (const row of app.rows) tasks.requestClose(tasks.makeModelIndex(row));
    }

    function isActive(row) {
        return tasks.data(tasks.makeModelIndex(row), TaskManager.AbstractTasksModel.IsActive) === true;
    }

    function rebuild() {
        const byApp = {};
        const order = [];
        for (let i = 0; i < tasks.count; i++) {
            const idx = tasks.makeModelIndex(i);
            const appId = tasks.data(idx, TaskManager.AbstractTasksModel.AppId) || ("window-" + i);
            if (!byApp[appId]) {
                byApp[appId] = {
                    appId: appId,
                    appName: tasks.data(idx, TaskManager.AbstractTasksModel.AppName) || "",
                    title: tasks.data(idx, Qt.DisplayRole) || "",
                    icon: tasks.data(idx, Qt.DecorationRole),
                    rows: [],
                    active: false
                };
                order.push(appId);
            }
            byApp[appId].rows.push(i);
            if (tasks.data(idx, TaskManager.AbstractTasksModel.IsActive) === true) byApp[appId].active = true;
        }
        apps = order.map(k => byApp[k]);
    }

    TaskManager.VirtualDesktopInfo { id: vdi }
    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        sortMode: TaskManager.TasksModel.SortManual
        filterByVirtualDesktop: false
        filterByScreen: false
        filterMinimized: false
        virtualDesktop: vdi.currentDesktop
    }

    // Coalesce bursts of model signals into one rebuild.
    Timer { id: debounce; interval: 30; onTriggered: root.rebuild() }
    Connections {
        target: tasks
        function onCountChanged() { debounce.restart(); }
        function onDataChanged() { debounce.restart(); }
        function onModelReset() { debounce.restart(); }
        function onLayoutChanged() { debounce.restart(); }
        function onRowsMoved() { debounce.restart(); }
    }
    Component.onCompleted: rebuild()
}
