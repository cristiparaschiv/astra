#include "dbus.h"

#include <QDBusConnection>
#include <QDBusMessage>
#include <QLoggingCategory>

Q_LOGGING_CATEGORY(lcDBus, "astra.bridge.dbus")

DBus::DBus(QObject *parent) : QObject(parent) {}

QVariantList DBus::convert(const QVariantList &args, const QString &signature)
{
    QVariantList out;
    out.reserve(args.size());
    for (qsizetype i = 0; i < args.size(); ++i) {
        const QVariant &v = args.at(i);
        const QChar t = i < signature.size() ? signature.at(i) : QChar();
        switch (t.toLatin1()) {
        case 'i': out << QVariant::fromValue<qint32>(v.toInt()); break;
        case 'u': out << QVariant::fromValue<quint32>(v.toUInt()); break;
        case 'x': out << QVariant::fromValue<qint64>(v.toLongLong()); break;
        case 't': out << QVariant::fromValue<quint64>(v.toULongLong()); break;
        case 'd': out << QVariant::fromValue<double>(v.toDouble()); break;
        case 'b': out << QVariant::fromValue<bool>(v.toBool()); break;
        case 's': out << QVariant::fromValue<QString>(v.toString()); break;
        default: out << v; break;
        }
    }
    return out;
}

void DBus::call(const QString &service, const QString &path, const QString &iface, const QString &method,
                const QVariantList &args, const QString &signature, bool systemBus)
{
    auto msg = QDBusMessage::createMethodCall(service, path, iface, method);
    msg.setArguments(convert(args, signature));
    auto bus = systemBus ? QDBusConnection::systemBus() : QDBusConnection::sessionBus();
    if (!bus.send(msg))
        qCWarning(lcDBus) << "failed to send" << service << path << iface << method << bus.lastError().message();
}
