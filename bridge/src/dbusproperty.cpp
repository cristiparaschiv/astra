#include "dbusproperty.h"

#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusVariant>

namespace {
constexpr auto kProps = "org.freedesktop.DBus.Properties";
}

DBusProperty::DBusProperty(QObject *parent) : QObject(parent) {}

#define SETTER(fn, member, type)                  \
    void DBusProperty::fn(type v)                 \
    {                                             \
        if (member == v) return;                  \
        member = v;                               \
        Q_EMIT sourceChanged();                   \
        setup();                                  \
    }
SETTER(setService, m_service, const QString &)
SETTER(setPath, m_path, const QString &)
SETTER(setIface, m_iface, const QString &)
SETTER(setName, m_name, const QString &)
SETTER(setSystemBus, m_systemBus, bool)
#undef SETTER

void DBusProperty::componentComplete()
{
    m_complete = true;
    setup();
}

namespace {
// Bindings often build paths from values that arrive later ("/org/x/" + name): skip until complete.
bool isUsablePath(const QString &p) { return p.startsWith(QLatin1Char('/')) && (p.size() == 1 || !p.endsWith(QLatin1Char('/'))); }
}

void DBusProperty::setup()
{
    if (!m_complete || m_service.isEmpty() || !isUsablePath(m_path) || m_iface.isEmpty() || m_name.isEmpty())
        return;
    auto bus = m_systemBus ? QDBusConnection::systemBus() : QDBusConnection::sessionBus();
    if (m_connected)
        bus.disconnect({}, {}, QString::fromLatin1(kProps), QStringLiteral("PropertiesChanged"), this,
                       SLOT(onPropertiesChanged(QString, QVariantMap, QStringList)));
    // Match on path + interface; the sender may be a unique name.
    m_connected = bus.connect(m_service, m_path, QString::fromLatin1(kProps), QStringLiteral("PropertiesChanged"), this,
                              SLOT(onPropertiesChanged(QString, QVariantMap, QStringList)));
    refresh();
}

void DBusProperty::refresh()
{
    if (m_service.isEmpty() || !isUsablePath(m_path))
        return;
    auto bus = m_systemBus ? QDBusConnection::systemBus() : QDBusConnection::sessionBus();
    auto msg = QDBusMessage::createMethodCall(m_service, m_path, QString::fromLatin1(kProps), QStringLiteral("Get"));
    msg << m_iface << m_name;
    auto *watcher = new QDBusPendingCallWatcher(bus.asyncCall(msg), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this](QDBusPendingCallWatcher *w) {
        QDBusPendingReply<QDBusVariant> reply = *w;
        if (reply.isError())
            setValue({}, false);
        else
            setValue(unwrap(reply.value().variant()), true);
        w->deleteLater();
    });
}

void DBusProperty::onPropertiesChanged(const QString &iface, const QVariantMap &changed, const QStringList &invalidated)
{
    if (iface != m_iface)
        return;
    if (changed.contains(m_name))
        setValue(unwrap(changed.value(m_name)), true);
    else if (invalidated.contains(m_name))
        refresh();
}

void DBusProperty::setValue(const QVariant &v, bool valid)
{
    if (m_value != v) {
        m_value = v;
        Q_EMIT valueChanged();
    }
    if (m_valid != valid) {
        m_valid = valid;
        Q_EMIT validChanged();
    }
}

QVariant DBusProperty::unwrap(const QVariant &v)
{
    if (v.canConvert<QDBusVariant>() && v.userType() == qMetaTypeId<QDBusVariant>())
        return unwrap(v.value<QDBusVariant>().variant());
    if (v.userType() == qMetaTypeId<QDBusArgument>()) {
        const auto arg = v.value<QDBusArgument>();
        if (arg.currentSignature() == QLatin1String("as"))
            return qdbus_cast<QStringList>(arg);
        if (arg.currentSignature() == QLatin1String("ai"))
            return QVariant::fromValue(qdbus_cast<QList<int>>(arg));
        return {}; // other complex types: not needed yet
    }
    return v;
}
