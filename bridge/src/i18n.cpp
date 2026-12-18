#include "i18n.h"

#include <QCoreApplication>
#include <QLocale>
#include <QLoggingCategory>
#include <QQmlEngine>
#include <QTranslator>

Q_LOGGING_CATEGORY(lcI18n, "astra.bridge.i18n")

I18n::I18n(QObject *parent) : QObject(parent) {}

bool I18n::load(const QString &dir)
{
    if (m_translator) {
        QCoreApplication::removeTranslator(m_translator);
        delete m_translator;
        m_translator = nullptr;
    }
    auto *t = new QTranslator(this);
    const QLocale locale = QLocale::system();
    if (!t->load(locale, QStringLiteral("astra"), QStringLiteral("_"), dir, QStringLiteral(".qm"))) {
        delete t;
        qCInfo(lcI18n) << "no translation for" << locale.name() << "in" << dir << "(using English)";
        return false;
    }
    QCoreApplication::installTranslator(t);
    m_translator = t;
    m_language = t->language();
    Q_EMIT languageChanged();
    if (auto *engine = qmlEngine(this))
        engine->retranslate();
    qCInfo(lcI18n) << "loaded translation" << m_language;
    return true;
}
