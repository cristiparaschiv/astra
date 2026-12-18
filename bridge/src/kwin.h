#pragma once
// KWin control over D-Bus (things the KDE task manager QML models don't expose).
#include <QObject>
#include <QtQml/qqmlregistration.h>

class KWin : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
public:
    explicit KWin(QObject *parent = nullptr);
    Q_INVOKABLE void setCurrentDesktop(int number); // 1-based
    Q_INVOKABLE void showDesktop(bool show);
    Q_INVOKABLE void reconfigure();
};
