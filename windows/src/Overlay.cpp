#include "Overlay.h"
#include "Senses.h"
#include <QCursor>
#include <QGuiApplication>
#include <QQmlContext>
#include <QQuickItem>
#include <QScreen>

#ifdef Q_OS_WIN
#include <windows.h>
#include <wtsapi32.h>
#endif

Overlay::Overlay(Senses *senses) : m_senses(senses)
{
    setFlags(Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint | Qt::Tool | Qt::WindowDoesNotAcceptFocus | Qt::NoDropShadowWindowHint);
    // not Qt::WindowTransparentForInput: with it Qt throws her clicks away even while setSolid(true)
    setColor(Qt::transparent);
    setResizeMode(SizeRootObjectToView);
    setTitle("Kagewerk Pal");
    rootContext()->setContextProperty("sense", senses);
    connect(&m_follow, &QTimer::timeout, this, &Overlay::follow);
    connect(&m_raise, &QTimer::timeout, this, &Overlay::raiseAgain);
    connect(qApp, &QGuiApplication::primaryScreenChanged, this, &Overlay::fit);
}

Overlay::~Overlay()
{
    qApp->removeNativeEventFilter(this);
#ifdef Q_OS_WIN
    if (handle()) WTSUnRegisterSessionNotification(reinterpret_cast<HWND>(winId()));
#endif
}

void Overlay::fit()
{
    QScreen *s = QGuiApplication::primaryScreen();
    if (!s) return;
    setScreen(s);
    // one line short of the full screen, so Windows doesn't take her for a fullscreen game
    setGeometry(s->geometry().adjusted(0, 1, 0, 0));
    connect(s, &QScreen::geometryChanged, this, &Overlay::fit, Qt::UniqueConnection);
}

void Overlay::open()
{
    fit();
    create();
#ifdef Q_OS_WIN
    const HWND h = reinterpret_cast<HWND>(winId());
    SetPropW(h, L"NonRudeHWND", reinterpret_cast<HANDLE>(TRUE));
    WTSRegisterSessionNotification(h, NOTIFY_FOR_THIS_SESSION);
    qApp->installNativeEventFilter(this);
#endif
    m_senses->attach(this);
    setSource(QUrl("qrc:/pal/Main.qml"));
    if (!rootObject()) return;
    refresh();
    m_follow.start(30);
    m_raise.start(700);
}

void Overlay::refresh()
{
    const bool up = rootObject()->property("up").toBool();
    if (up == isVisible()) return;
    if (up) { setSolid(false); show(); setSolid(false); raiseAgain(); } else hide();
}

void Overlay::follow()
{
    refresh();
    const QPointF p = QPointF(QCursor::pos() - position());
    m_senses->setCursor(p);
    if (!isVisible()) return;
    QObject *r = rootObject();
    const bool holding = r->property("holding").toBool();
    const QString inside = r->property("menuRect").toRectF().contains(p) ? "menu" : holding || r->property("hitRect").toRectF().contains(p) ? "her" : "";
    r->setProperty("inside", inside);
    setSolid(!inside.isEmpty());
}

void Overlay::setSolid(bool on)
{
#ifdef Q_OS_WIN
    const HWND h = reinterpret_cast<HWND>(winId());
    const LONG_PTR ex = GetWindowLongPtrW(h, GWL_EXSTYLE);
    const LONG_PTR base = ex | WS_EX_LAYERED | WS_EX_NOACTIVATE;
    const LONG_PTR want = on ? base & ~LONG_PTR(WS_EX_TRANSPARENT) : base | WS_EX_TRANSPARENT;
    if (want != ex) SetWindowLongPtrW(h, GWL_EXSTYLE, want);
    if (!(ex & WS_EX_LAYERED)) SetLayeredWindowAttributes(h, 0, 255, LWA_ALPHA);    // a layered window stays invisible without this
#endif
    m_solid = on;
}

void Overlay::raiseAgain()
{
#ifdef Q_OS_WIN
    if (isVisible()) SetWindowPos(reinterpret_cast<HWND>(winId()), HWND_TOPMOST, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_NOOWNERZORDER | SWP_NOSENDCHANGING);
#endif
}

bool Overlay::nativeEventFilter(const QByteArray &, void *message, qintptr *)
{
#ifdef Q_OS_WIN
    const MSG *m = static_cast<MSG *>(message);
    if (m->message == WM_WTSSESSION_CHANGE) {
        if (m->wParam == WTS_SESSION_LOCK) m_senses->setLocked(true);
        else if (m->wParam == WTS_SESSION_UNLOCK) m_senses->setLocked(false);
    } else if (m->message == WM_POWERBROADCAST && m->wParam == PBT_APMRESUMEAUTOMATIC && m->hwnd == reinterpret_cast<HWND>(winId()))
        m_senses->woke();
#else
    Q_UNUSED(message)
#endif
    return false;
}
