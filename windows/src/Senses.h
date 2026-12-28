#pragma once
#include <QColor>
#include <QObject>
#include <QPoint>
#include <QTimer>
#include <QVariant>
#include <atomic>
#include <thread>

class QWindow;

// Everything she notices. Only reads; nothing leaves this computer, and no keys are ever read.
class Senses : public QObject {
    Q_OBJECT
    Q_PROPERTY(int battery READ battery NOTIFY batteryChanged)
    Q_PROPERTY(bool charging READ charging NOTIFY chargingChanged)
    Q_PROPERTY(bool music READ music NOTIFY musicChanged)
    Q_PROPERTY(bool online READ online NOTIFY onlineChanged)
    Q_PROPERTY(int cpu READ cpu NOTIFY cpuChanged)
    Q_PROPERTY(QString app READ app NOTIFY titleChanged)
    Q_PROPERTY(QString title READ title NOTIFY titleChanged)
    Q_PROPERTY(QString focusId READ focusId NOTIFY titleChanged)
    Q_PROPERTY(bool fullscreen READ fullscreen NOTIFY fullscreenChanged)
    Q_PROPERTY(bool locked READ locked NOTIFY lockedChanged)
    Q_PROPERTY(QVariantList wins READ wins NOTIFY winsChanged)
    Q_PROPERTY(double typing READ typing NOTIFY typingChanged)
    Q_PROPERTY(double floorY READ floorY NOTIFY barChanged)
    Q_PROPERTY(double homeX READ homeX NOTIFY barChanged)
    Q_PROPERTY(QColor bg READ bg NOTIFY themeChanged)
    Q_PROPERTY(QColor ink READ ink NOTIFY themeChanged)
    Q_PROPERTY(bool autostart READ autostart WRITE setAutostart NOTIFY autostartChanged)
    Q_PROPERTY(bool freshBoot READ freshBoot CONSTANT)
    Q_PROPERTY(QVariantMap fake READ fake WRITE setFake NOTIFY fakeChanged)   // test overrides

public:
    explicit Senses(const QString &file, QObject *parent = nullptr);
    ~Senses() override;
    void attach(QWindow *w);        // the overlay: window positions are measured from its corner

    int battery() const { return m_battery; }
    bool charging() const { return m_charging; }
    bool music() const { return m_music; }
    bool online() const { return m_online; }
    int cpu() const { return m_cpu; }
    QString app() const { return m_app; }
    QString title() const { return m_title; }
    QString focusId() const { return m_focusId; }
    bool fullscreen() const { return m_fullscreen; }
    bool locked() const { return m_locked; }
    QVariantList wins() const { return m_wins; }
    double typing() const { return m_typing; }
    double floorY() const { return m_floorY; }
    double homeX() const { return m_homeX; }
    QColor bg() const { return m_dark ? QColor("#13203b") : QColor("#f8f8f0"); }
    QColor ink() const { return m_dark ? QColor("#f3f3e6") : QColor("#13203b"); }
    bool autostart() const;
    void setAutostart(bool on);
    bool freshBoot() const;
    QVariantMap fake() const { return m_fake; }
    void setFake(const QVariantMap &f) { m_fake = f; emit fakeChanged(); slow(); scan(); }

    Q_INVOKABLE void rescan() { m_soon.start(70); }
    Q_INVOKABLE QString load() const;
    Q_INVOKABLE void store(const QString &json) const;
    Q_INVOKABLE void notify(const QString &title, const QString &text) { emit notifyAsked(title, text); }
    Q_INVOKABLE void quit() { emit quitAsked(); }
    Q_INVOKABLE double cursorX() const { return m_cursor.x(); }

    void setCursor(QPointF p) { m_cursor = p; }
    void setLocked(bool on);
    void woke();
    void windowMoving(bool on);     // somebody is dragging a window: look more often

signals:
    void batteryChanged(); void chargingChanged(); void musicChanged(); void onlineChanged(); void cpuChanged();
    void titleChanged(); void fullscreenChanged(); void lockedChanged(); void winsChanged(); void typingChanged();
    void barChanged(); void themeChanged(); void autostartChanged(); void fakeChanged();
    void scanned();
    void back();                    // unlocked, or woken from sleep
    void notifyAsked(const QString &title, const QString &text);
    void quitAsked();

private:
    struct Seen { QVariantList wins; QString app, title, focusId; bool fullscreen = false; double floorY = 0, homeX = 0; };
    void scan();                    // windows, taskbar, typing
    void slow();                    // battery, network, CPU, theme
    void rhythm();
    // the Windows half (Senses_win.cpp), or a stand-in so the behaviour can be tried on Linux (Senses_stub.cpp)
    Seen look();
    void readPower(int &battery, bool &charging);
    int readCpu();
    bool readDark();
    double idleSeconds();
    void start();
    void finish();
    template <class T> T pick(const char *key, T real) const { const auto v = m_fake.value(key); return v.isValid() ? v.value<T>() : real; }

    QString m_file;
    QWindow *m_win = nullptr;
    QVariantMap m_fake;
    int m_battery = 100, m_cpu = 0;
    bool m_charging = true, m_music = false, m_online = true, m_fullscreen = false, m_locked = false, m_dark = true, m_moving = false;
    QString m_app, m_title, m_focusId;
    QVariantList m_wins;
    double m_typing = 0, m_still = 0, m_floorY = 0, m_homeX = 0;
    qint64 m_beat = 0, m_pulse = 0;
    QPointF m_cursor, m_lastCursor;
    QTimer m_scan, m_slow, m_soon;
    std::atomic<bool> m_playing{false}, m_stop{false};
    std::thread m_media;
    quint64 m_cpuIdle = 0, m_cpuAll = 0;
    QList<void *> m_hooks;
};
