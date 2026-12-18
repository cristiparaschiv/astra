# Shell spike (step 2)

`shell.qml` tests whether Quickshell can build a panel and dock on KWin using KDE's
`org.kde.taskmanager` QML models (backed by `org_kde_plasma_window_management` and
`org_kde_plasma_virtual_desktop_management`).

Sync and run (from the Mac; runs in the VM's Plasma session alongside plasmashell):

```sh
rsync -a shell/ astra-dev:astra/shell/
ssh astra-dev 'systemd-run --user --unit=astra-spike-shell qs -p ~/astra/shell/spike/shell.qml'
ssh astra-dev 'journalctl --user -u astra-spike-shell -f'   # logs
ssh astra-dev 'systemctl --user stop astra-spike-shell'     # stop
```

Quickshell reloads `shell.qml` when it changes, so re-running `rsync` updates the session live.
