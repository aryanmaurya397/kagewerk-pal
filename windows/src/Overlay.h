#pragma once
#include <QAbstractNativeEventFilter>
#include <QQuickView>
#include <QTimer>

class Senses;

// A see-through window over the main screen. Always on top, never takes focus, not in Alt+Tab.
// Clicks go through it, except while the pointer is on her or on her menu.
class Overlay : public QQuickView, public QAbstractNativeEventFilter {
    Q_OBJECT
public:
    explicit Overlay(Senses *senses);
    ~Overlay() override;
    void open();
    bool nativeEventFilter(const QByteArray &type, void *message, qintptr *result) override;

private:
    void fit();                 // cover the main screen
    void follow();              // where is the pointer?
    void setSolid(bool on);     // take clicks, or let them through
    void raiseAgain();          // the taskbar is "always on top" too: stay above it
    void refresh();
    Senses *m_senses;
    QTimer m_follow, m_raise;
    bool m_solid = false;
};
