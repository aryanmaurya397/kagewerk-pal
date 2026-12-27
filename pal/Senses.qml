import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.UPower
import Quickshell.Services.Mpris

// Everything she notices. Only reads; nothing leaves this computer.
Item {
    id: s
    property bool active: true
    readonly property string home: Quickshell.env("HOME")
    property var fake: ({})                        // test overrides
    readonly property var dev: UPower.displayDevice
    readonly property int battery: fake.battery ?? (dev && dev.isLaptopBattery ? Math.round(dev.percentage * 100) : 100)
    readonly property bool charging: fake.charging ?? !UPower.onBattery
    readonly property bool music: fake.music ?? Mpris.players.values.some(p => p.isPlaying)
    property int cpu: 0
    property bool online: true
    property bool recording: false
    property string app: ""                        // class of the focused window
    property string title: ""
    property string focusId: ""
    property bool fullscreen: false
    property var wins: []                          // visible window rects on this workspace
    property var notifs: []                        // {id, app, title}
    signal scanned
    signal arrived(var n)
    signal devEvent(var e)                         // from pal-dev, through the same socket
    property var repos: []
    Process { id: gitP; command: [s.home + "/.local/bin/pal-dev", "git-json"]; stdout: StdioCollector { onStreamFinished: { try { s.repos = JSON.parse(this.text) } catch (e) {} } } }
    Timer { interval: 1200000; repeat: true; running: s.active; triggeredOnStart: true; onTriggered: gitP.running = true }
    property var last: [0, 0]
    readonly property bool hot: (fake.cpu ?? cpu) > 88
    readonly property bool offline: !(fake.online ?? online)

    Process {
        id: slow
        command: ["bash", "-c", "head -1 /proc/stat; ip route show default | head -1 | cut -c1-7"]
        stdout: StdioCollector { onStreamFinished: {
            const l = this.text.split("\n"), v = l[0].split(/\s+/).slice(1, 9).map(Number), all = v.reduce((a, b) => a + b, 0), idle = v[3] + v[4]
            if (s.last[0]) s.cpu = 100 * (1 - (idle - s.last[1]) / Math.max(1, all - s.last[0]))
            s.last = [all, idle]; s.online = (l[1] || "") !== ""
        } }
    }
    Timer { interval: 15000; repeat: true; running: s.active; triggeredOnStart: true; onTriggered: slow.running = true }
    Process {
        id: scan
        command: ["hyprctl", "--batch", "-j", "cursorpos ; locked ; activeworkspace ; clients"]
        stdout: StdioCollector { onStreamFinished: {
            try {
                let t = this.text; const cut = () => { const i = t.indexOf("}") + 1, o = JSON.parse(t.slice(0, i)); t = t.slice(i); return o }
                const cp = cut(); const lk = cut().locked === true; s.locked = s.fake.locked ?? lk; s.rhythm(cp)
                const i = t.indexOf("}"), ws = JSON.parse(t.slice(0, i + 1)), cl = JSON.parse(t.slice(t.indexOf("[", i)))
                s.fullscreen = ws.hasfullscreen
                const v = cl.filter(c => (c.workspace.id === ws.id || c.pinned) && c.mapped && !c.hidden)
                s.wins = s.fake.wins ?? v.map(c => ({ id: c.address, x: c.at[0], y: c.at[1], w: c.size[0], h: c.size[1], fl: c.floating }))
                const f = v.find(c => c.focusHistoryID === 0); s.title = f ? f.title : ""; s.focusId = f ? f.address : ""; s.app = f ? f.class.toLowerCase() : ""
                s.scanned()
            } catch (e) { console.warn("scan", e) }
        } }
    }
    // ---------- are you typing? No keys are read: only "active, but the pointer is not moving" ----------
    property real typing: 0                        // seconds of steady typing
    property var beat: ({ x: 0, y: 0, at: 0, still: 0 })
    IdleMonitor { id: idle; timeout: 2; respectInhibitors: false }
    function rhythm(c) {
        const n = Date.now(), dt = Math.min(3.5, (n - beat.at) / 1000), same = c.x === beat.x && c.y === beat.y
        const still = idle.isIdle ? beat.still + dt : 0
        if (fake.typing !== undefined) typing = fake.typing
        else if (idle.isIdle) { if (still > 7) typing = 0 }
        else typing = same ? typing + dt : Math.max(0, typing - 3 * dt)
        beat = { x: c.x, y: c.y, at: n, still: still }
    }
    // ---------- back again: unlocked, or woken from sleep ----------
    property bool locked: false
    signal back
    onLockedChanged: if (!locked) back()
    property real pulse: Date.now()
    Timer { interval: 5000; repeat: true; running: true; onTriggered: { const n = Date.now(), slept = n - s.pulse > 30000; s.pulse = n; if (slept) { s.rescan(); awake.restart() } } }
    Timer { id: awake; interval: 1500; onTriggered: if (!s.locked) s.back() }      // locked: wait for the unlock instead
    function rescan() { scan.running = true }
    Timer { id: soon; interval: 70; onTriggered: s.rescan() }
    Connections { target: Hyprland; function onRawEvent(e) {
        if (e.name === "screencast") s.recording = e.data[0] === "1"
        else if (/window|workspace|fullscreen|floating/.test(e.name)) soon.restart()
    } }
    property bool perched: false                   // mouse moves send no event: poll while it matters
    Timer { interval: s.perched ? 300 : 3000; repeat: true; running: s.active; triggeredOnStart: true; onTriggered: s.rescan() }

    // Minima's Notifs.qml writes one JSON line per notification
    SocketServer {
        id: palSock
        active: up
        property bool up: true        // a live reload removes the old socket file: open it again once settled
        property Timer heal: Timer { interval: 1500; running: true; onTriggered: { palSock.up = false; palSock.up = true } }
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/minima-pal.sock"
        handler: Socket { parser: SplitParser { onRead: line => {
            try {
                const n = JSON.parse(line)
                if (n.dev !== undefined) { s.devEvent(n); return }
                if (n.gone !== undefined) { s.notifs = s.notifs.filter(x => x.id !== n.gone); return }
                s.notifs = s.notifs.filter(x => x.id !== n.id).concat([n]).slice(-20); s.arrived(n)
            } catch (e) { console.warn("notif", e) }
        } } }
    }
    function openLast() { const n = notifs[notifs.length - 1]; if (n) { notifs = notifs.filter(x => x !== n); ipc(["notifs", "open", String(n.id)]) } }
    function dismissLast() { const n = notifs[notifs.length - 1]; if (n) { notifs = notifs.filter(x => x !== n); ipc(["notifs", "dismiss", String(n.id)]) } }
    function ipc(a) { Quickshell.execDetached(["qs", "-c", "minima", "ipc", "call"].concat(a)) }

    // ---------- Minima colours ----------
    property var st: ({})
    property var col: null
    readonly property int hour: clk.hours
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property bool dark: st.darkMode === true || (st.nightDark === true && (hour >= 19 || hour < 7))
    readonly property var pal: col && st.wallMode === "image" && st.imageColors ? col[dark ? "dark" : "light"] : null
    readonly property color bg: pal ? pal.surface_container_low : dark ? "#13203b" : "#f3f3e6"
    readonly property color ink: pal ? pal.on_surface : dark ? "#f3f3e6" : "#13203b"
    readonly property color accent: pal ? pal.primary : "#ff5a14"
    FileView { path: s.home + "/.config/minima/state.json"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: { try { s.st = JSON.parse(text()) } catch (e) {} } }
    FileView { path: s.home + "/.cache/minima/colors.json"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: { try { s.col = JSON.parse(text()) } catch (e) {} } }
}
