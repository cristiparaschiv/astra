#pragma once
// A live D-Bus property for QML: fetches on start, follows PropertiesChanged.
//   DBusProperty { id: nl; service: "org.kde.KWin"; path: "/org/kde/KWin/NightLight"
//                  iface: "org.kde.KWin.NightLight"; name: "enabled" }   // nl.value, nl.valid
#include <QObject>
#include <QQmlParserStatus>
#include <QVariant>
#include <QtQml/qqmlregistration.h>

class DBusProperty : public QObject, public QQmlParserStatus
{
    Q_OBJECT
    QML_ELEMENT
    Q_INTERFACES(QQmlParserStatus)
    Q_PROPERTY(QString service READ service WRITE setService NOTIFY sourceChanged)
    Q_PROPERTY(QString path READ path WRITE setPath NOTIFY sourceChanged)
    Q_PROPERTY(QString iface READ iface WRITE setIface NOTIFY sourceChanged)
    Q_PROPERTY(QString name READ name WRITE setName NOTIFY sourceChanged)
    Q_PROPERTY(bool systemBus READ systemBus WRITE setSystemBus NOTIFY sourceChanged)
    Q_PROPERTY(QVariant value READ value NOTIFY valueChanged)
    Q_PROPERTY(bool valid READ valid NOTIFY validChanged)

public:
    explicit DBusProperty(QObject *parent = nullptr);

    QString service() const { return m_service; }
    QString path() const { return m_path; }
    QString iface() const { return m_iface; }
    QString name() const { return m_name; }
    bool systemBus() const { return m_systemBus; }
    QVariant value() const { return m_value; }
    bool valid() const { return m_valid; }
    void setService(const QString &v);
    void setPath(const QString &v);
    void setIface(const QString &v);
    void setName(const QString &v);
    void setSystemBus(bool v);

    Q_INVOKABLE void refresh();

    void classBegin() override {}
    void componentComplete() override;

Q_SIGNALS:
    void sourceChanged();
    void valueChanged();
    void validChanged();

private Q_SLOTS:
    void onPropertiesChanged(const QString &iface, const QVariantMap &changed, const QStringList &invalidated);

private:
    void setup();
    void setValue(const QVariant &v, bool valid);
    static QVariant unwrap(const QVariant &v);

    QString m_service, m_path, m_iface, m_name;
    bool m_systemBus = false;
    bool m_complete = false;
    bool m_connected = false;
    QVariant m_value;
    bool m_valid = false;
};
