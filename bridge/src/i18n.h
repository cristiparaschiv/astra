#pragma once
// Translations for the shell's QML (qsTr). Quickshell doesn't load translators for configs,
// so the shell calls I18n.load(<shell dir>/translations) at startup.
#include <QObject>
#include <QString>
#include <QtQml/qqmlregistration.h>

class QTranslator;

class I18n : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QString language READ language NOTIFY languageChanged)
public:
    explicit I18n(QObject *parent = nullptr);
    QString language() const { return m_language; }
    // Loads astra_<locale>.qm from `dir` for the system locale; returns true if a translation was loaded.
    Q_INVOKABLE bool load(const QString &dir);
Q_SIGNALS:
    void languageChanged();
private:
    QTranslator *m_translator = nullptr;
    QString m_language;
};
