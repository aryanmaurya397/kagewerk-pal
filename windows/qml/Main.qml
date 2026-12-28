import QtQuick
import "Moves.js" as M
import "Lines.js" as T
import "Looks.js" as K

// KAGEWERK PAL for Windows. Same girl, same rule: she never covers a window.
//   free desktop -> full size on the floor · free space above a window -> sits on its edge · otherwise -> tiny, on the taskbar
// left: poke · double: a treat · drag: throw · right: menu
// `sense` (Senses.cpp) is everything she notices. Behaviour is ported from ../pal/shell.qml.
Item {
    id: win
    readonly property real sw: width
    readonly property real sh: height
    // read by Overlay.cpp: only these areas take the mouse, everything else clicks through
    readonly property rect hitRect: Qt.rect(hit.x, hit.y, hit.width, hit.height)
    readonly property rect menuRect: menu.visible ? Qt.rect(menu.x, menu.y, menu.width, menu.height) : Qt.rect(0, 0, 0, 0)
    readonly property bool holding: ma.pressed
    readonly property bool up: pal.shown && !sense.fullscreen && !sense.locked      // is there anything to draw?
    property string inside: ""                     // "" | "her" | "menu", set by Overlay.cpp
    readonly property alias pal: pal

    Item {
        id: pal
        anchors.fill: parent
        property bool shown: true
        // ---------- memory ----------
        property var mem: ({ love: 20, energy: 80, size: 1, quiet: true, day: "", talk: true, spicy: false })
        property bool memReady: false
        function remember(o) { mem = Object.assign({}, mem, o); saver.restart() }
        Timer { id: saver; interval: 1500; onTriggered: pal.save() }
        function save() { if (memReady) sense.store(JSON.stringify(mem, null, 1)) }
        Component.onCompleted: {
            try { mem = Object.assign({}, mem, JSON.parse(sense.load())) } catch (e) {}
            memReady = true; px = homeX; py = homeY; hello()
        }
        function hello() {
            if (mem.look === undefined) remember({ look: Math.floor(Math.random() * 90000) })
            else if (sense.freshBoot) wardrobe.restart()         // the PC was just switched on
            const d = new Date().toDateString(); if (mem.day === d) return
            remember({ day: d, energy: 90 }); play("wave"); say(line(hour() < 5 ? "late" : hour() < 12 ? "morning" : "poke"), true)
        }
        function hour() { return new Date().getHours() }

        // ---------- clean by default; Spicy brings the swearing back ----------
        readonly property var clean: ({ fu: ["excuse me?!", "RUDE.", "I was sitting there!", "hmph!", "unbelievable."] })
        function line(k) { return !mem.spicy && clean[k] ? pick(clean[k]) : T.line(k) }

        // ---------- wardrobe: new hair and clothes after every unlock, sleep or start, shown off on a little catwalk ----------
        readonly property int lookN: mem.look || 0
        property real dressed: 0
        Timer { id: wardrobe; interval: 1100; onTriggered: {
            if (!pal.shown || sense.locked) return
            if (pal.flying || pal.falling || pal.dragging || pal.act !== "" || menu.visible) { restart(); return }
            pal.dressUp()
        } }
        function newLook() {
            const a = K.look(lookN); let n = lookN, b = a
            for (let i = 0; i < 60 && (b.hair === a.hair || b.fit === a.fit || b.c[0] === a.c[0] || b.hc === a.hc); i++) { n = Math.floor(Math.random() * 90000); b = K.look(n) }
            remember({ look: n })
        }
        function dressUp() {
            dressed = Date.now()
            if (phase !== "" || sense.fullscreen) { newLook(); return }      // busy: change quietly
            doing("show", "poof"); where = "desk"; perch = ""; mini = false; dir = 1; k = .5; px = win.sw / 2; py = floorY - 3; catwalk.restart()
        }
        SequentialAnimation { id: catwalk
            PauseAnimation { duration: 480 }
            ScriptAction { script: pal.newLook() }
            PauseAnimation { duration: 480 }
            ScriptAction { script: { girl.move = "showoff"; pal.say(pal.line("look") + " (" + K.title(girl.look) + ")") } }
            PauseAnimation { duration: 5200 }
            ScriptAction { script: { girl.move = "curtsy" } }
            PauseAnimation { duration: 1500 }
            ScriptAction { script: { pal.act = ""; pal.k = pal.kDesk; pal.rest(); sense.rescan() } }
        }

        // ---------- place ----------
        property string where: "home"         // home (taskbar) | desk
        property string perch: ""             // window id, "" = floor / home
        property real px: 0
        property real py: 0
        property int dir: 1
        property bool flying: false
        property bool falling: false
        property bool dragging: false
        property real vx: 0
        property real vy: 0
        // floorY = top of the taskbar. At home she sits on the taskbar, legs down, as tall as it allows
        readonly property real floorY: sense.floorY > 0 ? sense.floorY : win.sh
        readonly property real barH: win.sh - floorY
        readonly property real homeX: sense.homeX > 0 ? sense.homeX : win.sw - 40
        readonly property real homeY: win.sh - 2
        readonly property real kHome: barH >= 30 ? Math.min(.2, (barH - 5) / 330) : .155
        readonly property real kEdge: 0.205    // size while climbing the screen edge
        readonly property real edgeX: 21
        readonly property real kDesk: 0.30 * mem.size
        readonly property real kSeat: 0.155
        property real k: kHome
        property bool mini: false
        readonly property bool small: mini || where === "home"
        readonly property real half: 105 * kDesk
        onKDeskChanged: if (where === "desk" && !flying && !mini) k = kDesk
        function settleHome() { if (memReady && where === "home" && !flying && !falling && !dragging && act === "") { px = homeX; py = homeY; k = kHome } }
        onHomeXChanged: settleHome()
        onHomeYChanged: settleHome()
        onKHomeChanged: settleHome()

        // free stretches of floor and window edges where her whole body covers nothing
        function spots(tiny) {
            const tall = tiny ? 278 * kSeat : 440 * kDesk, half = 105 * (tiny ? kSeat : kDesk)
            const out = [], W = sense.wins, add = (id, y, a, b) => {
                let seg = [[a, b]]
                for (const c of W) if (c.id !== id && c.y < y && c.y + c.h > y - tall)
                    seg = seg.reduce((r, s) => { const l = c.x - half - 2, h = c.x + c.w + half + 2; if (s[0] < l) r.push([s[0], Math.min(s[1], l)]); if (s[1] > h) r.push([Math.max(s[0], h), s[1]]); return r }, [])
                for (const s of seg) if (s[1] - s[0] > 12) out.push({ id: id, y: y, a: s[0], b: s[1], small: tiny === true })
            }
            if (!tiny) add("", floorY - 1, half, win.sw - half)
            for (const c of W) if (c.y - tall > 0 && c.y < floorY - 20) add(c.id, c.y, Math.max(half, c.x + half * .6), Math.min(win.sw - half, c.x + c.w - half * .6))
            return out
        }
        function here(l) { return l.find(s => s.id === perch && Math.abs(s.y - py) < 2 && px >= s.a - 3 && px <= s.b + 3) }
        property var was: null
        function place() {
            if (!shown || flying || falling || dragging || act !== "" || menu.visible) return
            const l = spots()
            if (where === "home") {
                // come out only when the floor is really open, or a window has a free edge
                let good = l.filter(s => s.id !== "" ? s.b - s.a > 30 : s.b - s.a > 200)
                if (!good.length) good = spots(true).filter(s => s.b - s.a > 60)
                if (good.length && !settled.running) { if (calm) calm = false; else { const s = pick(good); fly("desk", s, s.a + Math.random() * (s.b - s.a)) } }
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
            else if (mini && here(spots(true))) return
            else if (!mini && here(l)) return
            stopWalk()
            if (perch !== "" && !w && l.some(s => s.id === "" && px >= s.a && px <= s.b)) { perch = ""; vx = 0; vy = 0; mini = false; start("tumble", 9); falling = true; if (mem.talk) say(line("drop")); return }
            const near = (l.length ? l : spots(true)).sort((x, y) => dist(x) - dist(y))[0]
            if (near) fly("desk", near, Math.max(near.a, Math.min(near.b, px))); else home()
        }

        // ---------- revenge: drag her window -> tumble, sulk, climb the screen edge, sit back down on that window ----------
        property string act: ""               // "" | show | fall | flip | run | climb | hop
        property string prey: ""              // the window that was dragged
        property string after: ""             // what follows the sulk: rest | climb
        property bool fun: false              // climbing because she felt like it
        property real pace: 0
        property real climb0: 0
        property var grip: null
        readonly property bool polite: phase === "focus"      // not while you focus
        // a drag moves the window but keeps its size; snapping or resizing changes it
        function yanked(w) {
            if (!w) return false
            if (!grip || grip.id !== w.id) { grip = w; return false }
            if (Math.hypot(w.x - grip.x, w.y - grip.y) < 24) return false
            const drag = Math.abs(w.w - grip.w) < 3 && Math.abs(w.h - grip.h) < 3
            grip = w; return drag && !polite
        }
        function doing(a, m) { stopWalk(); act = a; busyWith = "act"; girl.move = m }
        function tumble(id) { doing("fall", "tumble"); grip = null; prey = id; perch = ""; mini = false; vx = -70 * dir; vy = -160; falling = true }
        function flip(next) { after = next; doing("flip", mem.spicy ? "flip" : "angry"); if (mem.talk) say(line("fu")); flipT.restart() }
        Timer { id: flipT; interval: 2800; onTriggered: {
            if (pal.after === "rest") { pal.act = ""; pal.rest(); sense.rescan(); return }
            pal.fun = false; pal.toEdge()
        } }
        function toEdge() { doing("run", "run"); perch = ""; mini = false; dir = -1; pace = Math.max(170, (px - edgeX) / 3.5) }
        // is the strip along the left edge free of windows? Then she may climb it for fun
        function edgeFree() { return !sense.wins.some(c => c.x < 70) }
        function climbForFun() {
            if (where !== "desk" || perch !== "" || mini || flying || falling || dragging || act !== "" || !edgeFree()) return false
            const s = here(spots()); if (!s || s.a > half + 4) return false        // needs open floor all the way to the edge
            prey = ""; fun = true; toEdge(); return true
        }
        function summit() {
            if (fun) { fun = false; act = ""; busyWith = "parachute"; girl.move = "parachute"; vx = 150; vy = -200; dir = 1; gentle = true; falling = true; return }
            const W = sense.wins, w = W.find(c => c.id === prey) || W.find(c => c.id === sense.focusId) || W[0]
            if (!w || w.y < 45) { act = ""; prey = ""; home(); return }
            act = "hop"; fly("desk", { id: w.id, y: w.y, small: true }, w.x + Math.min(w.w / 2, 90 + Math.random() * 160))
        }
        property bool gentle: false           // parachute: a slow fall and no sulking after it
        property bool calm: true
        Timer { id: settled; interval: 2500 }
        function dist(s) { return Math.abs(s.y - py) + Math.max(0, s.a - px, px - s.b) }
        function home() { settled.restart(); calm = true; fly("home", { id: "", y: homeY }, homeX) }
        function fly(to, s, x) {
            stopWalk(); fx = px; fy = py; fk = k; tx = x; ty = s.y; tk = to === "home" ? kHome : s.small ? kSeat : kDesk; mini = to !== "home" && s.small === true; arc = mini ? 12 : 60; toWhere = to; toId = s.id
            dir = x >= px ? 1 : -1; flying = true; q = 0
            start(to === "home" ? "hop" : where === "home" ? pick(["balloon", "parachute", "hop"]) : "hop", 9); hopAnim.duration = where === to ? 650 : 900; hopAnim.restart()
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
            if (m === "flip" && !mem.spicy) m = "angry"
            if (flying || falling || dragging || act !== "") return "busy"
            stopWalk()
            if (v.v && where === "desk" && !mini) { walkSome(m); return "ok" }
            if (v.wide && small) m = "bedtime"
            if (v.st && small) m = pick(["kickfeet", "tongue", "clap"])
            start(m, v.d || 4); return "ok"
        }
        Timer { id: done; onTriggered: { pal.busyWith = ""; if (!pal.flying && !pal.falling && !pal.dragging && pal.act === "") pal.rest() } }
        // what she does when nothing special is happening
        property int hourNow: hour()
        Timer { interval: 60000; repeat: true; running: true; onTriggered: pal.hourNow = pal.hour() }
        readonly property string base: phase === "rest" ? (small ? "bedtime" : "sleep")
            : phase === "focus" ? "type"
            : napping ? "nap" : sense.typing > 15 ? job
            : sense.battery < 15 && !sense.charging ? "hungry"
            : !sense.online ? "umbrella"
            : sense.cpu > 88 ? "sweat"
            : sense.music ? tune
            : hourNow < 5 ? "bedtime"
            : perch !== "" || where === "home" ? "sit" : "breathe"
        property string tune: "nod"
        property string job: "type"           // she works while you type, then dozes off
        readonly property bool napping: sense.typing > 150
        onNappingChanged: { if (phase !== "" || act !== "") return; if (napping) { play("yawn"); if (mem.talk) say(line("nap")) } else { play("startle"); if (mem.talk) say(line("woke")) } }
        readonly property var deck: { const o = { food: [], naughty: [], work: [], other: [] }; for (const m in M.moves) { const v = M.moves[m]; if (v.g === 8 && !/^(poof|showoff|startle|nap)$/.test(m)) (v.food ? o.food : v.naughty ? o.naughty : v.work ? o.work : o.other).push(m) } return o }
        function treat(asked) {
            const r = Math.random(), kind = r < (perch !== "" ? .36 : .22) ? "food" : r < .62 ? "naughty" : r < .74 ? "work" : "other"
            play(pick(deck[kind])); if (mem.talk && Math.random() < (asked ? .8 : .3) && (kind === "food" || kind === "naughty")) say(line(kind), asked)
        }
        function tapped(n) { if (n >= 2 && phase === "") treat(true); else poke() }
        onBaseChanged: if (busyWith === "" && goal < 0 && !flying && !falling && !dragging) girl.move = base
        function rest() { busyWith = ""; girl.move = base }
        property real goal: -1
        property real speed: 0
        function stopWalk() { goal = -1; done.stop(); busyWith = "" }
        function walkSome(m) {
            const s = here(spots()); if (!s || s.b - s.a < 40) return
            goal = m === "chase" ? Math.max(s.a, Math.min(s.b, sense.cursorX())) : s.a + Math.random() * (s.b - s.a)
            const v = M.moves[m].v; speed = Math.abs(v) * mem.size; dir = (goal > px ? 1 : -1) * (v < 0 ? -1 : 1); girl.move = m; busyWith = m
        }
        Timer {   // choices: rare and silent by default
            id: choices
            interval: pal.mem.quiet ? 11000 : 6000; repeat: true; running: win.up
            onTriggered: {
                if (pal.busyWith !== "" || pal.goal >= 0 || pal.flying || pal.falling || pal.dragging || pal.phase !== "" || menu.visible) return
                pal.remember({ energy: Math.max(5, Math.min(100, pal.mem.energy + (pal.sleepy() ? 3 : -0.4))) })
                if (/^(nod|danceA|danceB|floss|griddy)$/.test(pal.base)) { pal.tune = pal.pick(["nod", "danceA", "danceB", "nod", "floss", "griddy"]); return }
                if (sense.typing > 15 && !pal.napping) { pal.job = pal.pick(["type", "type", "write", "clipboard", "coffee"]); return }
                if (pal.base !== "breathe" && pal.base !== "sit") return
                if (pal.mini && Math.random() < .3) {       // scoot along, usually to the window you use
                    const l = pal.spots(true), s = l.find(x => x.id === sense.focusId) || (l.length ? pal.pick(l) : null)
                    if (s) { pal.fly("desk", s, s.a + Math.random() * (s.b - s.a)); return }
                }
                if (Math.random() < .3 && pal.react(sense.wins.length > 7 ? "many" : pal.hour() < 5 ? "late" : sense.wins.length === 0 ? "empty" : "idle")) return
                const r = Math.random(), dev = /code|kitty/.test(sense.app)
                if (r < .12) return
                if (pal.mem.energy < 25 && r < .7) { pal.start(pal.small ? "bedtime" : "sleep", 40); return }
                if (dev && r < .2) { pal.play("type"); return }
                if (r < .24 && pal.climbForFun()) return
                if (pal.where === "desk" && !pal.mini && r < .62) { pal.play(pal.pick(["walk", "walk", "skip", "sneak", "suitcase", "run", "moonwalk"].concat(pal.mem.quiet ? [] : ["chase"]))); return }
                if (pal.where === "desk" && !pal.mini && r < .7) { const l = pal.spots().filter(s => s.id !== pal.perch); if (l.length) { const s = pal.pick(l); pal.fly("desk", s, s.a + Math.random() * (s.b - s.a)); return } }
                if (Math.random() < .8) { pal.treat(false); return }
                pal.play(pal.pick(["look", "stretch", "yawn", "hairflick", "foottap", "tea", "read", "blink", "sweep", "snack", "think", "shy", "npc", "mewing", "aura", "sixseven", "slay", "delulu", "dab"].concat(pal.mem.quiet ? [] : ["spin", "peek", "push", "hang", "lie", "proud", "slide"])))
            }
        }
        function sleepy() { return girl.move === "sleep" || girl.move === "bedtime" }
        Connections { target: sense
            function onScanned() { pal.place() }
            function onBack() { if (Date.now() - pal.dressed > 15000) wardrobe.restart() }
            function onChargingChanged() { if (sense.charging) pal.react("charge", true) }
            function onBatteryChanged() { if (sense.battery < 15 && !sense.charging && sense.battery % 5 === 4) pal.react("low", true) }
            function onOnlineChanged() { pal.react(sense.online ? "online" : "offline", true) }
            function onCpuChanged() { const h = sense.cpu > 88; if (h && !pal.wasHot) pal.react("hot"); pal.wasHot = h }
            function onMusicChanged() { if (sense.music) pal.react("music") }
            function onTitleChanged() { topicT.restart() }
            function onWinsChanged() { const n = sense.wins.length; if (n < pal.winCount && Math.random() < .3) pal.react("closed"); pal.winCount = n }
        }
        property bool wasHot: false
        property int winCount: 0
        property string topic: ""
        Timer { id: topicT; interval: 2500; onTriggered: { const t = T.topic(sense.app, sense.title); if (t !== pal.topic) { pal.topic = t; if (t) pal.react(t) } } }
        // one reaction = a move + a line. Unasked ones are rationed so she never nags.
        property real lastTalk: 0
        function react(k, now) {
            const n = Date.now()
            if (!now && (n - lastTalk < (mem.quiet ? 75000 : 25000) || phase === "focus" || phase === "rest")) return false
            lastTalk = n; const m = T.face[k]; if (m && phase === "") play(m)
            if (mem.talk) say(line(k)); return true
        }
        property real since: Date.now()
        Timer { interval: 60000; repeat: true; running: pal.shown; onTriggered: if (Date.now() - pal.since > 7200000) { pal.since = Date.now(); pal.react("long", true) } }
        Timer { interval: 45 * 60000; repeat: true; running: pal.shown; onTriggered: pal.react("water", true) }

        // ---------- clock: 24 fps moving, ~10 fps resting ----------
        Timer {
            readonly property bool fast: !girl.mv.slow || girl.t < .3
            interval: pal.flying || pal.falling || pal.goal >= 0 || pal.act === "run" || pal.act === "climb" ? 33 : fast ? 42 : 100
            repeat: true; running: win.up
            property real last: 0
            onTriggered: {
                const n = Date.now(), dt = Math.min(.15, (n - last) / 1000); last = n; girl.t += dt
                if (pal.goal >= 0) {
                    const d = pal.speed * dt, left = pal.goal - pal.px
                    if (Math.abs(left) <= d) { pal.px = pal.goal; pal.goal = -1; pal.rest() } else pal.px += Math.sign(left) * d
                } else if (pal.act === "run") {
                    pal.px = Math.max(pal.edgeX, pal.px - pal.pace * dt); if (pal.px < 90) pal.k += (pal.kEdge - pal.k) * Math.min(1, dt * 9)
                    if (pal.px <= pal.edgeX) { pal.k = pal.kEdge; pal.climb0 = pal.py; pal.doing("climb", "climb") }
                } else if (pal.act === "climb") {
                    const top = pal.fun ? win.sh * .35 : 100
                    pal.py = Math.max(top, pal.climb0 - M.rise(girl.t) * pal.k)
                    if (pal.py <= top) pal.summit()
                } else if (pal.falling) {
                    pal.k += (pal.kDesk - pal.k) * Math.min(1, dt * 5)
                    pal.vy = Math.min(pal.gentle ? 170 : 1500, pal.vy + 1400 * dt); const old = pal.py; pal.py += pal.vy * dt; pal.px = Math.max(pal.half, Math.min(win.sw - pal.half, pal.px + pal.vx * dt))
                    if (pal.py > old && pal.act !== "fall") for (const s of pal.spots()) if (old <= s.y + 1 && pal.py >= s.y && pal.px >= s.a && pal.px <= s.b) { pal.landed(s); return }
                    if (pal.py > pal.floorY - 1) {     // no free ground here: sulk, then climb back up the edge
                        const soft = pal.gentle; pal.gentle = false
                        pal.falling = false; pal.vx = pal.vy = 0; pal.py = pal.floorY - 1; pal.where = "desk"; pal.perch = ""; pal.k = pal.kDesk; pal.mini = false
                        if (pal.polite || soft) { pal.act = ""; pal.prey = ""; pal.home() } else pal.flip("climb")
                    }
                }
            }
        }
        function landed(s) {
            const soft = gentle; gentle = false
            falling = false; vx = vy = 0; py = s.y; where = "desk"; perch = s.id; was = sense.wins.find(c => c.id === s.id) || null
            k = kDesk; mini = false; grip = null; prey = ""; if (polite || soft) rest(); else flip("rest")
        }

        // unasked speech shows only where it covers no window; answers to you always show
        function say(t, asked) { bubble.text = t; bubble.asked = asked === true; bubbleOff.restart() }
        Timer { id: bubbleOff; interval: 3600 }

        // ---------- focus timer ----------
        property string phase: ""             // "" | focus | rest | over
        property int remain: 0
        property real endAt: 0
        readonly property string clock: String(Math.floor(remain / 60)).padStart(2, "0") + ":" + String(remain % 60).padStart(2, "0")
        function begin(p, secs) { if (secs <= 0) return; ending.stop(); phase = p; remain = secs; endAt = Date.now() + secs * 1000; menu.visible = false; if (!flying && !falling && act === "") { stopWalk(); rest() } if (p === "focus" && mem.talk) say(line("focus"), true) }
        function stopTimer() { ending.stop(); phase = ""; menu.visible = false; if (!flying && !falling && act === "") { stopWalk(); rest() } }
        Timer {
            interval: 500; repeat: true; running: pal.phase === "focus" || pal.phase === "rest"
            onTriggered: {
                pal.remain = Math.max(0, Math.ceil((pal.endAt - Date.now()) / 1000)); if (pal.remain > 0) return
                if (pal.phase === "focus") {
                    sense.notify("Focus done", "Take a 5 minute break.")
                    pal.begin("rest", 300); if (pal.mem.talk) pal.say(pal.line("over"), true)
                } else { pal.phase = "over"; ending.restart() }
            }
        }
        SequentialAnimation { id: ending
            ScriptAction { script: { sense.notify("Break over", "Ready for another round?"); pal.play("rub"); pal.say("Oh, your break?", true) } }
            PauseAnimation { duration: 3000 }
            ScriptAction { script: { pal.play("laugh"); pal.say("I took it for you.", true) } }
            PauseAnimation { duration: 4500 }
            ScriptAction { script: pal.stopTimer() }
        }

        // ---------- drawing ----------
        Girl { id: girl; look: K.look(pal.lookN); x: pal.px; y: pal.py + (sit && pal.where === "desk" && pal.perch !== "" && !pal.flying ? 84 * pal.k * (p.sit || 0) : 0); k: pal.k; dir: pal.dir; seated: pal.small && !pal.flying && !pal.falling && !pal.dragging && pal.act === ""
            readonly property bool sit: (p.sit || 0) > 0 }
        Item {
            id: hit
            readonly property bool lying: girl.move === "sleep"
            readonly property bool atHome: pal.where === "home" && !pal.flying && !pal.dragging && !pal.falling
            width: pal.act !== "" ? 0 : lying ? 440 * pal.k : pal.small ? 34 : 170 * pal.k; height: atHome ? 340 * pal.k : pal.mini ? 58 : (lying ? 230 : 425) * pal.k
            x: pal.px - width / 2; y: pal.py - height + (pal.mini ? 12 : 0)
            MouseArea {
                id: ma
                anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                property point last; property real t: 0; property point s0
                onPressed: m => { last = s0 = mapToItem(pal, m.x, m.y); t = Date.now(); pal.vx = pal.vy = 0 }
                onPositionChanged: m => {
                    if (!(pressedButtons & Qt.LeftButton) || pal.flying || pal.act !== "") return
                    const p = mapToItem(pal, m.x, m.y); if (!pal.dragging && Math.hypot(p.x - s0.x, p.y - s0.y) < 6) return
                    if (!pal.dragging) { pal.stopWalk(); pal.falling = false; pal.gentle = false; pal.dragging = true; pal.where = "desk"; pal.mini = false; pal.k = pal.kDesk; pal.perch = ""; girl.move = "hang" }
                    const dt = Math.max(8, Date.now() - t) / 1000
                    pal.vx = (pal.vx + (p.x - last.x) / dt) / 2; pal.vy = (pal.vy + (p.y - last.y) / dt) / 2
                    pal.px += p.x - last.x; pal.py = Math.min(pal.floorY - 1, pal.py + p.y - last.y); last = p; t = Date.now()
                }
                onReleased: m => {
                    if (pal.dragging) { drop(); return }
                    if (m.button === Qt.RightButton) menu.visible = !menu.visible
                    else if (++taps >= 2) { click.stop(); taps = 0; pal.tapped(2) } else click.restart()
                }
                onCanceled: if (pal.dragging) drop()
                function drop() { pal.dragging = false; if (Date.now() - t > 90) pal.vx = pal.vy = 0; pal.vx = Math.max(-800, Math.min(800, pal.vx)); pal.vy = Math.max(-900, Math.min(700, pal.vy)); girl.move = "parachute"; pal.falling = true }
                property int taps: 0       // 1 = poke, 2 = treat
                Timer { id: click; interval: 300; onTriggered: { const n = ma.taps; ma.taps = 0; pal.tapped(n) } }
            }
        }
        property int pokes: 0
        property real lastPoke: 0
        function poke() {
            if (phase === "over") stopTimer()
            if (phase !== "") return
            remember({ love: Math.min(100, mem.love + 1), energy: Math.min(100, mem.energy + 2) })
            const n = Date.now(); pokes = n - lastPoke < 4000 ? pokes + 1 : 1; lastPoke = n
            if (pokes > 4) { play(pick(["angry", "bruh", "facepalm", "sideeye"])); if (mem.talk) say(line("spam"), true); return }
            play(pick(["headpat", "laugh", "wave", "dab", "floss", "griddy", "slay", "rizz", "aura", "sixseven", "salute", "delulu"].concat(mem.love > 50 ? ["love", "cheer", "spin"] : ["shy", "sideeye", "mewing"])))
            if (mem.talk) say(line(mem.love > 50 && Math.random() < .5 ? "pat" : "poke"), true)
        }
        Rectangle {      // the timer, above her head
            id: tag
            visible: !pal.flying && pal.phase !== "" && pal.phase !== "over"
            width: tagT.implicitWidth + 10; height: 17; radius: height / 2; color: sense.bg
            x: Math.max(2, Math.min(win.sw - width - 2, Math.round(pal.px - width / 2)))
            y: Math.round(pal.where === "home" ? pal.py - 340 * pal.k - 16 : pal.mini ? pal.py - 62 : pal.py - (girl.move === "sleep" ? 200 : (girl.p.sit || 0) > .5 ? 385 : 445) * pal.k - 18)
            Text { id: tagT; anchors.centerIn: parent; text: pal.clock; color: sense.ink; font { family: "Space Grotesk"; pixelSize: 11; weight: Font.Bold } }
        }
        Rectangle {
            id: bubble
            property string text: ""
            property bool asked: false
            readonly property bool clear: !sense.wins.some(c => c.x < x + width && c.x + c.w > x && c.y < y + height && c.y + c.h > y)
            readonly property bool on: bubbleOff.running && text !== "" && (clear || asked || pal.act !== "") && !menu.visible
            width: Math.min(260, bt.implicitWidth + 22); height: 26; radius: 13; color: sense.bg; border { width: 1; color: Qt.rgba(sense.ink.r, sense.ink.g, sense.ink.b, .14) }
            x: Math.max(6, Math.min(win.sw - width - 6, pal.px - width / 2))
            y: Math.max(4, (tag.visible ? tag.y : pal.where === "home" ? pal.py - 340 * pal.k : pal.mini ? pal.py - 46 : pal.py - 450 * pal.k) - 30)
            opacity: on ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 160 } }
            Text { id: bt; anchors.centerIn: parent; width: Math.min(implicitWidth, 238); elide: Text.ElideRight; textFormat: Text.PlainText; text: bubble.text; color: sense.ink; font { family: "Space Grotesk"; pixelSize: 13; weight: Font.DemiBold } }
        }
        Rectangle {
            id: menu
            visible: false; width: 186; height: mc.height + 10; radius: 10; color: sense.bg; border { width: 1; color: Qt.rgba(sense.ink.r, sense.ink.g, sense.ink.b, .14) }
            readonly property real side: pal.px + 60 * pal.k + 16
            x: side + width > win.sw - 8 ? Math.max(8, pal.px - 60 * pal.k - 16 - width) : side; y: Math.max(8, Math.min(win.sh - height - 8, pal.py - height))
            property bool over: win.inside !== ""
            onOverChanged: if (over) menuOff.stop(); else menuOff.restart()
            Timer { id: menuOff; interval: 1200; onTriggered: menu.visible = false }
            onVisibleChanged: if (visible && !over) menuOff.restart()
            Column { id: mc; x: 5; y: 5; width: parent.width - 10
                Repeater {
                    model: [["Focus 25 min", () => pal.begin("focus", 1500)], ["Break 5 min", () => pal.begin("rest", 300)]]
                        .concat(pal.phase !== "" ? [["Stop timer", () => pal.stopTimer()]] : [])
                        .concat([["New outfit", () => { menu.visible = false; wardrobe.restart() }],
                            ["Quiet: " + (pal.mem.quiet ? "on" : "off"), () => pal.remember({ quiet: !pal.mem.quiet })],
                            ["Speech: " + (pal.mem.talk ? "on" : "off"), () => pal.remember({ talk: !pal.mem.talk })],
                            ["Spicy (swearing): " + (pal.mem.spicy ? "on" : "off"), () => pal.remember({ spicy: !pal.mem.spicy })],
                            ["Size: " + ({ 0.75: "small", 1: "normal", 1.3: "big" })[pal.mem.size], () => pal.remember({ size: ({ 0.75: 1, 1: 1.3, 1.3: .75 })[pal.mem.size] || 1 })],
                            ["Start with Windows: " + (sense.autostart ? "on" : "off"), () => sense.autostart = !sense.autostart],
                            ["Hide", () => { menu.visible = false; pal.shown = false; sense.notify("I'm hiding", "Click my icon near the clock to call me back.") }],
                            ["Quit", () => sense.quit()]])
                    Rectangle { required property var modelData; width: mc.width; height: 26; radius: 6; color: mm.containsMouse ? Qt.rgba(sense.ink.r, sense.ink.g, sense.ink.b, .1) : "transparent"
                        Text { x: 8; anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; color: sense.ink; font { family: "Space Grotesk"; pixelSize: 13; weight: Font.Medium } }
                        MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modelData[1]() } }
                }
            }
        }
    }

    // ---------- from the tray, and (only with --test) from the test script ----------
    function trayToggle() { pal.shown = !pal.shown; if (pal.shown) sense.rescan() }
    function trayShow() { pal.shown = true; sense.rescan() }
    function trayFocus() { pal.shown = true; if (pal.phase === "focus") pal.stopTimer(); else pal.begin("focus", 1500) }
    function goodbye() { pal.save() }
    function command(line: string): string {
        const w = line.split(" "), a = w[0], rest = line.slice(a.length + 1)
        switch (a) {
        case "state": return JSON.stringify({ where: pal.where, mini: pal.mini, move: girl.move, act: pal.act, base: pal.base, perch: pal.perch, px: pal.px, py: pal.py, k: pal.k, flying: pal.flying, falling: pal.falling, dragging: pal.dragging, phase: pal.phase, clock: pal.clock, look: pal.lookN, love: pal.mem.love, mem: pal.mem, bubble: bubble.text, menu: menu.visible, menuAt: [menu.x, menu.y, menu.width, menu.height], up: up, inside: inside, hit: [hit.x, hit.y, hit.width, hit.height], floorY: pal.floorY, homeX: pal.homeX, w: sw, h: sh, wins: sense.wins, spots: pal.spots(), music: sense.music, online: sense.online, battery: sense.battery, charging: sense.charging, app: sense.app, fullscreen: sense.fullscreen })
        case "play": return pal.play(rest)
        case "moves": return Object.keys(M.moves).join(" ")
        case "show": pal.start(rest, 600); return "ok"                   // hold one move
        case "freeze": choices.running = false; return "ok"                // no surprises during a test
        case "tap": pal.tapped(parseInt(rest)); return "ok"
        case "dress": pal.dressUp(); return "ok"
        case "climb": return String(pal.climbForFun())
        case "focus": pal.begin("focus", parseInt(rest)); return "ok"
        case "break": pal.begin("rest", parseInt(rest)); return "ok"
        case "stop": pal.stopTimer(); return "ok"
        case "menu": menu.visible = rest === "1"; return "ok"
        case "set": pal.remember(JSON.parse(rest)); return "ok"
        case "fake": sense.fake = JSON.parse(rest); return "ok"
        case "autostart": sense.autostart = rest === "1"; return String(sense.autostart)
        case "back": sense.back(); return "ok"
        case "throw": pal.stopWalk(); pal.where = "desk"; pal.mini = false; pal.perch = ""; pal.px = parseFloat(w[1]); pal.py = parseFloat(w[2]); pal.vx = parseFloat(w[3]); pal.vy = parseFloat(w[4]); girl.move = "parachute"; pal.falling = true; return "ok"
        }
        return "unknown"
    }
}
