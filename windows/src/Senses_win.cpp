#include "Senses.h"
#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>
#include <QSettings>
#include <QWindow>

#include <windows.h>
#include <dwmapi.h>
#include <shellapi.h>
#include <shobjidl.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Media.Control.h>

static Senses *g_senses = nullptr;
static const auto kRun = QStringLiteral("HKEY_CURRENT_USER\\Software\\Microsoft\\Windows\\CurrentVersion\\Run");

static void CALLBACK onEvent(HWINEVENTHOOK, DWORD event, HWND hwnd, LONG object, LONG, DWORD, DWORD)
{
    if (!g_senses || !hwnd || object != OBJID_WINDOW) return;
    if (event == EVENT_SYSTEM_MOVESIZESTART) g_senses->windowMoving(true);
    else if (event == EVENT_SYSTEM_MOVESIZEEND) g_senses->windowMoving(false);
    else g_senses->rescan();
}

void Senses::start()
{
    g_senses = this;
    for (auto [a, b] : {std::pair<DWORD, DWORD>{EVENT_SYSTEM_FOREGROUND, EVENT_SYSTEM_FOREGROUND},
                        {EVENT_SYSTEM_MOVESIZESTART, EVENT_SYSTEM_MOVESIZEEND},
                        {EVENT_SYSTEM_MINIMIZESTART, EVENT_SYSTEM_MINIMIZEEND}})
        if (auto h = SetWinEventHook(a, b, nullptr, onEvent, 0, 0, WINEVENT_OUTOFCONTEXT | WINEVENT_SKIPOWNPROCESS)) m_hooks << h;

    // Is anything playing? Asked every 2 s on its own thread, because the media service can be slow to answer.
    m_media = std::thread([this] {
        using namespace winrt::Windows::Media::Control;
        try { winrt::init_apartment(); } catch (...) { return; }
        {
            GlobalSystemMediaTransportControlsSessionManager mgr{nullptr};
            while (!m_stop) {
                bool on = false;
                try {
                    if (!mgr) mgr = GlobalSystemMediaTransportControlsSessionManager::RequestAsync().get();
                    for (auto const &s : mgr.GetSessions())
                        if (auto i = s.GetPlaybackInfo(); i && i.PlaybackStatus() == GlobalSystemMediaTransportControlsSessionPlaybackStatus::Playing) on = true;
                } catch (...) { mgr = nullptr; }
                m_playing = on;
                for (int i = 0; i < 20 && !m_stop; i++) Sleep(100);
            }
        }
        winrt::uninit_apartment();
    });
}

void Senses::finish()
{
    for (void *h : m_hooks) UnhookWinEvent(static_cast<HWINEVENTHOOK>(h));
    g_senses = nullptr;
}

// the visible edge of a window, without its invisible resize border
static RECT edges(HWND h)
{
    RECT r{};
    if (FAILED(DwmGetWindowAttribute(h, DWMWA_EXTENDED_FRAME_BOUNDS, &r, sizeof r))) GetWindowRect(h, &r);
    return r;
}

static bool isShell(HWND h)
{
    wchar_t c[128]{};
    GetClassNameW(h, c, 127);
    const QString n = QString::fromWCharArray(c);
    return n == "Progman" || n == "WorkerW" || n == "Shell_TrayWnd" || n == "Shell_SecondaryTrayWnd" || n == "Windows.UI.Core.CoreWindow"
        || n == "XamlExplorerHostIslandWindow" || n == "NotifyIconOverflowWindow" || n == "TopLevelWindowForOverflowXamlIsland";
}

// a normal app window that you can see right now
static bool isApp(HWND h)
{
    if (!IsWindowVisible(h) || IsIconic(h) || isShell(h)) return false;
    DWORD pid = 0;
    GetWindowThreadProcessId(h, &pid);
    if (pid == GetCurrentProcessId()) return false;
    const LONG_PTR ex = GetWindowLongPtrW(h, GWL_EXSTYLE);
    if ((ex & WS_EX_TOOLWINDOW) || ((ex & WS_EX_TRANSPARENT) && (ex & WS_EX_LAYERED))) return false;
    DWORD cloaked = 0;      // on another virtual desktop, or a sleeping Store app
    DwmGetWindowAttribute(h, DWMWA_CLOAKED, &cloaked, sizeof cloaked);
    return !cloaked && GetWindowTextLengthW(h) > 0;
}

static QString exeName(HWND h)
{
    DWORD pid = 0;
    GetWindowThreadProcessId(h, &pid);
    HANDLE p = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
    if (!p) return {};
    wchar_t path[1024]; DWORD n = 1024;
    const bool ok = QueryFullProcessImageNameW(p, 0, path, &n);
    CloseHandle(p);
    if (!ok) return {};
    const QString e = QFileInfo(QString::fromWCharArray(path, n)).completeBaseName().toLower();
    // the names Lines.js already knows from Linux
    if (e == "windowsterminal" || e == "powershell" || e == "pwsh" || e == "cmd" || e == "conhost" || e == "wezterm-gui" || e == "alacritty") return "kitty";
    if (e == "explorer") return "dolphin";
    if (e == "devenv" || e == "cursor" || e == "sublime_text" || e == "notepad++") return "code";
    if (e.endsWith("64") && (e.startsWith("idea") || e.startsWith("pycharm") || e.startsWith("webstorm") || e.startsWith("clion") || e.startsWith("studio"))) return "jetbrains";
    return e;
}

Senses::Seen Senses::look()
{
    Seen s;
    const HWND me = reinterpret_cast<HWND>(m_win->winId());
    const double d = m_win->devicePixelRatio();
    RECT o{};
    GetWindowRect(me, &o);
    const HMONITOR mon = MonitorFromPoint({0, 0}, MONITOR_DEFAULTTOPRIMARY);
    MONITORINFO mi{sizeof mi};
    GetMonitorInfoW(mon, &mi);

    QList<HWND> all;
    EnumWindows([](HWND h, LPARAM p) -> BOOL { if (isApp(h)) reinterpret_cast<QList<HWND> *>(p)->append(h); return TRUE; }, reinterpret_cast<LPARAM>(&all));
    for (HWND h : all) {
        const RECT r = edges(h);
        RECT hit;
        if (r.right - r.left < 60 || r.bottom - r.top < 30 || !IntersectRect(&hit, &r, &mi.rcMonitor)) continue;
        s.wins << QVariantMap{{"id", QString::number(reinterpret_cast<quintptr>(h))}, {"x", (r.left - o.left) / d}, {"y", (r.top - o.top) / d},
                              {"w", (r.right - r.left) / d}, {"h", (r.bottom - r.top) / d}};
    }

    if (const HWND f = GetForegroundWindow(); f && isApp(f)) {
        wchar_t t[512];
        s.title = QString::fromWCharArray(t, GetWindowTextW(f, t, 512));
        s.app = exeName(f);
        s.focusId = QString::number(reinterpret_cast<quintptr>(f));
        RECT r{};
        GetWindowRect(f, &r);
        // a maximised window without a taskbar has the same size, so it must also have no title bar
        s.fullscreen = r.left <= mi.rcMonitor.left && r.top <= mi.rcMonitor.top && r.right >= mi.rcMonitor.right && r.bottom >= mi.rcMonitor.bottom
            && (GetWindowLongPtrW(f, GWL_STYLE) & WS_CAPTION) != WS_CAPTION;
    }
    QUERY_USER_NOTIFICATION_STATE q;
    if (SUCCEEDED(SHQueryUserNotificationState(&q)) && (q == QUNS_RUNNING_D3D_FULL_SCREEN || q == QUNS_PRESENTATION_MODE)) s.fullscreen = true;

    // her home: on the taskbar, just left of the clock area
    s.floorY = (mi.rcMonitor.bottom - o.top) / d;
    s.homeX = (mi.rcMonitor.right - o.left) / d - 60;
    const HWND bar = FindWindowW(L"Shell_TrayWnd", nullptr);
    APPBARDATA ab{sizeof ab};
    if (RECT b; bar && IsWindowVisible(bar) && !(SHAppBarMessage(ABM_GETSTATE, &ab) & ABS_AUTOHIDE) && GetWindowRect(bar, &b)
        && b.right - b.left > b.bottom - b.top && b.bottom >= mi.rcMonitor.bottom - 2 && b.top > mi.rcMonitor.top) {
        s.floorY = (b.top - o.top) / d;
        RECT t{};
        const HWND tray = FindWindowExW(bar, nullptr, L"TrayNotifyWnd", nullptr);
        if (tray && GetWindowRect(tray, &t) && t.left > b.left + (b.right - b.left) / 2) s.homeX = (t.left - o.left) / d - 34;
        else s.homeX = (b.right - o.left) / d - 300;
    }
    return s;
}

void Senses::readPower(int &battery, bool &charging)
{
    SYSTEM_POWER_STATUS p;
    if (!GetSystemPowerStatus(&p)) return;
    charging = p.ACLineStatus != 0;
    if (!(p.BatteryFlag & 128) && p.BatteryFlag != 255 && p.BatteryLifePercent <= 100) battery = p.BatteryLifePercent;
}

int Senses::readCpu()
{
    FILETIME i, k, u;
    if (!GetSystemTimes(&i, &k, &u)) return 0;
    auto n = [](FILETIME f) { return (quint64(f.dwHighDateTime) << 32) | f.dwLowDateTime; };
    const quint64 idle = n(i), all = n(k) + n(u);       // kernel time includes idle time
    const quint64 di = idle - m_cpuIdle, da = all - m_cpuAll;
    const bool first = m_cpuAll == 0;
    if (!first && da < 5000000) return m_cpu;           // asked again too soon to mean anything
    m_cpuIdle = idle; m_cpuAll = all;
    return first || da == 0 ? 0 : int(100 - 100 * di / da);
}

bool Senses::readDark()
{
    return QSettings("HKEY_CURRENT_USER\\Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize", QSettings::NativeFormat).value("AppsUseLightTheme", 1).toInt() == 0;
}

double Senses::idleSeconds()
{
    LASTINPUTINFO l{sizeof l};
    return GetLastInputInfo(&l) ? (GetTickCount() - l.dwTime) / 1000.0 : 0;
}

bool Senses::freshBoot() const { return GetTickCount64() < 10 * 60 * 1000; }

static QString runCommand() { return '"' + QDir::toNativeSeparators(QCoreApplication::applicationFilePath()) + '"'; }
bool Senses::autostart() const { return QSettings(kRun, QSettings::NativeFormat).value("KagewerkPal").toString() == runCommand(); }
void Senses::setAutostart(bool on)
{
    QSettings r(kRun, QSettings::NativeFormat);
    if (on) r.setValue("KagewerkPal", runCommand()); else r.remove("KagewerkPal");
    r.sync();
    emit autostartChanged();
}
