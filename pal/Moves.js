.pragma library
// f(t) returns a pose. Angles in degrees; al/ar raise the arms outward, fl/fr curl the forearms
// (+ up/outward, - in front of the belly). tl/tr/kl/kr thighs + knees, cr crouch 0..1, bd lean, hd head, y jump,
// rot whole body, sx/sy squash, e eyes, m mouth. p = [slot, glyph], x = floating glyphs.
var s = (t, T) => Math.sin(t * 2 * Math.PI / T), c = (t, T) => Math.cos(t * 2 * Math.PI / T), ab = Math.abs;
// hold food in the right hand and bring it to the mouth, chew, repeat
function eat(t, w) { var u = t % w / w, up = u < .3 ? Math.sin(u / .3 * Math.PI / 2) : u < .45 ? 1 : Math.max(0, 1 - (u - .45) * 4); return { ar: 42 + 34 * up, fr: 72 + 66 * up, al: 10, fl: -40, hd: 5 * up + 2 * s(t, .5) * (1 - up), e: up > .8 ? "closed" : u > .5 ? "happy" : "", m: up > .7 ? "oh" : t % .3 < .15 ? "chew" : "cat" } }
function step(t, T, a, lift, arm) { var q = s(t, T), r = c(t, T), up = Math.max(0, r), dn = Math.max(0, -r);
    return { tl: -a * q, tr: a * q, kl: up * a * .9, kr: dn * a * .9, ll: .2 * up, lr: .2 * dn, y: ab(r) * lift, sy: .03 * (ab(r) - .5), al: arm + 12 + q * arm, ar: arm + 12 - q * arm, fl: 18, fr: 18, bd: 2 + q * 2, hd: -q * 4, fx: .9 } }
var o = Object.assign;
var desk = { n: 0, at: -9, enter: -9, lost: false };
// ladder climb: one rung per half cycle. rise(t) is how far the body has been pulled up (cells), and the gripping hand
// drops by exactly that much relative to her, so on screen it stays put.
var RUNG = 146, BEAT = .4;
var ease = u => u - .75 * Math.sin(2 * Math.PI * u) / (2 * Math.PI);
function rise(t) { var n = t / BEAT, i = Math.floor(n); return RUNG * (i + ease(n - i)) }
function climbPose(t) {
    var n = t / BEAT, i = Math.floor(n), u = n - i, w = ease(u), R = i % 2 === 0, b = Math.sin(Math.PI * u);
    var arm = h => 65 + Math.asin(h / 86) * 180 / Math.PI, pull = arm(80 - RUNG * w) - 38 * b, reach = arm(-66 + RUNG * u) - 38 * b;   // elbows down, forearms up
    return { ar: R ? pull : reach, al: R ? reach : pull, fr: 78 * b, fl: 78 * b,
        ll: .34 * (R ? 1 - w : u), lr: .34 * (R ? u : 1 - w), tl: 9, tr: -9, bd: (R ? 5 : -5) * b, hd: (R ? -7 : 7) * b };
}
var moves = {
// ---- move
walk:    { g: 0, v: 55, f: t => step(t, .8, 13, 7, 10) },
run:     { g: 0, v: 125, f: t => { var w = step(t, .5, 24, 20, 0), q = s(t, .5), r = c(t, .5); return o(w, { ll: .34 * Math.max(0, r), lr: .34 * Math.max(0, -r), kl: 46 * Math.max(0, r), kr: -14 * Math.max(0, -r), al: 58 + 20 * q, ar: 58 - 20 * q, fl: 52 + 16 * r, fr: 52 - 16 * r, bd: 8 + 3 * q, hd: -5 - 6 * q, sy: .06 * (ab(r) - .5), fx: 1, e: t % 2 < 1.2 ? 'happy' : '', m: 'laugh' }) } },   // tippy-tappy: hands out, heels up, hair flying
sneak:   { g: 0, v: 28, f: t => o(step(t, 1.4, 12, 3, 0), { cr: .22, bd: 9, al: 40, fl: 110, ar: 40, fr: 110, e: "half", m: "flat" }) },
skip:    { g: 0, v: 90, f: t => o(step(t, .7, 20, 34, 30), { e: "happy", m: "laugh" }) },
moonwalk:{ g: 0, v: -45, f: t => o(step(t, 1.0, 14, 0, 12), { bd: -5, hd: 5, e: "half" }) },
hop:     { g: 0, d: .7, f: t => ({ al: 110, ar: 110, tl: 12, tr: -12, kl: -25, kr: 25, m: "laugh", y: 10 }) },
climb:   { g: 0, d: 2, back: 1, f: t => climbPose(t) },
hang:    { g: 0, d: 3, f: t => ({ al: 118, ar: 118, rot: 6 * s(t, 1.6), tl: 8 * s(t, 1.6), tr: 8 * s(t, 1.6), e: "wide", m: "oh" }) },
slide:   { g: 0, d: 1.6, f: t => ({ rot: -14, al: 100, ar: 80, tl: -20, tr: -26, kr: 10, e: "happy", m: "laugh", y: 2 * s(t, .2) }) },
parachute:{ g: 0, d: 3, p: ["over", "☂️"], f: t => ({ al: 116, ar: 116, rot: 7 * s(t, 2), tl: 8 * s(t, 1), tr: 8 * s(t, 1), m: "laugh" }) },
balloon: { g: 0, d: 4, p: ["over", "🎈"], f: t => ({ al: 12, ar: 116, y: 14 + 8 * s(t, 2), rot: 5 * s(t, 3), tl: 6 * s(t, 1.5), tr: -6 * s(t, 1.5), m: "laugh" }) },
suitcase:{ g: 0, v: 50, p: ["R", "🧳"], f: t => o(step(t, .9, 12, 5, 6), { ar: 4, bd: 4 }) },
// ---- idle
breathe: { g: 1, slow: 1, f: t => ({ sy: .008 * s(t, 3.2), al: 2 + 2 * s(t, 3.2), ar: 2 + 2 * s(t, 3.2), hd: 1.5 * s(t, 6.4), e: t % 3.7 < .16 ? "closed" : "" }) },
blink:   { g: 1, d: 1.2, f: t => ({ e: t % .4 < .16 ? "closed" : "", hd: 3 }) },
look:    { g: 1, d: 4, f: t => ({ hd: 9 * s(t, 4), bd: 3 * s(t, 4), e: ab(s(t, 4)) < .15 ? "closed" : "" }) },
stretch: { g: 1, d: 3, f: t => { var k = ab(s(t, 6)); return { al: 118 * k, ar: 118 * k, sy: .05 * k, e: k > .3 ? "closed" : "", m: k > .5 ? "oh" : "" } } },
yawn:    { g: 1, d: 2.8, f: t => { var k = ab(s(t, 5.6)); return { al: 75 * k, fl: 145 * k, hd: -8 * k, e: k > .2 ? "closed" : "half", m: k > .4 ? "oh" : "flat" } } },
hairflick:{ g: 1, d: 1.8, f: t => ({ ar: 100 + 25 * s(t, .9), fr: 95, hd: 10 * s(t, 1.8), e: "closed" }) },
foottap: { g: 1, d: 3, f: t => ({ tr: -5 - 5 * ab(s(t, .6)), kr: -4 * ab(s(t, .6)), al: 38, fl: -85, ar: 38, fr: -85, e: "half", m: "flat" }) },
spin:    { g: 1, d: 1.2, f: t => ({ turn: c(t, .6), al: 70, ar: 70, y: 8, e: "happy", m: "laugh" }) },
sit:     { g: 1, slow: 1, f: t => ({ sit: 1, tl: 7 * s(t, 1.7), tr: 7 * s(t + .6, 1.7), al: 12, ar: 12, hd: 2 * s(t, 3.4), e: t % 4 < .16 ? "closed" : "" }) },
lie:     { g: 1, d: 8, slow: 1, wide: 1, f: t => ({ rot: 90, x: -230, al: 120, fl: 40, ar: 20, tr: -14 + 8 * s(t, 1.4), hd: -8 }) },
read:    { g: 1, d: 10, slow: 1, p: ["front", "📖"], f: t => ({ sit: 1, al: 12, ar: 12, fl: -72, fr: -72, hd: 5 + 3 * s(t, 5), e: "half" }) },
tea:     { g: 1, d: 5, p: ["R", "☕"], f: t => { var k = ab(s(t, 5)); return { ar: 25 + 40 * k, fr: 60 + 78 * k, e: k > .6 ? "closed" : "", al: 6, x: 0 } }, x: "♨" },
// ---- feelings
wave:    { g: 2, d: 2.4, f: t => ({ ar: 100, fr: 22 + 26 * s(t, .5), hd: 5, e: "happy", m: "laugh" }) },
laugh:   { g: 2, d: 2, x: "✨", f: t => ({ al: 72, fl: 132, ar: 20, fr: -80, bd: 6 * s(t, .8), hd: 7 * s(t, .4), y: 4 * ab(s(t, .4)), sy: .025 * s(t, .2), e: "happy", m: "laugh" }) },
angry:   { g: 2, d: 2.4, x: "💢", f: t => ({ tl: 12 * ab(s(t, .7)), kl: -16 * ab(s(t, .7)), al: 32, fl: -78, ar: 32, fr: -78, bd: 2 * s(t, .2), e: "angry", m: "sad" }) },
cry:     { g: 2, d: 3, x: "💧", f: t => ({ al: 78, fl: 138 + 6 * s(t, .3), ar: 78, fr: 138 - 6 * s(t, .3), bd: 1.5 * s(t, .3), hd: 5, e: "closed", m: "sad" }) },
shy:     { g: 2, d: 3, f: t => ({ al: 6, ar: 6, fl: -88 + 5 * s(t, .5), fr: -88 - 5 * s(t, .5), hd: 10, bd: 4 * s(t, 1.5), tl: 5, tr: 5, e: "half" }) },
love:    { g: 2, d: 3, x: "❤️", f: t => ({ al: 72, fl: 130, ar: 72, fr: 130, bd: 4 * s(t, 1), sy: .02 * s(t, .5), e: "heart", m: "laugh" }) },
shocked: { g: 2, d: 1.6, x: "❗", f: t => ({ al: 95, ar: 95, fl: 50, fr: 50, y: Math.max(0, 40 * s(t, 1.6)), e: "wide", m: "oh" }) },
proud:   { g: 2, d: 2.6, x: "✨", f: t => ({ al: 40, fl: -88, ar: 40, fr: -88, hd: -7, bd: -4, sy: .015, e: "closed" }) },
dizzy:   { g: 2, d: 3, x: "💫", f: t => ({ hd: 10 * s(t, 1), bd: 6 * c(t, 1), al: 25, ar: 25, tl: 5 * s(t, 1), tr: 5 * s(t, 1), e: "dizzy", m: "oh" }) },
sulk:    { g: 2, d: 5, x: "…", f: t => ({ sit: 1, al: 8, ar: 8, fl: -95, fr: -95, hd: 13, bd: 5, e: "half", m: "sad" }) },
cheer:   { g: 2, d: 2.4, x: "🎉", f: t => ({ al: 108 + 15 * s(t, .4), ar: 108 - 15 * s(t, .4), y: 28 * ab(s(t, .8)), e: "happy", m: "laugh" }) },
facepalm:{ g: 2, d: 2.4, f: t => ({ ar: 82, fr: 142, hd: 9 + 2 * s(t, 1.2), bd: 3, e: "closed", m: "flat" }) },
// ---- PC reactions
envelope:{ g: 3, slow: 1, letter: 1, f: t => ({ al: 13, fl: -82, ar: 13, fr: -82, bd: 1.6 * s(t, 3.6), hd: 4 * s(t, 3.6), e: t % 6 > 5 ? "happy" : "" }) },   // hugs the letter, sways softly
phone:   { g: 3, d: 4, p: ["R", "📱"], f: t => ({ ar: 85, fr: 125, hd: 6, bd: 2 * s(t, 1.4), m: t % .5 < .25 ? "laugh" : "" }) },
danceA:  { g: 3, x: "♪", f: t => ({ bd: 7 * s(t, 1), hd: -6 * s(t, 1), al: 60 + 50 * s(t, 1), ar: 60 - 50 * s(t, 1), fl: 40, fr: 40, tl: 7 * s(t, 1), tr: 7 * s(t, 1), y: 8 * ab(s(t, 1)), e: "happy", m: "laugh" }) },
danceB:  { g: 3, x: "♫", f: t => ({ al: 30 + 100 * (s(t, 1) > 0), fl: -60 + 90 * (s(t, 1) > 0), ar: 130 - 100 * (s(t, 1) > 0), fr: 30 - 90 * (s(t, 1) > 0), cr: .07 + .07 * s(t, .5), bd: 5 * s(t, 2), e: "closed" }) },
nod:     { g: 3, x: "♪", p: ["head", "phones"], f: t => ({ hd: 6 * s(t, .9), sy: .01 * s(t, .45), al: 5, ar: 5, tr: -4 * ab(s(t, .9)), e: "closed" }) },
type:    { g: 3, d: 9, p: ["front", "💻"], f: t => ({ sit: 1, al: 9, ar: 9, fl: -78 + 7 * s(t, .25), fr: -78 - 7 * s(t, .25), hd: 5, e: t % 3 < .15 ? "closed" : "half" }) },
sweat:   { g: 3, d: 4, x: "💦", f: t => ({ ar: 80, fr: 120 + 20 * s(t, .3), al: 10, cr: .05, bd: 3, hd: 5 * s(t, 2), e: "half", m: "oh" }) },
hungry:  { g: 3, d: 5, x: "🪫", slow: 1, f: t => ({ sit: 1, al: 5, ar: 5, fl: -85, fr: -85, hd: 10 + 3 * s(t, 3), e: "half", m: "sad" }) },
plug:    { g: 3, d: 3, x: "⚡", p: ["R", "🔌"], f: t => ({ ar: 108, fr: 10, al: 108, fl: 10, y: 14 * ab(s(t, .6)), e: "happy", m: "laugh" }) },
umbrella:{ g: 3, d: 5, x: "📡", slow: 1, p: ["over", "☂️"], f: t => ({ ar: 108, fr: 30, al: 6, hd: 5 * s(t, 4), e: "half", m: "sad" }) },
camera:  { g: 3, d: 2, x: "✨", p: ["R", "📸"], f: t => ({ ar: 78, fr: 128, al: 78, fl: 128, cr: .1, e: "closed" }) },
director:{ g: 3, d: 5, p: ["R", "🎬"], f: t => ({ ar: 65 + 8 * s(t, 1), fr: 50, al: 40, fl: -85, hd: 3 }) },
// ---- mischief and care
chase:   { g: 4, v: 130, f: t => o(step(t, .5, 22, 12, 0), { al: 95, fl: 25, ar: 95, fr: 25, e: "happy", m: "laugh" }) },
peek:    { g: 4, d: 3, f: t => ({ rot: 16 * ab(s(t, 6)), hd: 8, al: 60, fl: 90, ar: 5, e: t % 1.5 < .15 ? "closed" : "wide" }) },
push:    { g: 4, d: 3, x: "💢", f: t => o(step(t, .8, 12, 2, 0), { bd: 14, ar: 80, fr: 10, al: 20, fl: -110, e: "angry", m: "flat" }) },
sweep:   { g: 4, d: 4, p: ["R", "🧹"], f: t => ({ ar: 28 + 18 * s(t, .9), fr: 0, al: 8, fl: -80, bd: 6 * s(t, .9), m: "" }) },
water:   { g: 4, d: 6, p: ["R", "🥤"], f: t => ({ ar: 90, fr: 60 + 10 * s(t, .8), al: 10, hd: 4, e: "happy", m: "laugh" }) },
headpat: { g: 4, d: 2, x: "❤️", f: t => ({ hd: 7 * s(t, .8), sy: -.03 + .02 * s(t, .4), al: 10, ar: 10, e: "happy" }) },
snack:   { g: 4, d: 4, p: ["R", "🍪"], f: t => ({ ar: 62, fr: 138 + 6 * s(t, .4), al: 8, m: t % .4 < .2 ? "oh" : "", e: "happy" }) },
bedtime: { g: 4, slow: 1, x: "z", f: t => ({ sit: 1, al: 5, ar: 5, fl: -85, fr: -85, hd: 10 + 3 * s(t, 4), sy: .01 * s(t, 4), e: "closed" }) },
// ---- revenge: drag her window and see
tumble:  { g: 7, d: 3, x: "❗", f: t => ({ rot: 32 * s(t, .7), al: 95 + 30 * s(t, .24), ar: 95 - 30 * s(t, .24), fl: 30, fr: 30, tl: 24 * s(t, .3), tr: -24 * s(t, .3), kl: -20, kr: 20, e: "wide", m: "oh" }) },
flip:    { g: 7, d: 2.8, x: "💢", p: ["F", "🖕🏻"], f: t => { var k = Math.min(1, t / .35); return { ar: 96 * k, fr: 38 * k + 5 * s(t, .3), al: 34, fl: -84, bd: -4 + 1.5 * s(t, .3), hd: 5, e: "angry", m: t % .5 < .28 ? "oh" : "flat" } } },
// ---- your keys drive her: desk is filled in by Girl.key()
search:  { g: 7, laptop: 1, f: t => {
    var d = t - desk.at, hit = desk.n ? Math.max(0, 1 - d / .16) : 0, L = desk.n % 2, slam = Math.max(0, 1 - (t - desk.enter) / .7);
    if (slam > 0) { var up = slam > .55 ? 1 : 0;      // Enter: both hands up, then SLAM
        return { sit: 1, al: up ? 120 : 9, ar: up ? 120 : 9, fl: up ? 20 : -66, fr: up ? 20 : -66, bd: up ? -8 : 9, hd: up ? -8 : 8, sy: up ? .05 : -.05, e: "happy", m: "laugh" } }
    if (!desk.n || d > 2.5) return { sit: 1, al: 9, fl: -78, ar: 66 + 3 * s(t, .5), fr: 142 + 6 * s(t, .5), hd: 9 * s(t, 3), bd: 3, e: t % 2.2 < .16 ? "closed" : desk.lost ? "half" : "", m: desk.lost ? "sad" : "" };   // chin scratch
    return { sit: 1, al: 9 + 22 * hit * L, ar: 9 + 22 * hit * (1 - L), fl: -80 + 30 * hit * L, fr: -80 + 30 * hit * (1 - L), bd: 5 + 3 * hit * (L ? 1 : -1), hd: 7 + 5 * hit, sy: -.02 * hit, e: desk.lost ? "half" : "wide", m: desk.lost ? "sad" : hit > .4 ? "oh" : "flat" } } },
mail:    { g: 7, d: 2.6, letter: 1, f: t => ({ al: 13, fl: -82, ar: 13, fr: -82, y: 7 * ab(s(t, .9)), hd: 5 * s(t, 1.8), e: "happy", m: "laugh" }) },
// ---- gen z pack
dab:     { g: 6, d: 1.8, f: t => ({ al: 105, fl: -6, ar: 80, fr: 128, hd: 16, bd: 9, e: "closed", m: "flat" }) },
floss:   { g: 6, d: 4, x: "🔥", f: t => { var q = s(t, .55); return { al: 38 + 34 * q, ar: 38 - 34 * q, bd: -8 * q, tl: 8 * q, tr: 8 * q, hd: 5 * q, e: "happy", m: "laugh" } } },
griddy:  { g: 6, d: 4, x: "🎶", f: t => { var q = s(t, .6); return { al: 60 + 25 * q, fl: 118, ar: 60 - 25 * q, fr: 118, tl: 16 * Math.max(0, q), tr: -16 * Math.max(0, -q), y: 12 * ab(q), bd: 5 * q, e: "half", m: "laugh" } } },
sixseven:{ g: 6, d: 3, x: "6 7", f: t => ({ al: 42 + 22 * s(t, .7), fl: 58, ar: 42 - 22 * s(t, .7), fr: 58, hd: 5 * s(t, .7), e: "half", m: "laugh" }) },
slay:    { g: 6, d: 2.6, x: "💅", f: t => ({ ar: 92, fr: 62 + 14 * s(t, .8), al: 40, fl: -88, bd: -6, hd: 9, e: "closed" }) },
aura:    { g: 6, d: 3, x: "✨", f: t => ({ al: 30 + 6 * s(t, 1.5), ar: 30 + 6 * s(t, 1.5), y: 18 + 8 * s(t, 1.5), hd: -6, e: "closed", m: "flat" }) },
bruh:    { g: 6, d: 2.4, x: "💀", f: t => ({ hd: 8 * Math.min(1, t * 2), al: 3, ar: 3, e: "half", m: "flat" }) },
lockin:  { g: 6, d: 3, x: "🔒", f: t => ({ al: 74, fl: 140, ar: 74, fr: 140, hd: 3 * s(t, 1.5), cr: .05, e: "angry", m: "flat" }) },
sideeye: { g: 6, d: 2.8, x: "🤨", f: t => ({ hd: -9, bd: 5, al: 34, fl: -82, ar: 34, fr: -82, e: "half", m: "flat" }) },
mewing:  { g: 6, d: 2.6, x: "🤫", f: t => ({ ar: 66, fr: 142, al: 5, hd: -8, e: t % 1.3 < .15 ? "closed" : "half", m: "flat" }) },
cooked:  { g: 6, d: 3, x: "💀", f: t => ({ al: 90 + 5 * s(t, .2), fl: 85, ar: 90 - 5 * s(t, .2), fr: 85, hd: 5 * s(t, .4), e: "dizzy", m: "oh" }) },
cook:    { g: 6, d: 4, x: "🔥", p: ["R", "🍳"], f: t => ({ ar: 52 + 10 * s(t, .5), fr: 42, al: 38, fl: -85, bd: 3 * s(t, 1), e: "half", m: "laugh" }) },
rizz:    { g: 6, d: 2.6, x: "🌹", f: t => ({ ar: 98, fr: 88 + 8 * s(t, 1), al: 36, fl: -80, hd: 11, bd: -5, e: "half", m: "laugh" }) },
salute:  { g: 6, d: 2, x: "🫡", f: t => ({ ar: 100, fr: 104, al: 0, sy: .01, e: "", m: "flat" }) },
gossip:  { g: 6, d: 3, x: "🍵", f: t => ({ ar: 80, fr: 130, bd: 8, hd: 7 + 2 * s(t, .6), al: 6, e: t % 1 < .5 ? "wide" : "half", m: t % .4 < .2 ? "oh" : "laugh" }) },
npc:     { g: 6, d: 4, x: "…", f: t => { var q = Math.floor(t / .8) % 2; return { hd: q ? 9 : -9, bd: q ? 3 : -3, al: q ? 30 : 5, ar: q ? 5 : 30, e: "", m: "flat" } } },
delulu:  { g: 6, d: 3.4, x: "💖", f: t => ({ al: 70, fl: 134, ar: 70, fr: 134, hd: 8 * s(t, 1.7), bd: 5 * s(t, 1.7), y: 6 * ab(s(t, .8)), e: "heart", m: "laugh" }) },
// ---- extra: original clip sheets
sleep:   { g: 5, slow: 1, wide: 1, x: "z", gum: "nap", f: t => ({ rot: 84, x: -230, y: 8, al: 88, fl: 96, ar: 14, fr: -60, tl: -16, kl: 26, tr: -8, kr: 14, hd: -6 + 1.5 * s(t, 4), sy: .012 * s(t, 4), e: "closed", m: t % 4 < 2 ? "oh" : "smile" }) },
rub:     { g: 5, d: 2.6, f: t => ({ al: 74, fl: 134 + 7 * s(t, .4), ar: 74, fr: 134 - 7 * s(t, .4), hd: 5 * s(t, .8), e: "closed", m: "pout" }) },
think:   { g: 5, d: 4, x: "💭", f: t => ({ ar: 64, fr: 138 + 4 * s(t, 1), al: 20, fl: -92, hd: 8 + 3 * s(t, 3), fx: -.6, m: "cat" }) },
// ---- v7: snacks (every bite makes it smaller)
icecream: { g: 8, d: 10, bite: 1, food: 1, p: ["R", "🍦"], f: t => eat(t, 1.0) },
donut: { g: 8, d: 10, bite: 1, food: 1, p: ["R", "🍩"], f: t => eat(t, 1.0) },
cookie: { g: 8, d: 10, bite: 1, food: 1, p: ["R", "🍪"], f: t => eat(t, 1.0) },
watermelon: { g: 8, d: 10, bite: 1, food: 1, p: ["R", "🍉"], f: t => eat(t, 1.0) },
lolly: { g: 8, d: 10, bite: 1, food: 1, p: ["R", "🍭"], f: t => eat(t, 1.0) },
pizza: { g: 8, d: 10, bite: 1, food: 1, p: ["R", "🍕"], f: t => eat(t, 1.0) },
cake: { g: 8, d: 10, bite: 1, food: 1, p: ["R", "🧁"], f: t => eat(t, 1.0) },
mango: { g: 8, d: 10, bite: 1, food: 1, p: ["R", "🥭"], f: t => eat(t, 1.0) },
samosa: { g: 8, d: 10, bite: 1, food: 1, p: ["R", "🥟"], f: t => eat(t, 1.0) },
choco: { g: 8, d: 10, bite: 1, food: 1, p: ["R", "🍫"], f: t => eat(t, 1.0) },
fries: { g: 8, d: 10, bite: 1, food: 1, p: ["R", "🍟"], f: t => eat(t, 1.0) },
strawberry: { g: 8, d: 10, bite: 1, food: 1, p: ["R", "🍓"], f: t => eat(t, 1.0) },
corn: { g: 8, d: 10, bite: 1, food: 1, p: ["R", "🌽"], f: t => eat(t, 1.0) },
mithai: { g: 8, d: 10, bite: 1, food: 1, p: ["R", "🍡"], f: t => eat(t, 1.0) },
boba:    { g: 8, d: 7, food: 1, p: ["R", "🧋"], f: t => ({ ar: 64, fr: 126 + 3 * s(t, .5), al: 12, fl: -50, hd: 3, sy: .012 * s(t, .5), e: "happy", m: t % .5 < .25 ? "oh" : "pout" }) },
juice:   { g: 8, d: 6, food: 1, p: ["R", "🧃"], f: t => ({ ar: 64, fr: 128, al: 64, fl: 128, hd: 4 * s(t, 3), fx: s(t, 3), m: "pout" }) },
ramen:   { g: 8, d: 9, food: 1, x: "♨", p: ["front", "🍜"], f: t => ({ al: 14, fl: -70, ar: 40 + 34 * ab(s(t, 1.8)), fr: 20 + 110 * ab(s(t, 1.8)), hd: 8, bd: 3, e: "happy", m: t % .3 < .15 ? "oh" : "chew" }) },
popcorn: { g: 8, d: 9, food: 1, p: ["front", "🍿"], f: t => { var k = ab(s(t, 1)); return { al: 12, fl: -72, ar: 18 + 56 * k, fr: -40 + 176 * k, e: "wide", fx: .5 * s(t, 5), m: k > .85 ? "oh" : t % .3 < .15 ? "chew" : "cat" } } },
// ---- naughty
tongue:  { g: 8, d: 2.6, naughty: 1, f: t => ({ al: 74, fl: 118 + 8 * s(t, .3), ar: 74, fr: 118 - 8 * s(t, .3), bd: 5, hd: 9 * s(t, .8), e: "wink", m: "tongue" }) },
raspberry:{ g: 8, d: 2.4, naughty: 1, x: "💨", f: t => ({ al: 30, fl: -80, ar: 30, fr: -80, bd: 9, hd: 3 * s(t, .12), e: "closed", m: "tongue" }) },
peekaboo:{ g: 8, d: 3.6, naughty: 1, f: t => { var h = t % 1.8 < 1; return { al: h ? 80 : 112, fl: h ? 128 : 40, ar: h ? 80 : 112, fr: h ? 128 : 40, y: h ? 0 : 12, hd: h ? 6 : -4, e: h ? "closed" : "star", m: h ? "cat" : "laugh" } } },
boo:     { g: 8, d: 2.6, naughty: 1, x: "👻", f: t => ({ al: 100 + 8 * s(t, .2), fl: 35, ar: 100 - 8 * s(t, .2), fr: 35, y: 26 * ab(s(t, 1.3)), e: "wide", m: "laugh" }) },
tantrum: { g: 8, d: 3, naughty: 1, x: "💢", f: t => ({ al: 60 + 45 * s(t, .25), ar: 60 - 45 * s(t, .25), fl: -30, fr: -30, ll: .22 * Math.max(0, s(t, .3)), lr: .22 * Math.max(0, -s(t, .3)), bd: 5 * s(t, .5), hd: 8 * s(t, .5), e: "closed", m: "wail" }) },
crocodile:{ g: 8, d: 3.6, naughty: 1, x: "💧", f: t => ({ al: 72, fl: 134, ar: t % 1.8 < 1.2 ? 72 : 30, fr: t % 1.8 < 1.2 ? 134 : 20, hd: 6, bd: 2 * s(t, .3), e: t % 1.8 < 1.2 ? "teary" : "wink", m: t % 1.8 < 1.2 ? "wail" : "cat" }) },
bubblegum:{ g: 8, d: 7, naughty: 1, gum: "pink", f: t => ({ al: 12, fl: -84, ar: 12, fr: -84, hd: 4 * s(t, 2.6), y: t % 2.6 > 2.2 ? 8 : 0, e: t % 2.6 > 2.2 ? "wide" : "half", m: t % 2.6 > 2.2 ? "oh" : "pout" }) },
plane:   { g: 8, d: 3, naughty: 1, p: ["R", "✈️"], f: t => { var u = t % 1.5; return { ar: u < .9 ? 88 + 14 * s(t, .5) : 60, fr: u < .9 ? 70 : -10, bd: u < .9 ? -5 : 8, fx: .8, e: "", m: "tongue" } } },
crayon:  { g: 8, d: 6, naughty: 1, p: ["R", "🖍️"], f: t => ({ ar: 66 + 16 * s(t, .7), fr: 30 + 24 * c(t, .5), al: 14, fl: -80, hd: 5 * s(t, 1.4), fx: .8, m: "tongue" }) },
sneaky:  { g: 8, d: 3.4, naughty: 1, f: t => ({ al: 26, fl: -100 + 9 * s(t, .3), ar: 26, fr: -100 - 9 * s(t, .3), bd: 6, hd: 4 * s(t, .3), cr: .05, fx: s(t, 1.7), e: "half", m: "cat" }) },
kickfeet:{ g: 8, d: 5, naughty: 1, kick: 24, f: t => ({ sit: 1, tl: 20 * s(t, .6), tr: -20 * s(t, .6), al: 18, ar: 18, hd: 6 * s(t, 1.2), bd: -3, e: "happy", m: "laugh" }) },
nono:    { g: 8, d: 2.2, naughty: 1, f: t => ({ al: 24, fl: -86, ar: 24, fr: -86, hd: 3, fx: 1.3 * s(t, .5), e: "closed", m: "pout" }) },
spotlight:{ g: 8, d: 3, naughty: 1, x: "🌟", p: ["R", "🎤"], f: t => ({ ar: 58, fr: 128, al: 70 + 30 * s(t, 1.5), fl: 30, bd: 5 * s(t, 1), hd: -6 * s(t, 1), e: "closed", m: t % .6 < .35 ? "laugh" : "oh" }) },
// ---- playing
twirl:   { g: 8, d: 2, x: "✨", f: t => ({ turn: c(t, 1), al: 74, fl: 24, ar: 74, fr: 24, y: 6, lr: .16, e: "happy", m: "laugh" }) },
ballet:  { g: 8, d: 3.4, st: 1, x: "🩰", f: t => ({ al: 128, fl: 34, ar: 128, fr: 34, lr: .3, tr: -26, y: 8 + 3 * s(t, .8), turn: c(t, 1.7), e: "closed" }) },
jumprope:{ g: 8, d: 4, st: 1, x: "➰", f: t => ({ al: 44 + 9 * s(t, .3), fl: 34, ar: 44 + 9 * s(t, .3), fr: 34, y: 34 * ab(s(t, 1.0)), ll: .14 * ab(s(t, 1)), lr: .14 * ab(s(t, 1)), e: "happy", m: "laugh" }) },
hopscotch:{ g: 8, d: 4, st: 1, f: t => { var i = Math.floor(t / .5) % 2; return { ll: i ? .3 : 0, lr: i ? 0 : .3, y: 26 * ab(s(t, 1)), al: 66 + 10 * s(t, 1), ar: 66 - 10 * s(t, 1), fl: 30, fr: 30, bd: i ? 5 : -5, m: "tongue" } } },
cartwheel:{ g: 8, d: 1.3, st: 1, f: t => ({ rot: 0, turn: c(t, .65), al: 140, ar: 140, tl: 28, tr: -28, y: 34 * ab(s(t, 1.3)), e: "happy", m: "laugh" }) },
hula:    { g: 8, d: 4, p: ["front", "⭕"], f: t => ({ al: 104, fl: 30, ar: 104, fr: 30, bd: 8 * s(t, .7), hd: -8 * s(t, .7), tl: 5 * s(t, .7), tr: 5 * s(t, .7), e: "happy", m: "laugh" }) },
yoyo:    { g: 8, d: 4, p: ["R", "🪀"], f: t => ({ ar: 44 + 26 * ab(s(t, 1)), fr: 20, al: 20, fl: -84, hd: 4, fx: .8, m: "cat" }) },
bubbles: { g: 8, d: 5, x: "🫧", f: t => ({ ar: 62, fr: 124, al: 14, fl: -60, hd: -5, fx: .5, m: t % 2 < 1.3 ? "oh" : "laugh", e: t % 2 < 1.3 ? "" : "star" }) },
kite:    { g: 8, d: 6, x: "🍃", p: ["over", "🪁"], f: t => ({ ar: 118 + 6 * s(t, 1), fr: 14, al: 40, fl: 30, bd: -5 + 3 * s(t, 2), hd: -8, e: "star", m: "laugh" }) },
guitar:  { g: 8, d: 5, x: "♪", p: ["front", "🎸"], f: t => ({ al: 58, fl: -40, ar: 16 + 12 * s(t, .25), fr: -74, bd: 6 * s(t, 1), hd: 10 * s(t, .5), e: "closed", m: "tongue" }) },
teddy:   { g: 8, d: 7, x: "💗", p: ["front", "🧸"], f: t => ({ al: 14, fl: -84, ar: 14, fr: -84, bd: 5 * s(t, 1.6), hd: 8 + 3 * s(t, 1.6), e: "happy", m: "cat" }) },
gamer:   { g: 8, d: 9, p: ["front", "🎮"], f: t => ({ sit: 1, al: 14, fl: -76 + 5 * s(t, .2), ar: 14, fr: -76 - 5 * s(t, .27), bd: 7 * s(t, 1.3), hd: 6, e: t % 4 > 3 ? "star" : "angry", m: t % 4 > 3 ? "laugh" : "tongue" }) },
superhero:{ g: 8, d: 3, x: "💥", f: t => ({ ar: 138, fr: 8, al: 38, fl: -88, bd: -4, y: 6 * ab(s(t, 1)), lr: .12, e: "star", m: "laugh" }) },
balloonpop:{ g: 8, d: 3, p: ["R", "🎈"], x: "❗", f: t => { var q = t % 3 > 1.8; return { ar: q ? 96 : 100, fr: 34, al: q ? 96 : 12, fl: 34, y: q ? 16 * ab(s(t, .6)) : 0, e: q ? "wide" : "happy", m: q ? "oh" : "laugh" } } },
pompoms: { g: 8, d: 3, x: "🎊", f: t => ({ al: 80 + 50 * s(t, .5), ar: 80 - 50 * s(t, .5), fl: 20, fr: 20, y: 18 * ab(s(t, .5)), lr: .16 * Math.max(0, s(t, 1)), ll: .16 * Math.max(0, -s(t, 1)), e: "happy", m: "laugh" }) },
// ---- busy little worker
write:   { g: 8, d: 8, work: 1, p: ["R", "✏️"], p2: ["L", "📒"], f: t => ({ sit: 1, al: 26, fl: -76, ar: 20 + 5 * s(t, .3), fr: -56 + 7 * s(t, .45), hd: 9, m: "tongue" }) },
paint:   { g: 8, d: 7, work: 1, p: ["R", "🖌️"], p2: ["L", "🎨"], f: t => ({ al: 28, fl: -66, ar: 74 + 14 * s(t, 1.1), fr: 34 + 14 * c(t, .7), hd: 6 * s(t, 2.2), fx: .7, m: "cat" }) },
clipboard:{ g: 8, d: 5, work: 1, p: ["L", "📋"], p2: ["R", "🖊️"], f: t => ({ al: 34, fl: -78, ar: 26 + 5 * s(t, .5), fr: -58, hd: 6, bd: 2, fx: -.5, e: t % 2 < 1 ? "half" : "", m: "pout" }) },
bossy:   { g: 8, d: 3, work: 1, p: ["R", "📣"], f: t => ({ ar: 76, fr: 96, al: 38, fl: -88, bd: 5, hd: 3 * s(t, .3), fx: .8, e: "angry", m: "wail" }) },
eureka:  { g: 8, d: 2.6, work: 1, x: "💡", f: t => ({ ar: 124, fr: 14, al: 34, fl: -84, y: 16 * ab(s(t, .9)), e: "star", m: "laugh" }) },
coffee:  { g: 8, d: 6, work: 1, x: "♨", p: ["front", "☕"], f: t => { var k = ab(s(t, 4)); return { al: 16 + 40 * k, fl: -76 + 190 * k, ar: 16 + 40 * k, fr: -76 + 190 * k, hd: 4, e: k > .5 ? "closed" : "half", m: "cat" } } },
// ---- soft and girly
brushhair:{ g: 8, d: 5, p: ["R", "🪮"], f: t => ({ ar: 92 + 16 * s(t, 1.1), fr: 92, al: 12, fl: -60, hd: 9 + 3 * s(t, 1.1), e: "closed" }) },
mirror:  { g: 8, d: 5, x: "✨", p: ["R", "🪞"], f: t => ({ ar: 70, fr: 84, al: 62, fl: 132 + 6 * s(t, .8), hd: 8 * s(t, 2.4), fx: .8, e: t % 2.4 > 1.6 ? "wink" : "", m: "cat" }) },
lipbalm: { g: 8, d: 3.4, p: ["R", "💄"], f: t => ({ ar: 64, fr: 128 + 5 * s(t, .5), al: 12, hd: 4, e: "half", m: t % .8 < .5 ? "oh" : "pout" }) },
showoff: { g: 8, d: 5, x: "✨", f: t => t < 1 ? { turn: c(t, 1), al: 60, ar: 60, fl: 26, fr: 26, y: 8, e: "happy", m: "laugh" } : t < 3 ? { al: 38, fl: -88, ar: 98, fr: 62 + 6 * s(t, .8), bd: -5, hd: 8, lr: .08, e: "wink", m: "cat" } : { al: 34, fl: 24, ar: 34, fr: 24, cr: .1 * ab(s(t, 2)), bd: 3, hd: 9 * s(t, 2), lr: .06, e: "happy" } },
poof:    { g: 8, d: 1, x: "✨", f: t => ({ turn: c(t, .32), al: 100, ar: 100, fl: 30, fr: 30, y: 14, sy: .06, e: "closed", m: "laugh" }) },
curtsy:  { g: 8, d: 2.4, f: t => ({ al: 36, fl: 20, ar: 36, fr: 20, cr: .13 * ab(s(t, 2.4)), hd: 10 * ab(s(t, 2.4)), lr: .1, e: "closed" }) },
hugself: { g: 8, d: 4, x: "💗", f: t => ({ al: 4, fl: -104, ar: 4, fr: -104, bd: 6 * s(t, 2), hd: 8 * s(t, 2), e: "happy", m: "cat" }) },
petcat:  { g: 8, d: 6, x: "💕", p: ["side", "🐈"], f: t => ({ sit: 1, ar: 52 + 9 * s(t, .8), fr: 6, al: 10, bd: 7, hd: 8, fx: 1, e: "happy", m: "cat" }) },
plant:   { g: 8, d: 5, p: ["side", "🪴"], x: "💧", f: t => ({ ar: 70 + 5 * s(t, 1), fr: 12, al: 14, bd: 6, hd: 6, fx: 1, m: "smile" }) },
starry:  { g: 8, d: 6, slow: 1, x: "⭐", f: t => ({ sit: 1, al: 22, ar: 22, bd: -5, hd: -9 + 2 * s(t, 5), e: "star", m: "oh" }) },
flowercrown:{ g: 8, d: 5, p: ["hat", "💐"], f: t => ({ al: 118, fl: 58, ar: 118, fr: 58, hd: 6 * s(t, 2), e: "happy", m: "cat" }) },
sneeze:  { g: 8, d: 2.4, x: "💨", f: t => t < 1.3 ? { hd: -9 * t, bd: -4 * t, al: 40 * t, fl: 80 * t, e: "closed", m: "oh" } : { hd: 14, bd: 14, al: 60, fl: 120, y: 6, e: "closed", m: "wail" } },
hiccup:  { g: 8, d: 3, x: "❕", f: t => { var k = t % 1 < .16 ? 1 : 0; return { y: 14 * k, sy: .06 * k, al: 10 + 24 * k, ar: 64, fr: 130, e: k ? "wide" : "", m: k ? "oh" : "pout" } } },
clap:    { g: 8, d: 2.4, x: "👏", f: t => { var k = ab(s(t, .4)); return { al: 34, fl: -64 - 34 * k, ar: 34, fr: -64 - 34 * k, y: 6 * k, e: "happy", m: "laugh" } } },
shiver:  { g: 8, d: 3, x: "❄️", f: t => ({ al: 5, fl: -100, ar: 5, fr: -100, bd: 1.6 * s(t, .09), cr: .05, e: "closed", m: "wail" }) },
// ---- sleepy
nap:     { g: 8, slow: 1, x: "z", gum: "nap", f: t => { var u = t % 6, h = u < 5.4 ? 4 + 2.2 * u : 16 - 20 * (u - 5.4); return { sit: 1, al: 6, ar: 6, fl: -84, fr: -84, hd: h, bd: h * .35, sy: .012 * s(t, 3.3), e: "closed", m: u < 5.4 ? "oh" : "flat" } } },
startle: { g: 8, d: 2.2, x: "❗", f: t => t < .8 ? { al: 100, fl: 40, ar: 100, fr: 40, y: 26 * ab(s(t, .8)), e: "wide", m: "oh" } : { al: 14, fl: -76 + 8 * s(t, .2), ar: 14, fr: -76 - 8 * s(t, .2), hd: 9 * s(t, .7), fx: s(t, .7), e: "", m: "flat" } }
};
var keys = ["al", "ar", "fl", "fr", "tl", "tr", "kl", "kr", "hd", "bd", "cr", "y", "rot", "sx", "sy", "sit", "ll", "lr", "fx", "x"];
