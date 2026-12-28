#include "Senses.h"
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QNetworkInformation>
#include <QSaveFile>
#include <QtMath>

Senses::Senses(const QString &file, QObject *parent) : QObject(parent), m_file(file)
{
    m_soon.setSingleShot(true);
    connect(&m_soon, &QTimer::timeout, this, &Senses::scan);
    connect(&m_scan, &QTimer::timeout, this, &Senses::scan);
    connect(&m_slow, &QTimer::timeout, this, &Senses::slow);
    QNetworkInformation::loadDefaultBackend();
    if (auto *n = QNetworkInformation::instance())
        connect(n, &QNetworkInformation::reachabilityChanged, this, [this] { slow(); });
}

Senses::~Senses()
{
    m_stop = true;
    if (m_media.joinable()) m_media.join();
    finish();
}

void Senses::attach(QWindow *w)
{
    m_win = w;
    m_beat = m_pulse = QDateTime::currentMSecsSinceEpoch();
    start();
    slow();
    scan();
    m_scan.start(300);
    m_slow.start(5000);
}

void Senses::windowMoving(bool on)
{
    m_moving = on;
    m_scan.setInterval(on ? 60 : 300);
    m_soon.start(on ? 1 : 70);
}

void Senses::setLocked(bool on)
{
    if (m_locked == on) return;
    m_locked = on;
    emit lockedChanged();
    if (!on) emit back();
}

void Senses::woke()
{
    rescan();
    if (!m_locked) QTimer::singleShot(1500, this, [this] { if (!m_locked) emit back(); });
}

void Senses::scan()
{
    if (m_locked) { rhythm(); return; }
    Seen s = look();
    if (m_fake.contains("wins")) s.wins = m_fake.value("wins").toList();
    s.fullscreen = pick("fullscreen", s.fullscreen);
    s.floorY = pick("floorY", s.floorY);
    s.homeX = pick("homeX", s.homeX);
    s.app = pick("app", s.app);
    s.title = pick("title", s.title);
    if (!qFuzzyCompare(1 + s.floorY, 1 + m_floorY) || !qFuzzyCompare(1 + s.homeX, 1 + m_homeX)) { m_floorY = s.floorY; m_homeX = s.homeX; emit barChanged(); }
    if (s.fullscreen != m_fullscreen) { m_fullscreen = s.fullscreen; emit fullscreenChanged(); }
    if (s.wins != m_wins) { m_wins = s.wins; emit winsChanged(); }
    if (s.title != m_title || s.app != m_app || s.focusId != m_focusId) { m_title = s.title; m_app = s.app; m_focusId = s.focusId; emit titleChanged(); }
    rhythm();
    emit scanned();
}

// Are you typing? No keys are read: only "active, but the pointer is not moving".
void Senses::rhythm()
{
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    const double dt = qMin(3.5, (now - m_beat) / 1000.0), before = m_typing;
    if (dt < .25) return;
    if (now - m_pulse > 30000) woke();      // a long gap: the PC was asleep
    m_pulse = m_beat = now;
    const bool same = m_cursor == m_lastCursor, idle = idleSeconds() > 2;
    m_lastCursor = m_cursor;
    m_still = idle ? m_still + dt : 0;
    if (idle) { if (m_still > 7) m_typing = 0; }
    else m_typing = same ? m_typing + dt : qMax(0.0, m_typing - 3 * dt);
    m_typing = pick("typing", m_typing);
    if (m_typing != before) emit typingChanged();
}

void Senses::slow()
{
    int b = 100; bool c = true;
    readPower(b, c);
    b = pick("battery", b); c = pick("charging", c);
    if (c != m_charging) { m_charging = c; emit chargingChanged(); }
    if (b != m_battery) { m_battery = b; emit batteryChanged(); }
    const int cpu = pick("cpu", readCpu());
    if (cpu != m_cpu) { m_cpu = cpu; emit cpuChanged(); }
    bool on = true;
    if (auto *n = QNetworkInformation::instance()) on = n->reachability() != QNetworkInformation::Reachability::Disconnected;
    on = pick("online", on);
    if (on != m_online) { m_online = on; emit onlineChanged(); }
    const bool music = pick("music", m_playing.load());
    if (music != m_music) { m_music = music; emit musicChanged(); }
    const bool dark = pick("dark", readDark());
    if (dark != m_dark) { m_dark = dark; emit themeChanged(); }
}

QString Senses::load() const
{
    QFile f(m_file);
    return f.open(QIODevice::ReadOnly) ? QString::fromUtf8(f.readAll()) : QString();
}

void Senses::store(const QString &json) const
{
    QDir().mkpath(QFileInfo(m_file).path());
    QSaveFile f(m_file);
    if (f.open(QIODevice::WriteOnly)) { f.write(json.toUtf8()); f.commit(); }
}
