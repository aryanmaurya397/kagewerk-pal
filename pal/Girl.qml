import QtQuick
import "Moves.js" as M
import "Looks.js" as K

// The puppet, v2: own artwork from Looks.js. Origin (0,0) = her feet. `k` = cell px -> screen px.
Item {
    id: g
    property string move: "breathe"
    property real t: 0
    property real k: 0.33
    property int dir: 1
    property var look: K.look(0)
    readonly property var mv: M.moves[move] || M.moves.breathe
    property var p: ({})
    property var from: ({})
    property string eyes: ""
    property string mouth: ""
    property bool instant: false
    property bool seated: false    // on a window edge: every move is played sitting
    property bool ready: false
    property real age: 0           // never resets: breathing, blinking, glances
    property real last: 0
    property real lastX: x
    property real sway: 0          // hair and skirt lag behind her body
    property real swayV: 0
    property real lift: 0
    property point gaze: Qt.point(0, 0)
    property int hop: 0            // which in-between she uses to get into the next move
    onMoveChanged: { from = Object.assign({}, p); t = last = 0; hop = Math.floor(Math.random() * 4); pose() }
    onTChanged: { const dt = Math.max(0, Math.min(.06, t - last)); last = t; age += dt; if (dt > 0) swing(dt); pose() }
    onSeatedChanged: pose()
    onLookChanged: pose()
    Component.onCompleted: { ready = true; pose() }
    function swing(dt) {
        const v = (x - lastX) / dt * dir; lastX = x
        const goal = Math.max(-34, Math.min(34, (Math.abs(v) < 900 ? v * .16 : 0) - (p.bd || 0) * 1.3 - (p.hd || 0) * .9 + ((p.y || 0) - lift) * 1.1)); lift = p.y || 0
        for (let i = 0; i < 2; i++) { swayV += ((goal - sway) * 95 - swayV * 7.5) * dt / 2; sway += swayV * dt / 2 }
        if (Math.floor(age / 1.7) !== Math.floor((age - dt) / 1.7)) gaze = Math.random() < .5 ? Qt.point(0, 0) : Qt.point(Math.random() * 8 - 4, Math.random() * 5 - 2)
    }
    function pose() {
        if (!ready) return
        const n = mv.f(t), b = instant ? 1 : Math.min(1, t / .34), e = 1 + 2.4 * Math.pow(b - 1, 3) + 1.4 * Math.pow(b - 1, 2), r = { turn: n.turn === undefined ? 1 : n.turn }     // slides in with a little overshoot
        for (const key of M.keys) { const a = from[key] || 0; r[key] = a + ((n[key] || 0) - a) * (key === "rot" || key === "sit" || key === "x" ? b * b * (3 - 2 * b) : e) }
        if (b < 1 && !mv.back) { const arc = Math.sin(Math.PI * b); if (hop === 0) r.y += 9 * arc; else if (hop === 1) r.sy -= .07 * arc; else if (hop === 2) r.hd += 9 * arc; else { r.sy += .04 * arc; r.y += 4 * arc } }
        r.sy += .007 * Math.sin(age * 2.1)
        if (seated && Math.abs(r.rot) < 60) { const kick = mv.kick || 7; r.sit = Math.max(r.sit, b); r.cr = 0; r.y = Math.min(r.y, 5); r.x = 0; r.rot = 0; r.ll = r.lr = 0; r.tl = kick * Math.sin(age * 3.4); r.tr = kick * Math.sin(age * 3.4 + 2); r.kl = r.kr = 0 }
        p = r
        const bl = age % 4.3; let ey = n.e || ""; if ((ey === "" || ey === "wide") && (bl < .13 || (bl > .3 && bl < .4 && Math.floor(age / 4.3) % 3 === 0))) ey = "closed"
        eyes = ey; mouth = n.m || "smile"
    }
    function key(ch, lost) { M.desk.n++; M.desk.at = t; M.desk.lost = lost; const l = pops.itemAt(M.desk.n % 5); if (l && ch.trim()) l.fly(ch) }
    function enter() { M.desk.enter = t }
    function sitDown() { M.desk.n = 0; M.desk.at = M.desk.enter = -9; M.desk.lost = false }

    component Glyph: Text { font { family: "Noto Color Emoji"; pixelSize: 62 } }
    function prop(slot) { return mv.p && mv.p[0] === slot ? mv.p[1] : mv.p2 && mv.p2[0] === slot ? mv.p2[1] : "" }
    readonly property real eaten: mv.bite ? 1 - .17 * Math.floor((t % 5) / 1) : 1      // food gets smaller with every bite

    Item {   // cell space, feet at (147,468)
        x: -147; y: -468
        transform: [
            Translate { x: (g.p.x || 0) * g.k * g.dir; y: -(g.p.y || 0) * Math.min(1, g.k * 3.3) },
            Scale { origin.x: 147; origin.y: 468; xScale: g.k * g.dir * (g.p.turn === undefined ? 1 : (g.p.turn < 0 ? -1 : 1) * Math.max(.16, Math.abs(g.p.turn))) * (1 - (g.p.sy || 0)); yScale: g.k * (1 + (g.p.sy || 0)) },
            Rotation { origin.x: 147; origin.y: 468 - (Math.abs(g.p.rot || 0) > 40 ? 60 * g.k : 0); angle: g.p.rot || 0 }
        ]
        Item {
            id: rig
            readonly property bool back: !!g.mv.back || (g.p.turn || 1) < 0      // half way through a spin you see her back
            readonly property real sit: g.p.sit || 0
            readonly property real drop: 142 * (g.p.cr || 0) + 62 * sit
            Glyph { text: g.prop("side"); font.pixelSize: 105; x: 236; y: 468 - height * .86 }
            Joint {   // hair behind everything
                y: rig.drop; a: g.p.bd || 0; ox: 147; oy: 318
                Joint { a: g.p.hd || 0; ox: 147; oy: 212; visible: !rig.back
                    Tails { look: g.look; sway: g.sway; visible: !K.tailFront[g.look.hair] }
                    Joint { a: g.sway * .16; ox: 147; oy: 90; Part { d: K.hairBack(g.look) } }
                }
            }
            Item {   // legs: crouch squashes from the feet, sitting shortens the thighs, ll/lr lift one foot
                transform: Scale { origin.y: 468; yScale: 1 - (g.p.cr || 0) }
                Item {
                    y: 62 * rig.sit
                    Joint { a: g.p.tl || 0; ox: 126; oy: 326; ys: 1 - .42 * rig.sit - (g.p.ll || 0)
                        Joint { a: g.p.kl || 0; ox: 126; oy: 390; Part { d: K.shin(g.look) } }
                        Part { d: K.thigh(g.look) } }
                    Joint { a: g.p.tr || 0; ox: 168; oy: 326; ys: 1 - .42 * rig.sit - (g.p.lr || 0)
                        Joint { a: g.p.kr || 0; ox: 168; oy: 390; Part { flip: true; d: K.shin(g.look) } }
                        Part { flip: true; d: K.thigh(g.look) } }
                }
            }
            Joint {
                y: rig.drop; a: g.p.bd || 0; ox: 147; oy: 318
                Joint { a: g.sway * .22; ox: 147; oy: 300; ys: 1 - .3 * rig.sit; Part { d: K.skirt(g.look) } }
                Part { d: K.torso(g.look) }
                Joint { a: g.p.hd || 0; ox: 147; oy: 212
                    Item { visible: rig.back; Part { d: K.hairRear(g.look) } Tails { look: g.look; sway: g.sway } }
                    Item {
                        visible: !rig.back
                        Part { d: K.face() }
                        Item {   // features slide sideways when she turns her head
                            x: 11 * (g.p.fx || 0); y: 2 * Math.abs(g.p.fx || 0)
                            Part { d: K.cheeks() }
                            Item { visible: g.eyes === "" || g.eyes === "wide"
                                Part { d: K.sclera() }
                                Part { visible: g.eyes === ""; d: K.iris(false); transform: Translate { x: g.gaze.x + 3 * (g.p.fx || 0); y: g.gaze.y } }
                                Part { visible: g.eyes === "wide"; d: K.iris(true); transform: Translate { x: g.gaze.x; y: -1 } }
                                Part { d: K.lash() } }
                            Repeater { model: ["closed", "happy", "half", "angry", "dizzy", "heart", "star", "wink", "teary"]
                                Part { required property string modelData; visible: g.eyes === modelData; d: ({ b: K.B, s: K.eyes[modelData]() }) } }
                            Repeater { model: Object.keys(K.mouths)
                                Part { required property string modelData; visible: g.mouth === modelData; d: ({ b: K.M, s: K.mouths[modelData]() }) } }
                            Rectangle {   // bubble: bubblegum, or the sleepy one
                                visible: !!g.mv.gum; readonly property real q: g.mv.gum === "nap" ? .5 + .5 * Math.sin(g.t * 1.9) : (g.t % 2.6) / 2.2
                                width: q > 1 ? 0 : 12 + 46 * q; height: width; radius: width / 2; color: g.mv.gum === "nap" ? "#99c9ecff" : "#e6ff9ec4"; border { width: 3; color: g.mv.gum === "nap" ? "#c0ffffff" : "#e0709c" }
                                x: g.mv.gum === "nap" ? 160 : 147 - width / 2; y: g.mv.gum === "nap" ? 172 - height * .4 : 192 - height / 2
                            }
                            Repeater { model: g.mv.laptop ? 2 : 0     // nerd glasses for searching
                                Rectangle { required property int index; x: 82 + 74 * index; y: 126; width: 56; height: 54; radius: 26; color: "#30bfe6ff"; border { width: 7; color: "#1b1f2b" } } }
                        }
                        Item { visible: g.prop("head") === "phones"
                            Item { x: 44; y: 22; width: 206; height: 122; clip: true; Rectangle { width: 206; height: 260; radius: 100; color: "transparent"; border { width: 12; color: "#2b3340" } } }
                            Rectangle { x: 38; y: 126; width: 30; height: 54; radius: 13; color: g.look.c[0]; border { width: 4; color: "#2b3340" } }
                            Rectangle { x: 226; y: 126; width: 30; height: 54; radius: 13; color: g.look.c[0]; border { width: 4; color: "#2b3340" } }
                        }
                        Joint { a: g.sway * .1; ox: 147; oy: 60; x: 4 * (g.p.fx || 0); Part { d: K.hairFront(g.look) } }
                        Tails { look: g.look; sway: g.sway; visible: !!K.tailFront[g.look.hair] }
                        Glyph { text: g.prop("hat"); font.pixelSize: 105; x: 147 - width / 2; y: -62 }
                    }
                }
                Glyph { text: g.prop("front"); font.pixelSize: 84; x: 147 - width / 2; y: 236; scale: g.eaten }
                Glyph { text: g.prop("over"); font.pixelSize: g.move === "balloon" ? 110 : 165; x: g.move === "balloon" ? 190 : 147 - width / 2; y: g.move === "balloon" ? -30 : -150 }
                Item {   // a letter for you, held to her chest
                    visible: !!g.mv.letter; x: 100; y: 256; width: 94; height: 64
                    Rectangle { anchors.fill: parent; radius: 9; color: "#fffaf2"; border { width: 4; color: "#c98f86" } }
                    Rectangle { x: 11; y: 17; width: 42; height: 4; radius: 2; rotation: 32; color: "#c98f86" }
                    Rectangle { x: 41; y: 17; width: 42; height: 4; radius: 2; rotation: -32; color: "#c98f86" }
                    Part { d: ({ b: [32, 18, 30, 30], s: K.heart(47, 32, 9, "#ff6f86") }) }
                }
                Item {   // laptop, lid towards us; the light blinks with every key
                    visible: !!g.mv.laptop; x: 88; y: 262
                    Rectangle { width: 118; height: 74; radius: 9; color: Qt.lighter(g.look.c[0], 1.1); border { width: 4; color: Qt.darker(g.look.c[0], 1.6) } }
                    Rectangle { x: 48; y: 26; width: 22; height: 22; radius: 11; color: g.t - M.desk.at < .12 ? "#ff5a14" : "#ffffff" }
                    Rectangle { x: -8; y: 72; width: 134; height: 10; radius: 5; color: Qt.darker(g.look.c[0], 1.6) }
                }
                Joint { a: g.p.al || 0; ox: 111; oy: 241
                    Joint { a: g.p.fl || 0; ox: 97; oy: 281; Part { d: K.fore(g.look) }
                        Glyph { text: g.prop("L"); font.pixelSize: 70; x: 84 - width / 2; y: 330 - height / 2; rotation: -(g.p.al || 0) - (g.p.fl || 0) - (g.p.bd || 0) } }
                    Part { d: K.upper(g.look) } }
                Joint { a: -(g.p.ar || 0); ox: 183; oy: 241
                    Joint { a: -(g.p.fr || 0); ox: 197; oy: 281; Part { flip: true; d: K.fore(g.look) }
                        Glyph { text: g.prop("F"); font.pixelSize: 120; x: 206 - width / 2; y: 326 - height / 2; rotation: (g.p.ar || 0) + (g.p.fr || 0) - (g.p.bd || 0) }   // replaces the hand
                        Glyph { text: g.prop("R"); font.pixelSize: 76; x: 210 - width / 2; y: 332 - height / 2; scale: g.eaten; rotation: (g.p.ar || 0) + (g.p.fr || 0) - (g.p.bd || 0) } }
                    Part { flip: true; d: K.upper(g.look) } }
            }
        }
    }
    Repeater {   // every letter you type jumps out of her laptop
        id: pops; model: 5
        Text {
            id: pop
            required property int index
            property real q: 1
            property real side: 0
            function fly(ch) { text = ch; side = (M.desk.n % 2 ? 1 : -1) * (.7 + .3 * Math.random()); up.restart() }
            z: 5; visible: q < 1 && !!g.mv.laptop; opacity: Math.min(1, 2.5 * (1 - q)); rotation: 50 * side * q
            x: side * (14 + 40 * q) * Math.max(.6, g.k * 4) - width / 2; y: -150 * g.k - 26 * Math.sin(q * 2.2) - height / 2
            color: "white"; style: Text.Outline; styleColor: "#aa131a20"; textFormat: Text.PlainText
            font { family: "Space Grotesk"; pixelSize: 13; weight: Font.Bold }
            NumberAnimation { id: up; target: pop; property: "q"; from: 0; to: 1; duration: 650; easing.type: Easing.OutQuad }
        }
    }
    Repeater {   // floating glyphs
        model: g.mv.x ? 2 : 0
        Text {
            required property int index
            readonly property real q: ((g.t / 1.8) + index / 2) % 1
            readonly property bool lying: Math.abs(g.p.rot || 0) > 60
            text: g.mv.x === "z" ? "Z" : g.mv.x || ""
            color: "white"; style: g.mv.x === "z" || "♪♫…6 7".includes(g.mv.x) ? Text.Outline : Text.Normal; styleColor: "#66131a20"
            font { family: /[Z♪♫…67]/.test(text) ? "Space Grotesk" : "Noto Color Emoji"; pixelSize: Math.max(9, 48 * g.k); weight: Font.Bold }
            x: ((index ? 62 : 22) * g.k + Math.sin(q * 6) * 2) * 1.3 - width / 2 + (lying ? 150 * g.k * g.dir : 0)
            y: -((lying ? 190 : g.p.sit ? 380 : 440) + 60 * q) * g.k - height / 2
            opacity: Math.min(1, 4 * q, 3 * (1 - q))
        }
    }
}
