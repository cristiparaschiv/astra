#pragma once
// Fire-and-forget D-Bus method calls from QML, with explicit argument types:
//   DBus.call("org.kde.ScreenBrightness", "/org/kde/ScreenBrightness/display0",
//             "org.kde.ScreenBrightness.Display", "SetBrightness", [5000, 0], "iu")
// QML numbers are doubles; `signature` (one char per argument: i u x t d b s) converts them.
#include <QObject>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

class DBus : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
public:
    explicit DBus(QObject *parent = nullptr);
    Q_INVOKABLE void call(const QString &service, const QString &path, const QString &iface, const QString &method,
                          const QVariantList &args = {}, const QString &signature = {}, bool systemBus = false);

    static QVariantList convert(const QVariantList &args, const QString &signature);
};
