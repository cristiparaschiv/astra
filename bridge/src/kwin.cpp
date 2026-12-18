#include "kwin.h"

#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCall>

namespace {
void callKWin(const QString &method, const QVariantList &args = {})
{
    auto msg = QDBusMessage::createMethodCall(QStringLiteral("org.kde.KWin"), QStringLiteral("/KWin"), QStringLiteral("org.kde.KWin"), method);
    msg.setArguments(args);
    QDBusConnection::sessionBus().asyncCall(msg);
}
}

KWin::KWin(QObject *parent) : QObject(parent) {}

void KWin::setCurrentDesktop(int number) { callKWin(QStringLiteral("setCurrentDesktop"), {number}); }
void KWin::showDesktop(bool show) { callKWin(QStringLiteral("showDesktop"), {show}); }
void KWin::reconfigure() { callKWin(QStringLiteral("reconfigure")); }
