import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "Moves.js" as M
import "Lines.js" as T
import "Looks.js" as K

// MINIMA PAL v2. One rule above all: she never covers a window.
//   free desktop -> full size on the floor · free space above a window -> sits on its edge · otherwise -> tiny, inside the side bar
// left: poke / open message · double: notification panel · triple: search box · drag: throw · right: menu / dismiss message
ShellRoot {
    id: root
    Senses { id: sense; active: pal.shown; perched: pal.where === "desk" && pal.perch !== ""; onScanned: pal.place(); onArrived: n => pal.message(n); onDevEvent: e => pal.dev(e) }
    Command { id: cmd; sense: sense; brain: pal }

    // window seat: a slim empty strip above tiled windows so she can sit on them without covering anything
    PanelWindow {
        screen: Quickshell.screens[0]
        visible: pal.shown && pal.mem.seat === true && pal.memReady
        anchors { left: true; right: true; top: true }
        implicitHeight: 1; exclusiveZone: 36; color: "transparent"; mask: Region {}
        WlrLayershell.layer: WlrLayer.Bottom; WlrLayershell.namespace: "minima-pal-seat"
    }

    PanelWindow {
        id: win
        screen: Quickshell.screens[0]
        readonly property real sw: screen.width
        readonly property real sh: screen.height
        // only as wide as needed: a thin strip in bar mode keeps the GPU idle
        property bool wide: pal.where === "desk" || pal.flying
        anchors { left: true; top: true; bottom: true; right: win.wide }
        implicitWidth: 260
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: sense.fake.hidden ? WlrLayer.Background : WlrLayer.Overlay
        WlrLayershell.namespace: "minima-pal"
        color: "transparent"
        visible: pal.shown && !sense.fullscreen
        mask: Region { item: hit; Region { item: menu.visible ? menu : null } }

        Item {
            id: pal
            anchors.fill: parent
            property bool shown: true
            // ---------- memory ----------
            property var mem: ({ love: 20, energy: 80, size: 1, quiet: true, notif: true, day: "", seat: true, talk: true })
            property bool memReady: false
            function remember(o) { mem = Object.assign({}, mem, o); saver.restart() }
            Timer { id: saver; interval: 1500; onTriggered: if (pal.memReady) store.setText(JSON.stringify(pal.mem, null, 1)) }
            FileView {
                id: store; path: sense.home + "/.config/minima/pal.json"; printErrors: false
                onLoaded: { try { pal.mem = Object.assign({}, pal.mem, JSON.parse(text())) } catch (e) {} pal.memReady = true; pal.hello() }
                onLoadFailed: { pal.memReady = true; pal.hello() }
            }
            function hello() {
                if (mem.look === undefined) remember({ look: Math.floor(Math.random() * 90000) })
                boot.reload(); const id = boot.text().trim(); if (id && mem.boot !== id) { remember({ boot: id }); wardrobe.restart() }     // laptop was switched on
                const d = new Date().toDateString(); if (mem.day === d) return
                remember({ day: d, energy: 90 }); play("wave"); say(T.line(sense.hour < 5 ? "late" : sense.hour < 12 ? "morning" : "poke"))
            }

            FileView { id: boot; path: "/proc/sys/kernel/random/boot_id"; blockLoading: true; printErrors: false }

            // ---------- wardrobe: new hair and clothes after every unlock, sleep or start, shown off on a little catwalk ----------
            readonly property int lookN: mem.look || 0
            property real dressed: 0
            Connections { target: sense; function onBack() { if (Date.now() - pal.dressed > 15000) wardrobe.restart() } }
            Timer { id: wardrobe; interval: 1100; onTriggered: {
                if (!pal.shown || sense.locked) return
                if (pal.flying || pal.falling || pal.dragging || pal.act !== "" || menu.visible || cmd.open) { restart(); return }
                pal.dressUp()
            } }
            function newLook() {
                const a = K.look(lookN); let n = lookN, b = a
                for (let i = 0; i < 60 && (b.hair === a.hair || b.fit === a.fit || b.c[0] === a.c[0] || b.hc === a.hc); i++) { n = Math.floor(Math.random() * 90000); b = K.look(n) }
                remember({ look: n })
            }
            function dressUp() {
                dressed = Date.now()
                if (sense.recording || phase !== "" || sense.fullscreen) { newLook(); return }      // busy: change quietly
                doing("show", "poof"); where = "desk"; perch = ""; mini = false; dir = 1; k = .5; px = win.sw / 2; py = win.sh - 14; catwalk.restart()
            }
            SequentialAnimation { id: catwalk
                PauseAnimation { duration: 480 }
                ScriptAction { script: pal.newLook() }
                PauseAnimation { duration: 480 }
                ScriptAction { script: { girl.move = "showoff"; pal.say(T.line("look") + " (" + K.title(girl.look) + ")") } }
                PauseAnimation { duration: 5200 }
                ScriptAction { script: { girl.move = "curtsy" } }
                PauseAnimation { duration: 1500 }
                ScriptAction { script: { pal.act = ""; pal.k = pal.kDesk; pal.rest(); sense.rescan() } }
            }

            // ---------- place ----------
            property string where: "bar"          // bar | desk
            property string perch: ""             // window address, "" = floor / bar
            property real px: 21
            property real py: barY
            property int dir: 1
            property bool flying: false
            property bool falling: false
            property bool dragging: false
            property real vx: 0
            property real vy: 0
            readonly property real barY: win.sh - 384     // just above the day text in the side bar; even the longest date (WEDNESDAY 30 MAY) ends 376 up
            readonly property real kBar: 0.205
            readonly property real kDesk: 0.30 * mem.size
            property real k: kBar
            readonly property real kSeat: 0.155
            property bool mini: false             // sitting small on a tiled window
            readonly property real half: 105 * kDesk
            onKDeskChanged: if (where === "desk" && !flying && !mini) k = kDesk

            // free stretches of floor and window edges where her whole body covers nothing
            function spots(small) {
                const tall = small ? 278 * kSeat : 440 * kDesk, half = 105 * (small ? kSeat : kDesk)
                const out = [], W = sense.wins, add = (id, y, a, b) => {
                    let seg = [[a, b]]
                    for (const c of W) if (c.id !== id && c.y < y && c.y + c.h > y - tall)
                        seg = seg.reduce((r, s) => { const l = c.x - half - 2, h = c.x + c.w + half + 2; if (s[0] < l) r.push([s[0], Math.min(s[1], l)]); if (s[1] > h) r.push([Math.max(s[0], h), s[1]]); return r }, [])
                    for (const s of seg) if (s[1] - s[0] > 12) out.push({ id: id, y: y, a: s[0], b: s[1], small: small === true })
                }
                if (!small) add("", win.sh - 3, 42 + half, win.sw - half)
                for (const c of W) if (c.y - tall > 0) add(c.id, c.y, Math.max(42 + half, c.x + half * .6), Math.min(win.sw - half, c.x + c.w - half * .6))
                return out
            }
            function here(l) { return l.find(s => s.id === perch && Math.abs(s.y - py) < 2 && px >= s.a - 3 && px <= s.b + 3) }
            property var was: null
            function place() {
                if (!shown || flying || falling || dragging || act !== "" || menu.visible) return
                const l = spots()
                if (where === "bar") {
                    // come out only when the floor is really open, or a window has a free edge
                    let good = l.filter(s => s.id !== "" ? s.b - s.a > 30 : s.b - s.a > 200)
                    if (!good.length && mem.seat) good = spots(true).filter(s => s.b - s.a > 60)
                    if (good.length && settled.running === false) { if (calm) calm = false; else { const s = pick(good); fly("desk", s, s.a + Math.random() * (s.b - s.a)) } }
                    else calm = true
                    return
                }
                const w = sense.wins.find(c => c.id === perch)
                if (perch !== "" && yanked(w)) { tumble(perch); return }
                if (perch !== "" && w) {            // ride along with a moving window
                    if (was && was.id === perch) { px += w.x - was.x }
                    py = w.y; was = w
                }
                if (mini && l.some(s => s.b - s.a > 200)) mini = false          // real space again: be full size
                else if (mini && mem.seat && here(spots(true))) return
                else if (!mini && here(l)) return
                stopWalk()
                if (perch !== "" && !w && l.some(s => s.id === "" && px >= s.a && px <= s.b)) { perch = ""; vx = 0; vy = 0; mini = false; start("tumble", 9); falling = true; if (mem.talk) say(T.line("drop")); return }
                const near = (l.length ? l : mem.seat ? spots(true) : []).sort((x, y) => dist(x) - dist(y))[0]
                if (near) fly("desk", near, Math.max(near.a, Math.min(near.b, px))); else home()
            }

            // ---------- revenge: drag her window -> tumble, finger, climb the bar, sit back down on that window ----------
            property string act: ""               // "" | fall | flip | run | climb | hop
            property string prey: ""              // the window that was dragged
            property string after: ""             // what follows the finger: rest | climb
            property real pace: 0
            property real climb0: 0
            Socket {   // tells Minima's bar where her hands and feet are, so its buttons can react
                id: rungs
                path: Quickshell.env("XDG_RUNTIME_DIR") + "/minima-bar.sock"
                connected: pal.act === "run" || pal.act === "climb"
                function tell(hand, feet) { if (connected) { write(Math.round(hand) + " " + Math.round(feet) + "\n"); flush() } }
            }
            property var grip: null
            readonly property bool polite: sense.recording || phase === "focus"      // not on a screen share, not while you focus
            // a drag moves the window but keeps its size (or floats it); a re-tile resizes it
            function yanked(w) {
                if (!w) return false
                if (!grip || grip.id !== w.id) { grip = w; return false }
                if (Math.hypot(w.x - grip.x, w.y - grip.y) < 24) return false
                const drag = w.fl || (Math.abs(w.w - grip.w) < 3 && Math.abs(w.h - grip.h) < 3)
                grip = w; return drag && !polite
            }
            function doing(a, m) { stopWalk(); act = a; busyWith = "act"; girl.move = m }
            function tumble(id) { doing("fall", "tumble"); grip = null; prey = id; perch = ""; mini = false; vx = -70 * dir; vy = -160; falling = true }
            function flip(next) { after = next; doing("flip", "flip"); if (mem.talk) say(T.line("fu")); flipT.restart() }
            Timer { id: flipT; interval: 2800; onTriggered: {
                if (pal.after === "rest") { pal.act = ""; pal.rest(); sense.rescan(); return }
                pal.doing("run", "run"); pal.dir = -1; pal.pace = Math.max(170, (pal.px - 21) / 3.5)
            } }
            function summit() {
                if (prey === "") { act = ""; where = "bar"; px = 21; py = barY; k = kBar; settled.restart(); calm = true; rest(); return }
                const W = sense.wins, w = W.find(c => c.id === prey) || W.find(c => c.id === sense.focusId) || W[0]
                if (!w) { act = ""; prey = ""; home(); return }
                act = "hop"; fly("desk", { id: w.id, y: Math.max(w.y, 47), small: true }, w.x + Math.min(w.w / 2, 90 + Math.random() * 160))
            }
            property bool calm: true
            Timer { id: settled; interval: 2500 }
            function dist(s) { return Math.abs(s.y - py) + Math.max(0, s.a - px, px - s.b) }
            function home() { settled.restart(); calm = true; fly("bar", { id: "", y: barY }, 21) }
            function fly(to, s, x) {
                stopWalk(); fx = px; fy = py; fk = k; tx = x; ty = s.y; tk = to === "bar" ? kBar : s.small ? kSeat : kDesk; mini = to !== "bar" && s.small === true; arc = mini ? 12 : 60; toWhere = to; toId = s.id
                dir = x >= px ? 1 : -1; flying = true; q = 0
                start(to === "bar" ? "hop" : where === "bar" ? pick(["balloon", "parachute", "hop"]) : "hop", 9); hopAnim.duration = where === to ? 650 : 900; hopAnim.restart()
            }
            property real arc: 60
            property real fx; property real fy; property real fk; property real tx; property real ty; property real tk; property string toWhere; property string toId
            property real q: 0
            onQChanged: if (flying) { px = fx + (tx - fx) * q; py = fy + (ty - fy) * q - Math.sin(q * Math.PI) * arc; k = fk + (tk - fk) * q }
            NumberAnimation { id: hopAnim; target: pal; property: "q"; from: 0; to: 1; easing.type: Easing.InOutQuad
                onFinished: { pal.px = pal.tx; pal.py = pal.ty; pal.k = pal.tk; pal.where = pal.toWhere; pal.perch = pal.toId; pal.was = sense.wins.find(c => c.id === pal.toId) || null; pal.flying = false; if (pal.act === "hop") { pal.act = ""; pal.prey = "" } pal.grip = null; pal.rest(); sense.rescan() } }

            // ---------- moves ----------
            function pick(l) { return l[Math.floor(Math.random() * l.length)] }
            property string busyWith: ""
            function start(m, secs) { girl.move = m; busyWith = m; done.interval = 1000 * secs; done.restart() }
            function play(m) {
                const v = M.moves[m]; if (!v) return "unknown"
                if (flying || falling || dragging || act !== "") return "busy"
                stopWalk()
                if (v.v && where === "desk" && !mini) { walkSome(m); return "ok" }
                if (v.wide && (where === "bar" || mini)) m = "bedtime"
                if (v.st && mini) m = pick(["kickfeet", "tongue", "clap"])
                start(m, v.d || 4); return "ok"
            }
            Timer { id: done; onTriggered: { pal.busyWith = ""; if (!pal.flying && !pal.falling && !pal.dragging && pal.act === "") pal.rest() } }
            // what she does when nothing special is happening
            readonly property string base: cmd.open ? "search" : phase === "rest" ? (where === "desk" && !mini ? "sleep" : "bedtime")
                : phase === "focus" ? "type"
                : napping ? "nap" : sense.typing > 15 ? job
                : sense.notifs.length && mem.notif ? "envelope"
                : sense.recording ? "director"
                : sense.battery < 15 && !sense.charging ? "hungry"
                : sense.offline ? "umbrella"
                : sense.hot ? "sweat"
                : sense.music ? tune
                : sense.hour < 5 ? "bedtime"
                : perch !== "" ? "sit" : "breathe"
            property string tune: "nod"
            property string job: "type"           // she works while you type, then dozes off
            readonly property bool napping: sense.typing > 150
            onNappingChanged: { if (phase !== "" || cmd.open || act !== "") return; if (napping) { play("yawn"); if (mem.talk) say(T.line("nap")) } else { play("startle"); if (mem.talk) say(T.line("woke")) } }
            // the v7 moves by mood
            readonly property var deck: { const o = { food: [], naughty: [], work: [], other: [] }; for (const m in M.moves) { const v = M.moves[m]; if (v.g === 8 && !/^(poof|showoff|startle|nap)$/.test(m)) (v.food ? o.food : v.naughty ? o.naughty : v.work ? o.work : o.other).push(m) } return o }
            function treat() {
                const r = Math.random(), kind = r < (perch !== "" ? .36 : .22) ? "food" : r < .62 ? "naughty" : r < .74 ? "work" : "other"
                play(pick(deck[kind])); if (mem.talk && Math.random() < .3 && (kind === "food" || kind === "naughty")) say(T.line(kind))
            }
            // she searches along on her own laptop
            function searching() { menu.visible = false; bubbleOff.stop(); girl.sitDown(); if (!flying && !falling && !dragging && act === "") { stopWalk(); rest() } }
            function key(ch, lost) { if (busyWith !== "" && act === "" && !flying && !falling) { stopWalk(); rest() } girl.key(ch, lost) }
            function enter() { girl.enter() }
            function openNotifs() { mark = ""; const n = sense.notifs.length; play("mail"); if (mem.talk) say(T.line(n ? "mail" : "nomail")); sense.ipc(["notifs", "toggle"]) }
            function tapped(n) { if (n === 1) poke(); else if (n === 2) openNotifs(); else cmd.open = !cmd.open }
            onBaseChanged: if (busyWith === "" && goal < 0 && !flying && !falling && !dragging) girl.move = base
            function rest() { busyWith = ""; girl.move = base }
            property real goal: -1
            property real speed: 0
            function stopWalk() { goal = -1; done.stop(); busyWith = "" }
            function walkSome(m) {
                const s = here(spots()); if (!s || s.b - s.a < 40) return
                goal = m === "chase" && cur.x >= 0 ? Math.max(s.a, Math.min(s.b, cur.x)) : s.a + Math.random() * (s.b - s.a)
                const v = M.moves[m].v; speed = Math.abs(v) * mem.size; dir = (goal > px ? 1 : -1) * (v < 0 ? -1 : 1); girl.move = m; busyWith = m
            }
            property point cur: Qt.point(-1, 0)
            Timer {   // choices: rare and silent by default
                interval: pal.mem.quiet ? 11000 : 6000; repeat: true; running: pal.shown && win.visible
                onTriggered: {
                    if (pal.busyWith !== "" || pal.goal >= 0 || pal.flying || pal.falling || pal.dragging || pal.phase !== "" || menu.visible) return
                    pal.remember({ energy: Math.max(5, Math.min(100, pal.mem.energy + (pal.girlSleepy() ? 3 : -0.4))) })
                    if (pal.base === "nod" || pal.base === "danceA" || pal.base === "danceB" || pal.base === "floss" || pal.base === "griddy") { pal.tune = pal.pick(["nod", "danceA", "danceB", "nod", "floss", "griddy"]); return }
                    if (sense.typing > 15 && !pal.napping) { pal.job = pal.pick(["type", "type", "write", "clipboard", "coffee"]); return }
                    if (pal.base !== "breathe" && pal.base !== "sit") return
                    if (pal.mini && Math.random() < .3) {       // scoot along, usually to the window you use
                        const l = pal.spots(true), s = l.find(x => x.id === sense.focusId) || (l.length ? pal.pick(l) : null)
                        if (s) { pal.fly("desk", s, s.a + Math.random() * (s.b - s.a)); return }
                    }
                    if (Math.random() < .3 && pal.react(sense.wins.length > 5 ? "many" : sense.hour < 5 ? "late" : sense.wins.length === 0 ? "empty" : "idle")) return
                    const r = Math.random(), dev = /code|kitty|jetbrains|kate|antigravity/.test(sense.app)
                    if (r < .12) return
                    if (pal.mem.energy < 25 && r < .7) { pal.start(pal.where === "desk" && !pal.mini ? "sleep" : "bedtime", 40); return }
                    if (dev && r < .2) { pal.play("type"); return }
                    if (pal.where === "desk" && !pal.mini && r < .62) { pal.play(pal.pick(["walk", "walk", "skip", "sneak", "suitcase", "run", "moonwalk"].concat(pal.mem.quiet ? [] : ["chase"]))); return }
                    if (pal.where === "desk" && !pal.mini && r < .7) { const l = pal.spots().filter(s => s.id !== pal.perch); if (l.length) { const s = pal.pick(l); pal.fly("desk", s, s.a + Math.random() * (s.b - s.a)); return } }
                    if (Math.random() < .8) { pal.treat(); return }
                    pal.play(pal.pick(["look", "stretch", "yawn", "hairflick", "foottap", "tea", "read", "blink", "sweep", "snack", "think", "shy", "npc", "mewing", "aura", "sixseven", "slay", "delulu", "dab"].concat(pal.mem.quiet ? [] : ["spin", "peek", "push", "hang", "lie", "proud", "slide"]))) 
                }
            }
            function girlSleepy() { return girl.move === "sleep" || girl.move === "bedtime" }
            Connections { target: sense
                function onChargingChanged() { if (sense.charging) pal.react("charge", true) }
                function onBatteryChanged() { if (sense.battery < 15 && !sense.charging && sense.battery % 5 === 4) pal.react("low", true) }
                function onOfflineChanged() { pal.react(sense.offline ? "offline" : "online", true) }
                function onHotChanged() { if (sense.hot) pal.react("hot") }
                function onMusicChanged() { if (sense.music) pal.react("music") }
                function onRecordingChanged() { if (sense.recording) pal.react("record") }
                function onTitleChanged() { topicT.restart() }
                function onWinsChanged() { const n = sense.wins.length; if (n < pal.winCount && Math.random() < .3) pal.react("closed"); pal.winCount = n }
            }
            property int winCount: 0
            property string topic: ""
            Timer { id: topicT; interval: 2500; onTriggered: { const t = T.topic(sense.app, sense.title); if (t !== pal.topic) { pal.topic = t; if (t) pal.react(t) } } }
            // one reaction = a move + a line. Unasked ones are rationed so she never nags.
            property real lastTalk: 0
            function react(k, now) {
                const n = Date.now()
                if (!now && (n - lastTalk < (mem.quiet ? 75000 : 25000) || phase === "focus" || phase === "rest" || sense.notifs.length)) return false
                lastTalk = n; const m = T.face[k]; if (m && phase === "") play(m)
                if (mem.talk) say(T.line(k)); return true
            }
            property real since: Date.now()
            Timer { interval: 60000; repeat: true; running: pal.shown; onTriggered: if (Date.now() - pal.since > 7200000) { pal.since = Date.now(); pal.react("long", true) }
            }
            Timer { interval: 45 * 60000; repeat: true; running: pal.shown; onTriggered: { pal.react("water", true) } }

            // ---------- clock: 24 fps moving, ~10 fps resting ----------
            Timer {
                readonly property bool fast: !girl.mv.slow || girl.t < .3
                interval: pal.flying || pal.falling || pal.goal >= 0 || pal.act === "run" || pal.act === "climb" ? 33 : fast ? 42 : 100
                repeat: true; running: win.visible
                property real last: 0
                onTriggered: {
                    const n = Date.now(), dt = Math.min(.15, (n - last) / 1000); last = n; girl.t += dt
                    if (pal.goal >= 0) {
                        const d = pal.speed * dt, left = pal.goal - pal.px
                        if (Math.abs(left) <= d) { pal.px = pal.goal; pal.goal = -1; pal.rest() } else pal.px += Math.sign(left) * d
                    } else if (pal.act === "run") {
                        pal.px = Math.max(21, pal.px - pal.pace * dt); if (pal.px < 90) pal.k += (pal.kBar - pal.k) * Math.min(1, dt * 9)
                        if (pal.px <= 21) { pal.k = pal.kBar; pal.climb0 = pal.py; pal.doing("climb", "climb") }
                    } else if (pal.act === "climb") {
                        const top = pal.prey === "" ? pal.barY : 92
                        pal.py = Math.max(top, pal.climb0 - M.rise(girl.t) * pal.k)
                        if (pal.py <= top) { rungs.tell(-1, -1); pal.summit() } else rungs.tell(pal.py - 325 * pal.k, pal.py)
                    } else if (pal.falling) {
                        pal.k += (pal.kDesk - pal.k) * Math.min(1, dt * 5)      // big enough on the floor for the finger to read
                        pal.vy = Math.min(1500, pal.vy + 1400 * dt); const old = pal.py; pal.py += pal.vy * dt; pal.px = Math.max(42 + pal.half, Math.min(win.sw - pal.half, pal.px + pal.vx * dt))
                        if (pal.py > old && pal.act !== "fall") for (const s of pal.spots()) if (old <= s.y + 1 && pal.py >= s.y && pal.px >= s.a && pal.px <= s.b) { pal.landed(s); return }
                        if (pal.py > win.sh - 3) {     // no free ground here: finger, then climb back up the bar
                            pal.falling = false; pal.vx = pal.vy = 0; pal.py = win.sh - 3; pal.perch = ""; pal.k = pal.kDesk; pal.mini = false
                            if (pal.polite) { pal.act = ""; pal.prey = ""; pal.home() } else pal.flip("climb")
                        }
                    }
                }
            }
            function landed(s) {
                falling = false; vx = vy = 0; py = s.y; perch = s.id; was = sense.wins.find(c => c.id === s.id) || null
                k = kDesk; mini = false; grip = null; prey = ""; if (polite) rest(); else flip("rest")
            }

            // ---------- developer events ----------
            property string mark: ""               // result badge until you click or 60 s pass
            Timer { id: markOff; interval: 60000; onTriggered: pal.mark = "" }
            function dev(e) {
                if (sense.recording || sense.st.dnd === true || e.dev !== "cmd") return
                const k = e.rc === 0 ? "pass" : "flop"; mark = e.rc === 0 ? "✓" : "✗"; markOff.restart(); lastTalk = Date.now()
                if (phase !== "rest") play(T.face[k])
                say(e.name + (e.rc === 0 ? " passed" : " failed") + (mem.talk ? " · " + T.line(k) : ""))
            }
            Timer { interval: 5400000; repeat: true; running: pal.shown; onTriggered: pal.nudge() }
            function nudge() {
                const r = sense.repos.filter(r => r.dirty >= 15).sort((a, b) => b.dirty - a.dirty)[0]
                if (r && react("dirty")) say(r.name + ": " + r.dirty + " files. " + (mem.talk ? T.line("dirty") : "Commit?"))
            }

            // ---------- messages ----------
            readonly property bool hush: sense.recording || phase === "focus" || sense.st.dnd === true
            function message(n) {
                if (!mem.notif || hush) return
                if (!flying && !falling && !dragging && act === "" && phase === "") { stopWalk(); if (/call/i.test(n.title)) play("phone"); else girl.move = base }
                say(n.app + ": " + n.title)
            }
            // speech only where it covers no window; in the bar the badge does the talking
            function say(t) { bubble.text = t; bubbleOff.restart() }
            Timer { id: bubbleOff; interval: 3600 }

            // ---------- focus timer ----------
            property string phase: ""             // "" | focus | rest | over
            property int total: 1
            property int remain: 0
            property real endAt: 0
            readonly property string clock: String(Math.floor(remain / 60)).padStart(2, "0") + ":" + String(remain % 60).padStart(2, "0")
            function begin(p, secs) { if (secs <= 0) return; ending.stop(); phase = p; total = remain = secs; endAt = Date.now() + secs * 1000; menu.visible = false; stopWalk(); if (!flying && !falling && act === "") rest(); if (p === "focus" && mem.talk) say(T.line("focus")) }
            function stopTimer() { ending.stop(); phase = ""; menu.visible = false; if (!flying && !falling && act === "") rest() }
            Timer {
                interval: 500; repeat: true; running: pal.phase === "focus" || pal.phase === "rest"
                onTriggered: {
                    pal.remain = Math.max(0, Math.ceil((pal.endAt - Date.now()) / 1000)); if (pal.remain > 0) return
                    if (pal.phase === "focus") {
                        const c = sense.notifs.length; Quickshell.execDetached(["notify-send", "-a", "Pal", "Focus done", c ? "Break time. " + c + " messages waited for you." : "Take a 5 minute break."])
                        pal.begin("rest", 300); if (pal.mem.talk) pal.say(T.line("over"))
                    } else { pal.phase = "over"; ending.restart() }
                }
            }
            SequentialAnimation { id: ending
                ScriptAction { script: { pal.play("rub"); pal.say("Oh, your break?") } }
                PauseAnimation { duration: 3000 }
                ScriptAction { script: { pal.play("laugh"); pal.say("I took it for you.") } }
                PauseAnimation { duration: 4500 }
                ScriptAction { script: pal.stopTimer() }
            }

            // ---------- drawing ----------
            Girl { id: girl; look: K.look(pal.lookN); x: pal.px; y: pal.py + (sit && pal.where === "desk" && pal.perch !== "" && !pal.flying ? 84 * pal.k * (p.sit || 0) : 0); k: pal.k; dir: pal.dir; seated: pal.mini && !pal.flying && pal.act === ""
                readonly property bool sit: (p.sit || 0) > 0 }
            Item {
                id: hit
                readonly property bool lying: girl.move === "sleep"
                width: pal.act !== "" ? 0 : lying ? 440 * pal.k : pal.where === "bar" ? 40 : 170 * pal.k; height: pal.mini ? 58 : (lying ? 230 : 425) * pal.k
                x: pal.px - width / 2; y: pal.py - height + (pal.mini ? 12 : 0)
                HoverHandler { id: hover; onPointChanged: pal.cur = Qt.point(hit.x + point.position.x, hit.y) }
                MouseArea {
                    anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                    property point last; property real t: 0; property point s0
                    onPressed: m => { last = s0 = mapToItem(pal, m.x, m.y); t = Date.now(); pal.vx = pal.vy = 0 }
                    onPositionChanged: m => {
                        if (!(pressedButtons & Qt.LeftButton) || pal.where !== "desk" || pal.flying) return
                        const p = mapToItem(pal, m.x, m.y); if (!pal.dragging && Math.hypot(p.x - s0.x, p.y - s0.y) < 6) return
                        if (!pal.dragging) { pal.stopWalk(); pal.falling = false; pal.dragging = true; pal.perch = ""; girl.move = "hang" }
                        const dt = Math.max(8, Date.now() - t) / 1000
                        pal.vx = (pal.vx + (p.x - last.x) / dt) / 2; pal.vy = (pal.vy + (p.y - last.y) / dt) / 2
                        pal.px += p.x - last.x; pal.py = Math.min(win.sh - 3, pal.py + p.y - last.y); last = p; t = Date.now()
                    }
                    onReleased: m => {
                        if (pal.dragging) { pal.dragging = false; if (Date.now() - t > 90) pal.vx = pal.vy = 0; pal.vx = Math.max(-800, Math.min(800, pal.vx)); pal.vy = Math.max(-900, Math.min(700, pal.vy)); girl.move = "parachute"; pal.falling = true; return }
                        if (m.button === Qt.RightButton) { if (sense.notifs.length && pal.phase === "") sense.dismissLast(); else menu.visible = !menu.visible }
                        else if (++taps >= 3) { click.stop(); taps = 0; pal.tapped(3) } else click.restart()
                    }
                    property int taps: 0       // 1 = poke, 2 = notifications, 3 = search
                    Timer { id: click; interval: 300; onTriggered: { const n = parent.taps; parent.taps = 0; pal.tapped(n) } }
                }
            }
            property int pokes: 0
            property real lastPoke: 0
            function poke() {
                mark = ""
                if (sense.notifs.length && phase !== "focus") { sense.openLast(); play("cheer"); return }
                if (phase === "over") stopTimer()
                if (phase !== "") return
                remember({ love: Math.min(100, mem.love + 1), energy: Math.min(100, mem.energy + 2) })
                const n = Date.now(); pokes = n - lastPoke < 4000 ? pokes + 1 : 1; lastPoke = n
                if (pokes > 4) { play(pick(["angry", "bruh", "facepalm", "sideeye"])); say(T.line("spam")); return }
                play(pick(["headpat", "laugh", "wave", "dab", "floss", "griddy", "slay", "rizz", "aura", "sixseven", "salute", "delulu"].concat(mem.love > 50 ? ["love", "cheer", "spin"] : ["shy", "sideeye", "mewing"])))
                say(T.line(mem.love > 50 && Math.random() < .5 ? "pat" : "poke"))
            }
            // small label: timer or unread count, inside the bar / above her head
            Rectangle {
                id: tag
                readonly property bool bar: pal.where === "bar"
                readonly property bool count: pal.phase === "" && pal.mark === ""      // unread: a dot on the corner of her letter, never on her head
                visible: !pal.flying && (pal.phase !== "" || pal.mark !== "" || (sense.notifs.length > 0 && pal.mem.notif))
                width: count ? Math.max(12, tagT.implicitWidth + 6) : tagT.implicitWidth + 8; height: count ? 12 : 15; radius: height / 2; color: pal.phase === "" ? sense.accent : sense.bg
                x: Math.round(count ? pal.px + 38 * pal.k - 2 : pal.mini ? pal.px + 18 : pal.px - width / 2); y: count ? Math.round(girl.y - (girl.p.sit ? 156 : 218) * pal.k - 6) : pal.mini ? Math.round(pal.py - 20) : Math.round(pal.py - (girl.move === "sleep" ? 200 : (girl.p.sit || 0) > .5 ? 385 : 445) * pal.k - (bubble.opacity > 0 ? 16 : 17))
                Text { id: tagT; anchors.centerIn: parent; text: pal.phase !== "" ? pal.clock : pal.mark || sense.notifs.length; color: pal.phase === "" ? sense.bg : sense.ink; font { family: "Space Grotesk"; pixelSize: tag.count ? 8 : 10; weight: Font.Bold } }
            }
            Rectangle {
                id: bubble
                property string text: ""
                readonly property string shownText: cmd.open ? (cmd.peek === "" ? (cmd.reply !== "" ? "found it 🤓" : "what we looking for? 🤓") : cmd.lost ? "hmm… never heard of it 🤨" : "👀 " + cmd.peek) : hover.hovered && sense.notifs.length && !pal.hush ? sense.notifs[sense.notifs.length - 1].app + ": " + sense.notifs[sense.notifs.length - 1].title : text
                readonly property bool clear: !sense.wins.some(c => c.x < x + width && c.x + c.w > x && c.y < y + height && c.y + c.h > y)
                // hovering her is asking, so then it may show over a window
                readonly property bool on: (cmd.open && !pal.flying && pal.act === "") || (hover.hovered && sense.notifs.length > 0 && !pal.hush) || (bubbleOff.running && (clear || pal.act !== "") && pal.where === "desk")
                width: Math.min(236, bt.implicitWidth + 20); height: 24; radius: 12; color: sense.bg
                x: pal.where === "bar" ? 46 : pal.mini ? (pal.px + 24 + (tag.visible ? tag.width + 4 : 0) + width < win.sw - 6 ? pal.px + 24 + (tag.visible ? tag.width + 4 : 0) : pal.px - 24 - width) : Math.max(48, Math.min(win.sw - width - 6, pal.px - width / 2))
                y: Math.max(4, pal.where === "bar" ? pal.py - 70 : pal.mini ? pal.py - 38 : tag.visible && !tag.count ? tag.y - 28 : pal.py - 450 * pal.k - 26)
                opacity: on ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 160 } }
                Text { id: bt; anchors.centerIn: parent; width: Math.min(implicitWidth, 216); elide: Text.ElideRight; textFormat: Text.PlainText; text: bubble.shownText; color: sense.ink; font { family: "Space Grotesk"; pixelSize: 12; weight: Font.DemiBold } }
            }
            Rectangle {
                id: menu
                visible: false; width: 158; height: mc.height + 10; radius: 10; color: sense.bg
                x: pal.where === "bar" ? 48 : Math.min(win.sw - width - 8, pal.px + 60 * pal.k + 16); y: Math.max(8, Math.min(win.sh - height - 8, pal.py - height))
                HoverHandler { id: mh; onHoveredChanged: if (!hovered) menuOff.restart(); else menuOff.stop() }
                Timer { id: menuOff; interval: 900; onTriggered: menu.visible = false }
                onVisibleChanged: if (visible) menuOff.restart()
                Column { id: mc; x: 5; y: 5; width: parent.width - 10
                    Repeater {
                        model: [["Ask or open…", () => { menu.visible = false; cmd.open = true }], ["Focus 25", () => pal.begin("focus", 1500)], ["Break 5", () => pal.begin("rest", 300)], ["Stop timer", () => pal.stopTimer()],
                                ["Quiet: " + (pal.mem.quiet ? "on" : "off"), () => pal.remember({ quiet: !pal.mem.quiet })],
                                ["Messages: " + (pal.mem.notif ? "on" : "off"), () => pal.remember({ notif: !pal.mem.notif })],
                                ["Window seat: " + (pal.mem.seat ? "on" : "off"), () => { pal.remember({ seat: !pal.mem.seat }); sense.rescan() }],
                                ["Slang: " + (pal.mem.talk ? "on" : "off"), () => pal.remember({ talk: !pal.mem.talk })],
                                ["Size: " + ({ 0.75: "small", 1: "normal", 1.3: "big" })[pal.mem.size], () => pal.remember({ size: ({ 0.75: 1, 1: 1.3, 1.3: .75 })[pal.mem.size] || 1 })],
                                ["Hide (Super+G)", () => { menu.visible = false; pal.shown = false }]]
                        Rectangle { required property var modelData; width: mc.width; height: 25; radius: 6; color: mm.containsMouse ? Qt.rgba(sense.ink.r, sense.ink.g, sense.ink.b, .1) : "transparent"
                            Text { x: 8; anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; color: sense.ink; font { family: "Space Grotesk"; pixelSize: 12; weight: Font.Medium } }
                            MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modelData[1]() } }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "pal"
        function toggle(): void { pal.shown = !pal.shown }
        function command(): void { cmd.open = !cmd.open }
        function focus(): void { pal.begin("focus", 1500) }
        function rest(): void { pal.begin("rest", 300) }
        function focusFor(seconds: int): void { pal.begin("focus", seconds) }
        function restFor(seconds: int): void { pal.begin("rest", seconds) }
        function stop(): void { pal.stopTimer() }
        function play(move: string): string { return pal.play(move) }
        function react(kind: string): bool { return pal.react(kind, true) }
        function revenge(): void { if (pal.perch !== "" && pal.act === "") pal.tumble(pal.perch) }   // as if you dragged her window
        function dress(): void { wardrobe.restart() }        // new outfit + catwalk
        function climb(): void { if (pal.where === "desk" && pal.act === "" && !pal.flying) { pal.prey = pal.perch; pal.doing("run", "run"); pal.px = 60; pal.py = win.sh - 3; pal.mini = false; pal.dir = -1; pal.pace = 170 } }   // test: only the climb
        function seat(): void { pal.remember({ seat: !pal.mem.seat }) }
        function moves(): string { return Object.keys(M.moves).join(" ") }
        function taps(n: int): void { pal.tapped(n) }       // as if you clicked her n times
        function type(ch: string): void { cmd.fakeKey(ch) }   // test: one key into the search box
        function test(line: string): string { return cmd.run(line, true) }      // parse only, does nothing
        function run(line: string): string { const r = cmd.run(line, false); cmd.reply = r; return r }
        function snapBox(path: string): void { cmd.snap(path) }
        function fake(json: string): void { sense.fake = JSON.parse(json) }       // {"battery":9,"charging":false}
        function snap(path: string): void { pal.grabToImage(i => i.saveToFile(path)) }   // with fake {"hidden":true}
        function state(): string { return [pal.where + (pal.mini ? "/seat" : ""), girl.move, "act=" + pal.act + "/look" + pal.lookN + "/typ" + Math.round(sense.typing), "base=" + pal.base, pal.perch || "-", Math.round(pal.px), Math.round(pal.py), "phase=" + pal.phase, pal.clock, "mark=" + pal.mark, "repos=" + sense.repos.length, "notifs=" + sense.notifs.length, "wins=" + sense.wins.length, "spots=" + pal.spots().length].join(" ") }
    }
}
