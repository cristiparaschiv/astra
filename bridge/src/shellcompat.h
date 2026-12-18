#pragma once
// Plasma shell compatibility on the session bus.
//
// KDE components expect a shell at org.kde.plasmashell:
//  - kded's audio shortcuts and powerdevil call /org/kde/osdService (volume/brightness OSD);
//  - KWin's Meta key calls /PlasmaShell org.kde.PlasmaShell.activateLauncherMenu.
// ShellCompat owns that name when plasmashell isn't running and forwards calls to QML.

#include <QObject>
#include <QRect>
#include <QString>
#include <QtQml/qqmlregistration.h>

class QDBusServiceWatcher;

class ShellCompat : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(bool registered READ registered NOTIFY registeredChanged)

public:
    explicit ShellCompat(QObject *parent = nullptr);
    ~ShellCompat() override;
    bool registered() const { return m_registered; }

    // Tell Plasma's login splash (ksplashqml) the desktop is up. plasmashell normally sends these
    // stages; without them the splash waits for its ~30 s timeout.
    Q_INVOKABLE void notifySplashReady();

Q_SIGNALS:
    void registeredChanged();
    // kind: volume | microphone | mediaPlayer | brightness | keyboardBrightness | text
    void osd(const QString &kind, int value, int maximum, const QString &text, const QString &icon);
    void hideOsd();
    void launcherRequested();

private:
    void tryRegister();
    bool m_registered = false;
    QDBusServiceWatcher *m_watcher = nullptr;
};

// D-Bus object: /org/kde/osdService, interface org.kde.osdService
class OsdService : public QObject
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.kde.osdService")
public:
    explicit OsdService(ShellCompat *shell);

public Q_SLOTS:
    Q_SCRIPTABLE void brightnessChanged(int percent);
    // Plasma 6 per-display brightness (powerdevil): signature issi(iiii), seen on the bus.
    Q_SCRIPTABLE void screenBrightnessChanged(int percent, const QString &displayId, const QString &displayLabel,
                                              int priority, const QRect &screenGeometry);
    Q_SCRIPTABLE void keyboardBrightnessChanged(int percent);
    Q_SCRIPTABLE void volumeChanged(int percent);
    Q_SCRIPTABLE void volumeChanged(int percent, int maximumPercent);
    Q_SCRIPTABLE void microphoneVolumeChanged(int percent);
    Q_SCRIPTABLE void microphoneVolumeChanged(int percent, int maximumPercent);
    Q_SCRIPTABLE void mediaPlayerVolumeChanged(int percent, const QString &playerName, const QString &playerIconName);
    Q_SCRIPTABLE void kbdLayoutChanged(const QString &layoutName);
    Q_SCRIPTABLE void virtualDesktopChanged(const QString &name);
    Q_SCRIPTABLE void touchpadEnabledChanged(bool enabled);
    Q_SCRIPTABLE void wifiEnabledChanged(bool enabled);
    Q_SCRIPTABLE void bluetoothEnabledChanged(bool enabled);
    Q_SCRIPTABLE void wwanEnabledChanged(bool enabled);
    Q_SCRIPTABLE void powerManagementInhibitedChanged(bool inhibited);
    Q_SCRIPTABLE void powerProfileChanged(const QString &profile);
    Q_SCRIPTABLE void showText(const QString &icon, const QString &text);
    Q_SCRIPTABLE void hide();

private:
    void text(const QString &icon, const QString &text);
    ShellCompat *m_shell;
};

// D-Bus object: /PlasmaShell, interface org.kde.PlasmaShell (only what Astra supports)
class PlasmaShellService : public QObject
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.kde.PlasmaShell")
public:
    explicit PlasmaShellService(ShellCompat *shell);

public Q_SLOTS:
    Q_SCRIPTABLE void activateLauncherMenu();

private:
    ShellCompat *m_shell;
};
