#include "shellcompat.h"

#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusMessage>
#include <QDBusServiceWatcher>
#include <QLoggingCategory>

Q_LOGGING_CATEGORY(lcCompat, "astra.bridge.compat")

namespace {
constexpr auto kService = "org.kde.plasmashell";
}

ShellCompat::ShellCompat(QObject *parent)
    : QObject(parent)
{
    auto bus = QDBusConnection::sessionBus();
    bus.registerObject(QStringLiteral("/org/kde/osdService"), new OsdService(this), QDBusConnection::ExportScriptableSlots);
    bus.registerObject(QStringLiteral("/PlasmaShell"), new PlasmaShellService(this), QDBusConnection::ExportScriptableSlots);

    // If plasmashell owns the name (e.g. in the Plasma fallback session), take it when it leaves.
    m_watcher = new QDBusServiceWatcher(QString::fromLatin1(kService), bus, QDBusServiceWatcher::WatchForUnregistration, this);
    connect(m_watcher, &QDBusServiceWatcher::serviceUnregistered, this, &ShellCompat::tryRegister);
    tryRegister();
}

ShellCompat::~ShellCompat()
{
    if (m_registered)
        QDBusConnection::sessionBus().unregisterService(QString::fromLatin1(kService));
}

void ShellCompat::tryRegister()
{
    const bool ok = QDBusConnection::sessionBus().registerService(QString::fromLatin1(kService));
    if (ok != m_registered) {
        m_registered = ok;
        Q_EMIT registeredChanged();
    }
    if (ok)
        qCInfo(lcCompat) << "registered" << kService << "(OSD, launcher key)";
    else
        qCWarning(lcCompat) << kService << "is owned by another process; will retry when it leaves";
}

void ShellCompat::notifySplashReady()
{
    for (const auto *stage : {"desktop", "ready"}) {
        auto msg = QDBusMessage::createMethodCall(QStringLiteral("org.kde.KSplash"), QStringLiteral("/KSplash"),
                                                  QStringLiteral("org.kde.KSplash"), QStringLiteral("setStage"));
        msg << QString::fromLatin1(stage);
        QDBusConnection::sessionBus().send(msg); // no-op if no splash is running
    }
    qCInfo(lcCompat) << "notified splash: desktop, ready";
}

// ---- org.kde.osdService ---------------------------------------------------------

OsdService::OsdService(ShellCompat *shell)
    : QObject(shell)
    , m_shell(shell)
{
}

void OsdService::brightnessChanged(int percent) { Q_EMIT m_shell->osd(QStringLiteral("brightness"), percent, 100, {}, QStringLiteral("brightness-high")); }
void OsdService::screenBrightnessChanged(int percent, const QString &, const QString &displayLabel, int, const QRect &)
{
    Q_EMIT m_shell->osd(QStringLiteral("brightness"), percent, 100, displayLabel, QStringLiteral("brightness-high"));
}
void OsdService::keyboardBrightnessChanged(int percent) { Q_EMIT m_shell->osd(QStringLiteral("keyboardBrightness"), percent, 100, {}, QStringLiteral("input-keyboard-brightness")); }
void OsdService::volumeChanged(int percent) { volumeChanged(percent, 100); }
void OsdService::volumeChanged(int percent, int maximumPercent) { Q_EMIT m_shell->osd(QStringLiteral("volume"), percent, maximumPercent, {}, {}); }
void OsdService::microphoneVolumeChanged(int percent) { microphoneVolumeChanged(percent, 100); }
void OsdService::microphoneVolumeChanged(int percent, int maximumPercent) { Q_EMIT m_shell->osd(QStringLiteral("microphone"), percent, maximumPercent, {}, QStringLiteral("audio-input-microphone")); }
void OsdService::mediaPlayerVolumeChanged(int percent, const QString &playerName, const QString &playerIconName) { Q_EMIT m_shell->osd(QStringLiteral("mediaPlayer"), percent, 100, playerName, playerIconName); }
void OsdService::kbdLayoutChanged(const QString &layoutName) { text(QStringLiteral("input-keyboard"), layoutName); }
void OsdService::virtualDesktopChanged(const QString &name) { text(QStringLiteral("virtual-desktops"), name); }
void OsdService::touchpadEnabledChanged(bool enabled) { text(QStringLiteral("input-touchpad"), enabled ? tr("Touchpad on") : tr("Touchpad off")); }
void OsdService::wifiEnabledChanged(bool enabled) { text(QStringLiteral("network-wireless"), enabled ? tr("Wi-Fi on") : tr("Wi-Fi off")); }
void OsdService::bluetoothEnabledChanged(bool enabled) { text(QStringLiteral("network-bluetooth"), enabled ? tr("Bluetooth on") : tr("Bluetooth off")); }
void OsdService::wwanEnabledChanged(bool enabled) { text(QStringLiteral("network-mobile"), enabled ? tr("Mobile network on") : tr("Mobile network off")); }
void OsdService::powerManagementInhibitedChanged(bool inhibited) { text(QStringLiteral("system-suspend-uninhibited"), inhibited ? tr("Sleep and screen locking blocked") : tr("Sleep and screen locking allowed")); }
void OsdService::powerProfileChanged(const QString &profile) { text(QStringLiteral("speedometer"), profile); }
void OsdService::showText(const QString &icon, const QString &t) { text(icon, t); }
void OsdService::hide() { Q_EMIT m_shell->hideOsd(); }
void OsdService::text(const QString &icon, const QString &t) { Q_EMIT m_shell->osd(QStringLiteral("text"), -1, 0, t, icon); }

// ---- org.kde.PlasmaShell ----------------------------------------------------------

PlasmaShellService::PlasmaShellService(ShellCompat *shell)
    : QObject(shell)
    , m_shell(shell)
{
}

void PlasmaShellService::activateLauncherMenu() { Q_EMIT m_shell->launcherRequested(); }
