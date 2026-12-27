.pragma library
.import "Palettes.js" as P
// Her body, hair and wardrobe, drawn from scratch as small SVGs in "cell" space: feet at (147,468), centre line x = 147.
// A look = { hair, hc, fit, acc, c:[main, second, light, dark, extra] }. Same number -> same look.
var hairs = ["bob", "long", "twintails", "ponytail", "buns", "braids", "curly pigtails", "waves", "half-up bun"];
var fits = ["pinafore", "hoodie", "dungarees", "sailor", "berry dress", "knit sweater", "pajamas", "raincoat", "cardigan", "kurti", "star tee", "ruffle dress"];
var accs = ["bow", "flower", "beret", "cat ears", "star clips", "ribbon band", "crown", "strawberry", "two bows", "clips"];
var hairCols = ["#7d4a5c", "#6b4436", "#4b3a56", "#a8694a", "#d98a9c", "#8f7bb5", "#54496b", "#c98d5a", "#3f3a4d"];

function rgb(h) { return [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)) }
function mix(a, b, t) { var x = rgb(a), y = rgb(b); return "#" + x.map((v, i) => Math.round(v + (y[i] - v) * t).toString(16).padStart(2, "0")).join("") }
function dk(c, t) { return mix(c, "#2a1530", t) }
function lt(c, t) { return mix(c, "#ffffff", t) }
function lum(c) { var v = rgb(c); return (v[0] * .3 + v[1] * .59 + v[2] * .11) / 255 }
function look(n) {
    var s = (n * 7919 + 13) % 100003, r = () => (s = (s * 9301 + 49297) % 233280) / 233280, i = a => a[Math.floor(r() * a.length)]; r(); r();
    var c = i(P.all).slice(), k = Math.floor(r() * fits.length);
    if (Math.abs(lum(c[0]) - lum(c[1])) < .08) c[1] = lum(c[0]) > .6 ? dk(c[1], .28) : lt(c[1], .35);     // keep the two cloths apart
    if (lum(c[3]) > .5) c[3] = dk(c[3], .55);
    return { n: n, hair: Math.floor(r() * hairs.length), hc: i(hairCols), fit: k, acc: Math.floor(r() * accs.length), bang: Math.floor(r() * 3), c: c };
}
function title(l) { return hairs[l.hair] + " + " + fits[l.fit] }

var SKIN = "#ffe3d3", SKD = "#e9b5a3", INK = "#3b2433";
function uri(b, body, defs) { return "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="' + b.join(" ") + '" width="' + b[2] + '" height="' + b[3] + '"><defs>' + (defs || "") + "</defs>" + body + "</svg>") }
function path(d, f, st, w) { return '<path d="' + d + '" fill="' + (f || "none") + '"' + (st ? ' stroke="' + st + '" stroke-width="' + (w || 3) + '" stroke-linejoin="round" stroke-linecap="round"' : "") + "/>" }
function el(x, y, rx, ry, f, st, w) { return '<ellipse cx="' + x + '" cy="' + y + '" rx="' + rx + '" ry="' + ry + '" fill="' + f + '"' + (st ? ' stroke="' + st + '" stroke-width="' + (w || 3) + '"' : "") + "/>" }
function flip(s) { return '<g transform="translate(294 0) scale(-1 1)">' + s + "</g>" }
function both(s) { return s + flip(s) }
function grad(id, a, b, x) { return '<linearGradient id="' + id + '" x1="0" y1="0" x2="' + (x || 0) + '" y2="1"><stop offset="0" stop-color="' + a + '"/><stop offset="1" stop-color="' + b + '"/></linearGradient>' }
function limb(x1, y1, x2, y2, w, c, line, open) { var d = "M" + x1 + " " + y1 + " L", q = open ? .8 : 1; return path(d + (x1 + (x2 - x1) * q) + " " + (y1 + (y2 - y1) * q), "", line || dk(c, .32), w + 5) + path(d + x2 + " " + y2, "", c, w) }     // open: no outline across the joint
function star(x, y, r, c, st) { var d = ""; for (var i = 0; i < 10; i++) { var a = -Math.PI / 2 + i * Math.PI / 5, q = i % 2 ? r * .5 : r; d += (i ? "L" : "M") + (x + q * Math.cos(a)).toFixed(1) + " " + (y + q * Math.sin(a)).toFixed(1) } return path(d + "Z", c, st || c, 2) }
function heart(x, y, r, c) { return path("M" + x + " " + (y + r) + " C" + (x - 2 * r) + " " + (y - r * .3) + " " + (x - r) + " " + (y - r * 1.4) + " " + x + " " + (y - r * .4) + " C" + (x + r) + " " + (y - r * 1.4) + " " + (x + 2 * r) + " " + (y - r * .3) + " " + x + " " + (y + r) + "Z", c) }
function flower(x, y, r, c, m) { var s = ""; for (var i = 0; i < 5; i++) { var a = i * 1.2566 - 1.57; s += el(x + r * Math.cos(a), y + r * Math.sin(a), r * .72, r * .72, c, dk(c, .22), 1.5) } return s + el(x, y, r * .55, r * .55, m) }
function ribbon(x, y, r, c) { var o = dk(c, .3); return path("M" + x + " " + y + " C" + (x - r * .5) + " " + (y - r) + " " + (x - r * 1.5) + " " + (y - r) + " " + (x - r * 1.45) + " " + y + " C" + (x - r * 1.5) + " " + (y + r) + " " + (x - r * .5) + " " + (y + r * .9) + " " + x + " " + y + "Z M" + x + " " + y + " C" + (x + r * .5) + " " + (y - r) + " " + (x + r * 1.5) + " " + (y - r) + " " + (x + r * 1.45) + " " + y + " C" + (x + r * 1.5) + " " + (y + r) + " " + (x + r * .5) + " " + (y + r * .9) + " " + x + " " + y + "Z", c, o, 3) + el(x, y, r * .34, r * .4, lt(c, .25), o, 2.5) }

// ---------- hair ----------
function hairDefs(l) { return grad("h", lt(l.hc, .12), dk(l.hc, .22)) }
function strands(d, l) { return path(d, "", dk(l.hc, .3), 2.5) }
var CAP = "M56 132 C46 74 92 30 147 30 C202 30 248 74 238 132 ";
var backs = [
    CAP + "C250 180 246 214 232 234 C216 248 196 240 180 240 L114 240 C98 240 78 248 62 234 C48 214 44 180 56 132Z",
    CAP + "C254 200 256 270 240 312 C226 326 212 314 200 322 C180 330 114 330 94 322 C82 314 68 326 54 312 C38 270 40 200 56 132Z",
    CAP + "C242 170 232 200 210 212 L84 212 C62 200 52 170 56 132Z",
    CAP + "C244 170 236 204 214 218 L80 218 C58 204 50 170 56 132Z",
    CAP + "C242 170 232 200 210 212 L84 212 C62 200 52 170 56 132Z",
    CAP + "C242 176 236 206 216 220 L78 220 C58 206 52 176 56 132Z",
    CAP + "C242 176 236 206 216 220 L78 220 C58 206 52 176 56 132Z",
    CAP + "C262 170 244 196 258 224 C266 250 246 262 252 284 C250 306 226 300 214 306 C190 316 104 316 80 306 C68 300 44 306 42 284 C48 262 28 250 36 224 C50 196 32 170 56 132Z",
    CAP + "C252 190 250 240 236 268 C216 280 78 280 58 268 C44 240 42 190 56 132Z"];
function hairBack(l) { return { b: [20, 20, 254, 320], d: hairDefs(l), s: path(backs[l.hair], "url(#h)", dk(l.hc, .42), 4) + (l.hair === 1 || l.hair === 7 ? both(strands("M74 220 C68 250 72 280 70 300", l)) : "") } }
// seen from behind: covers the whole head
function hairRear(l) { var o = dk(l.hc, .3); return { b: [20, 20, 254, 320], d: hairDefs(l), s: path(backs[l.hair], "url(#h)", dk(l.hc, .42), 4) + both(path("M136 44 C100 90 92 150 98 205", "", o, 2.5) + path("M120 48 C78 92 68 140 72 196", "", o, 2.5)) + path("M84 92 C110 70 184 70 210 92", "", lt(l.hc, .32), 7) } }
// swinging pieces: drawn for her left, mirrored for the right. pivot = where they are tied
var tailPivot = { 2: [62, 96], 3: [214, 62], 4: [82, 48], 5: [74, 204], 6: [66, 186], 8: [147, 34] };
var tailFront = { 5: true, 6: true };
function tail(l) {
    var o = dk(l.hc, .42), a = l.c[1], s = "";
    switch (l.hair) {
    case 2: s = path("M66 88 C28 70 2 112 6 172 C8 214 24 240 36 256 C40 236 56 220 62 190 C70 154 78 116 66 88Z", "url(#h)", o, 4) + strands("M52 104 C28 124 24 170 32 214", l) + ribbon(62, 94, 15, a); break;
    case 3: s = path("M208 66 C240 34 284 70 282 130 C280 172 264 194 252 212 C250 190 240 176 236 150 C232 120 222 92 208 66Z", "url(#h)", o, 4) + strands("M228 74 C256 92 262 132 254 176", l) + ribbon(214, 64, 16, a); break;
    case 4: s = el(78, 46, 31, 29, "url(#h)", o, 4) + strands("M60 48 C66 32 90 30 96 46 C98 60 78 64 74 52", l) + ribbon(92, 70, 9, a); break;
    case 5: s = [216, 238, 260, 281].map((y, i) => el(72 - i * 2, y, 17 - i * 1.6, 15, "url(#h)", o, 3.5)).join("") + ribbon(65, 297, 9, a) + path("M58 304 C56 318 62 324 65 326 C70 322 74 316 71 304Z", "url(#h)", o, 3); break;
    case 6: s = path("M70 186 C40 178 30 204 44 216 C22 224 26 252 46 252 C32 266 48 288 64 276 C84 268 78 248 72 242 C92 232 84 212 74 208Z", "url(#h)", o, 4) + ribbon(70, 190, 11, a); break;
    case 8: s = el(147, 24, 30, 25, "url(#h)", o, 4) + strands("M130 26 C134 10 160 10 164 24 C164 36 146 38 144 28", l) + ribbon(147, 44, 11, a); break;
    default: return null }
    return { b: [-10, -10, 314, 350], s: s, d: hairDefs(l) };
}
var bangs = [
    "M62 158 C44 88 88 32 147 32 C206 32 250 88 232 158 C230 144 226 132 218 122 C214 132 204 137 194 135 C198 126 197 118 192 110 C184 126 166 134 148 131 C153 124 154 116 151 108 C142 125 120 137 98 135 C101 128 101 122 98 116 C84 126 68 138 62 158Z",
    "M62 160 C44 88 88 32 147 32 C206 32 250 88 232 160 C230 132 214 108 186 92 C170 122 118 140 78 128 C70 136 64 146 62 160Z",
    "M62 166 C44 88 88 32 147 32 C206 32 250 88 232 166 C230 138 206 122 184 116 C168 110 154 96 147 74 C140 96 126 110 110 116 C88 122 64 138 62 166Z"];
function hairFront(l) {
    var o = dk(l.hc, .42), lock = path("M62 138 C52 168 56 196 66 214 C76 200 80 170 76 128Z", "url(#h)", o, 3.5);
    return { b: [30, -20, 234, 260], d: hairDefs(l), s: both(lock) + path(bangs[l.bang], "url(#h)", o, 4) + path("M88 82 C108 60 150 54 184 66", "", lt(l.hc, .42), 7) + path("M200 78 L206 84", "", lt(l.hc, .42), 7)
        + path("M147 34 C142 18 150 8 164 8", "", o, 5) + acc(l) };
}
function acc(l) {
    var a = l.c[0], b = l.c[1], w = l.c[2];
    if (l.fit === 6) return path("M66 92 C74 22 186 2 232 60 C250 84 246 110 252 128 C240 126 230 110 222 88 C180 62 110 66 66 92Z", a, dk(a, .32), 4) + path("M64 96 C106 62 186 58 228 92", "", w, 15) + el(252, 134, 13, 13, w, dk(w, .25), 3) + star(140, 48, 9, w) + star(190, 46, 8, w);
    if (l.fit === 7) return path("M54 140 C36 60 90 16 147 16 C204 16 258 60 240 140 C234 84 196 58 147 58 C98 58 60 84 54 140Z", a, dk(a, .32), 4) + el(120, 34, 5, 6, INK) + el(174, 34, 5, 6, INK) + both(el(102, 22, 13, 13, a, dk(a, .32), 4));
    switch (l.acc) {
    case 0: return ribbon(208, 72, 23, a);
    case 1: return flower(210, 80, 14, lt(a, .25), "#ffd35c") + flower(230, 104, 8, w, "#ffd35c");
    case 2: return path("M66 84 C52 30 130 4 190 20 C236 32 246 64 226 80 C176 52 116 56 66 84Z", b, dk(b, .32), 4) + path("M146 12 L150 2", "", dk(b, .32), 6);
    case 3: return both(path("M70 78 L64 18 L118 42 Z", l.hc, dk(l.hc, .42), 4) + path("M78 62 L76 34 L102 46 Z", "#ffb3c1"));
    case 4: return star(204, 92, 14, "#ffd35c", "#c98a2b") + star(222, 114, 9, w, dk(w, .3));
    case 5: return path("M64 96 C82 42 212 42 230 96", "", dk(a, .32), 17) + path("M64 96 C82 42 212 42 230 96", "", a, 12) + ribbon(147, 48, 17, a);
    case 6: return path("M110 44 L104 10 L126 26 L147 2 L168 26 L190 10 L184 44 C160 36 134 36 110 44Z", "#ffd35c", "#c98a2b", 4) + el(147, 28, 5, 6, a) + el(124, 34, 4, 4, b) + el(170, 34, 4, 4, b);
    case 7: return path("M206 104 C184 88 188 68 206 70 C224 66 230 86 206 104Z", "#ff5d6c", "#b32d45", 3) + path("M192 70 L206 60 L220 70 L206 76Z", "#6fbf73", "#3f8a4e", 2.5) + el(202, 84, 2, 3, "#fff3c4") + el(212, 82, 2, 3, "#fff3c4") + el(206, 94, 2, 3, "#fff3c4");
    case 8: return ribbon(82, 76, 17, a) + ribbon(212, 76, 17, a);
    default: return path("M194 104 L220 90", "", dk(b, .25), 11) + path("M194 104 L220 90", "", b, 7) + path("M200 118 L226 106", "", dk(a, .25), 11) + path("M200 118 L226 106", "", a, 7) }
}

// ---------- face ----------
function face() { return { b: [50, 60, 194, 160], d: grad("f", "#ffeade", "#ffd9c8"), s: both(el(68, 150, 11, 15, SKIN, SKD, 3)) + path("M70 128 C66 182 102 212 147 212 C192 212 228 182 224 128 C222 88 190 62 147 62 C104 62 72 88 70 128Z", "url(#f)", SKD, 3) } }
function cheeks() { return { b: [70, 160, 154, 40], s: both(el(94, 180, 17, 9.5, "#ff9fa8") + path("M88 178 L85 184 M96 178 L93 184", "", "#f27f8e", 2.5)) } }
function sclera() { return { b: [80, 114, 134, 74], s: both(el(108, 156, 20.5, 24, "#fffaf6")) } }
function iris(big) { var e = big ? 1.06 : 1; return { b: [80, 114, 134, 74], d: grad("i", "#3a1826", "#a9552f"), s: [108, 186].map(x => el(x, 156, 18.5 * e, 22.5 * e, "url(#i)") + el(x, 171, 11, 5, "#f2a765") + el(x, 154, 10, 13, "#2b101c") + el(x - 6, 146, 8 * e, 9 * e, "#ffffff") + el(x + 7, 165, 4.6 * e, 5 * e, "#ffffff")).join("") } }   // dark and glossy, two big sparkles, warm glow below
function lash() { return { b: [70, 104, 154, 60], s: both(path("M86 148 C90 124 126 122 130 146", "", INK, 5) + path("M87 146 C83 144 81 142 79 137", "", INK, 4.5)) } }
var B = [74, 104, 146, 84];
var eyes = {
    closed: () => both(path("M92 152 C98 164 122 164 128 152", "", INK, 5.5) + path("M93 156 L86 161", "", INK, 4)),
    happy: () => both(path("M91 160 C97 138 123 138 129 160", "", INK, 6)),
    half: () => both(el(110, 158, 17, 15, "#fffaf6") + el(110, 158, 13, 14, "#e8894a") + el(110, 158, 6, 8, "#40182a") + el(105, 156, 4, 4, "#ffffff") + '<rect x="86" y="132" width="48" height="17" fill="#ffe6d9"/>' + path("M89 149 L131 149", "", INK, 6)),
    angry: () => both(el(110, 154, 16, 18, "#fffaf6") + el(112, 155, 11, 14, "#e8733a") + el(112, 155, 6, 8, "#40182a") + '<path d="M84 124 L134 124 L134 150 L86 136Z" fill="#ffe6d9"/>' + path("M88 137 L131 149", "", INK, 7)),
    dizzy: () => both(path("M110 153 C114 149 118 154 113 159 C106 165 97 157 101 147 C106 136 124 139 126 153 C127 168 108 174 98 167", "", INK, 4.5)),
    heart: () => both(heart(110, 153, 17, "#ff4f6d")),
    star: () => both(star(110, 153, 21, "#ffc83d", "#d98a1f")),
    wink: () => el(110, 151, 17, 21, "#fffaf6") + el(110, 152, 15, 19, "#c9622e", "#54202a", 2.5) + el(110, 152, 7, 10, "#40182a") + el(105, 143, 6, 7, "#ffffff") + path("M89 146 C92 122 128 120 131 144", "", INK, 6) + path("M166 146 L184 154 L166 162", "", INK, 6) ,
    teary: () => both(el(110, 152, 18, 21, "#fffaf6") + el(110, 154, 16, 18, "#c9622e", "#54202a", 2.5) + el(104, 146, 7, 8, "#ffffff") + el(115, 164, 6, 4.5, "#bfe9ff") + path("M89 146 C92 124 128 122 131 144", "", INK, 6) + el(92, 172, 6, 7, "#9edcff"))
};
eyes.wide = eyes.open = null;     // these use the layered eye so the pupils can move
var M = [118, 172, 58, 42];
var mouths = {
    smile: () => path("M136 186 C140 194 154 194 158 186", "", INK, 4),
    laugh: () => path("M131 183 C133 212 161 212 163 183 C152 187 142 187 131 183Z", "#b8324a", INK, 3.5) + el(147, 201, 8, 5, "#ff8c9a"),
    sad: () => path("M137 195 C141 186 153 186 157 195", "", INK, 4),
    oh: () => el(147, 191, 7, 9, "#b8324a", INK, 3.5),
    flat: () => path("M139 190 L155 190", "", INK, 4),
    cat: () => path("M133 185 C135 194 145 194 147 186 C149 194 159 194 161 185", "", INK, 4),
    tongue: () => path("M134 184 C140 190 154 190 160 184", "", INK, 4) + path("M141 188 C140 206 156 206 155 187Z", "#ff7d90", "#b8324a", 3),
    chew: () => path("M138 190 C142 186 145 194 149 190 C152 186 154 192 157 189", "", INK, 4),
    pout: () => path("M140 192 C143 185 151 185 154 192", "", INK, 4) + el(147, 198, 5, 2.5, "#ff9fa8"),
    wail: () => path("M128 200 C130 176 164 176 166 200 C156 208 138 208 128 200Z", "#b8324a", INK, 3.5) + el(147, 200, 9, 4, "#ff8c9a")
};

// ---------- clothes ----------
var F = [ // sleeve: long | puff | tee   bottom: flare | pleat | long | pants   leg: tights | socks | pants
    { sl: "puff", bo: "flare", leg: "socks" }, { sl: "long", bo: "pleat", leg: "tights" }, { sl: "long", bo: "pants", leg: "pants" }, { sl: "long", bo: "pleat", leg: "socks" },
    { sl: "puff", bo: "flare", leg: "tights" }, { sl: "long", bo: "flare", leg: "tights" }, { sl: "long", bo: "pants", leg: "pants" }, { sl: "long", bo: "flare", leg: "boots" },
    { sl: "long", bo: "long", leg: "socks" }, { sl: "long", bo: "long", leg: "tights" }, { sl: "tee", bo: "pants", leg: "pants" }, { sl: "puff", bo: "flare", leg: "socks" }];
function cloth(l) {     // colours of each garment piece
    var a = l.c[0], b = l.c[1], w = l.c[2], d = l.c[3], x = l.c[4];
    return [{ top: w, skirt: a, sleeve: w }, { top: a, skirt: b, sleeve: a }, { top: w, skirt: a, sleeve: b }, { top: w, skirt: a, sleeve: w }, { top: a, skirt: a, sleeve: a }, { top: a, skirt: b, sleeve: a },
        { top: a, skirt: a, sleeve: a }, { top: a, skirt: a, sleeve: a }, { top: w, skirt: w, sleeve: b }, { top: a, skirt: a, sleeve: a }, { top: w, skirt: b, sleeve: a }, { top: b, skirt: b, sleeve: lt(b, .3) }][l.fit];
}
var TORSO = "M114 224 C100 230 99 250 106 270 L103 308 C120 317 174 317 191 308 L188 270 C195 250 194 230 180 224 C168 230 126 230 114 224Z";
var dotsT = [[122, 250], [148, 244], [172, 252], [135, 272], [161, 274], [118, 294], [148, 297], [176, 294]];
var dotsS = [[122, 318], [150, 322], [176, 318], [104, 344], [134, 346], [164, 347], [192, 344]];
function torso(l) {
    var c = cloth(l), a = l.c[0], b = l.c[1], w = l.c[2], d = l.c[3], x = l.c[4], o = dk(c.top, .32);
    var s = path("M137 200 L157 200 L158 228 L136 228Z", "#f7cbb8") + path(TORSO, "url(#t)", o, 4), col = f => both(path("M147 230 C138 222 124 222 116 230 C122 244 138 246 147 236Z", f, dk(f, .28), 3));
    switch (l.fit) {
    case 0: s += col(w) + path("M120 262 L174 262 L190 310 C170 317 124 317 104 310Z", a, dk(a, .32), 3.5) + both(path("M124 264 L119 228", "", dk(a, .32), 13) + path("M124 264 L119 228", "", a, 8) + el(124, 268, 4, 4, "#ffd35c")) + heart(147, 284, 8, w); break;
    case 1: s += path("M108 228 C118 252 176 252 186 228 C176 238 118 238 108 228Z", dk(a, .14), o, 3.5) + path("M136 244 L134 266 M158 244 L160 266", "", w, 4) + path("M122 306 L128 284 L166 284 L172 306Z", dk(a, .1), o, 3); break;
    case 2: s += [246, 260].map(y => path("M108 " + y + " C130 " + (y + 5) + " 164 " + (y + 5) + " 186 " + y, "", b, 5)).join("") + path("M122 266 L172 266 L190 312 C170 319 124 319 104 312Z", a, dk(a, .32), 3.5) + both(path("M125 268 L118 226", "", dk(a, .32), 13) + path("M125 268 L118 226", "", a, 8) + el(125, 271, 4.5, 4.5, "#ffd35c")) + path("M134 280 L160 280 L158 298 L136 298Z", lt(a, .2), dk(a, .25), 2.5); break;
    case 3: s += path("M112 224 L147 262 L182 224 C196 234 198 250 188 254 L147 268 L106 254 C96 250 98 234 112 224Z", a, dk(a, .32), 3.5) + path("M106 246 L147 260 L188 246", "", w, 3) + ribbon(147, 266, 14, b); break;
    case 4: s += dotsT.map(p => heart(p[0], p[1], 5, w)).join("") + col(w) + ribbon(147, 240, 8, b); break;
    case 5: s += [252, 270, 288].map(y => path("M105 " + y + " C130 " + (y + 7) + " 164 " + (y + 7) + " 189 " + y, "", w, 8)).join("") + path("M118 226 C128 238 166 238 176 226", "", lt(a, .2), 9); break;
    case 6: s += dotsT.map((p, i) => i % 2 ? star(p[0], p[1], 6, w) : el(p[0], p[1], 3, 3, w)).join("") + col(w) + [254, 274, 294].map(y => el(147, y, 4, 4, w, dk(w, .25), 2)).join(""); break;
    case 7: s += path("M147 232 L147 312", "", o, 3) + [250, 272, 294].map(y => el(157, y, 5, 5, w, o, 2.5)).join("") + both(path("M112 288 L130 288 L129 302 L114 302Z", dk(a, .1), o, 2.5)); break;
    case 8: s += dotsT.slice(1, 5).map(p => flower(p[0], p[1], 3.6, a, "#ffd35c")).join("") + both(path("M116 222 C98 228 98 250 105 270 L102 312 L126 314 C130 280 130 250 124 226Z", b, dk(b, .32), 3.5)) + ribbon(147, 238, 7, a); break;
    case 9: s += path("M128 226 L147 272 L166 226", "", "#f7c948", 7) + [240, 254].map(y => el(147, y, 3.5, 3.5, "#f7c948")).join("") + path("M176 224 C160 262 128 292 104 306 L104 288 C126 274 150 246 160 226Z", b, dk(b, .3), 3) + path("M172 228 C156 262 128 288 106 300", "", "#f7c948", 2.5); break;
    case 10: s += star(147, 268, 20, a, dk(a, .25)) + path("M126 226 C134 236 160 236 168 226", "", b, 6); break;
    case 11: s += [246, 256].map((y, i) => path("M112 " + y + " q6 8 12 0 q6 8 12 0 q6 8 12 0 q6 8 12 0 q6 8 12 0 q6 8 10 0", w, dk(w, .22), 2.5)).join("") + path("M104 296 C130 304 164 304 190 296", "", a, 10) + ribbon(147, 300, 13, a); break; }
    return { b: [90, 196, 114, 126], d: grad("t", lt(c.top, .08), dk(c.top, .1)), s: s };
}
var SK = { flare: "M106 298 L188 298 C204 322 218 344 224 366 C196 380 98 380 70 366 C76 344 90 322 106 298Z", pleat: "M106 298 L188 298 C202 318 214 338 220 356 L74 356 C80 338 92 318 106 298Z", long: "M106 298 L188 298 C202 330 214 370 216 404 C190 416 104 416 78 404 C80 370 92 330 106 298Z", pants: "M103 298 L191 298 L193 338 C176 350 158 344 147 338 C136 344 118 350 101 338Z" };
function skirt(l) {
    var f = F[l.fit], c = cloth(l).skirt, a = l.c[0], b = l.c[1], w = l.c[2], o = dk(c, .32), s = "";
    if (f.bo !== "pants") s += path(f.bo === "long" ? "M84 396 C104 420 190 420 210 396Z" : f.bo === "pleat" ? "M82 348 C104 366 190 366 212 348Z" : "M78 360 C104 386 190 386 216 360Z", w, dk(w, .22), 3);     // petticoat
    s += path(SK[f.bo], "url(#s)", o, 4);
    if (f.bo === "pleat") s += [[118, 94], [133, 122], [161, 172], [176, 200]].map(p => path("M" + p[0] + " 302 L" + p[1] + " 354", "", dk(c, .24), 3)).join("") + path("M79 343 L215 343", "", l.fit === 3 ? w : lt(c, .3), 4);
    if (f.bo === "flare") s += path("M112 312 C104 332 98 350 96 366 M182 312 C190 332 196 350 198 366 M147 316 L147 370", "", dk(c, .18), 2.5) + path("M76 354 C104 366 190 366 218 354", "", l.fit === 5 ? a : l.fit === 7 ? dk(c, .15) : lt(c, .45), 6);
    if (l.fit === 4) s += dotsS.map(p => heart(p[0], p[1], 6, w)).join("");
    if (l.fit === 5) s += path("M84 334 C110 344 184 344 210 334 M122 302 L108 370 M172 302 L186 370", "", w, 3);
    if (l.fit === 6) s += dotsS.slice(0, 3).map(p => star(p[0], p[1] + 4, 6, w)).join("");
    if (l.fit === 8) s += [[120, 330], [150, 338], [178, 330], [102, 366], [134, 372], [166, 374], [196, 366]].map(p => flower(p[0], p[1], 5, a, "#ffd35c")).join("");
    if (l.fit === 9) s += path("M80 386 C104 398 190 398 214 386", "", b, 13) + path("M81 376 C106 388 188 388 213 376", "", "#f7c948", 3.5) + dotsS.map(p => el(p[0], p[1] + 8, 3, 3, "#f7c948")).join("");
    if (l.fit === 11) s += [322, 344].map(y => { var h = (y - 298) * .52; return path("M" + (100 - h) + " " + y + " C120 " + (y + 14) + " 174 " + (y + 14) + " " + (194 + h) + " " + y, "", w, 8) }).join("");
    return { b: [62, 292, 170, 128], d: grad("s", lt(c, .1), dk(c, .1)), s: s };
}
// arms: her left side; the right arm is the mirror image
function upper(l) {
    var f = F[l.fit], c = cloth(l).sleeve, o = dk(c, .32);
    if (f.sl === "long") return { b: [76, 218, 54, 86], s: limb(111, 241, 97, 281, 23, c, 0, 1) + (l.fit === 10 ? "" : "") };
    return { b: [76, 214, 60, 90], s: limb(110, 242, 97, 281, 14, SKIN, SKD, 1) + (f.sl === "puff" ? el(109, 243, 20, 18, c, o, 3.5) + path("M94 256 C102 264 116 264 122 256", "", lt(c, .3), 5) : limb(111, 241, 105, 258, 22, c)) };
}
function fore(l) {
    var f = F[l.fit], c = cloth(l).sleeve, s = el(88, 319, 10, 11, SKIN, SKD, 3) + path("M97 314 L102 318", "", SKIN, 7);
    s += f.sl === "long" ? limb(97, 281, 90, 304, 21, c) + path("M80 306 L101 311", "", l.fit === 1 || l.fit === 10 ? dk(c, .15) : lt(c, .4), 7) : limb(97, 281, 89, 312, 14, SKIN, SKD) + el(88, 319, 9, 10, SKIN);
    return { b: [68, 262, 50, 74], s: s };
}
function thigh(l) { var f = F[l.fit].leg; return { b: [100, 312, 54, 96], s: f === "pants" ? limb(127, 328, 126, 390, 34, cloth(l).skirt, 0, 1) : f === "tights" ? limb(127, 328, 126, 390, 23, l.fit === 9 ? l.c[2] : lt(l.c[3], .12), 0, 1) : limb(127, 328, 126, 390, 23, SKIN, SKD, 1) } }
function shin(l) {
    var f = F[l.fit].leg, a = l.c[0], b = l.c[1], w = l.c[2], shoe = l.fit === 6 ? w : l.fit === 7 ? b : l.fit === 0 || l.fit === 3 || l.fit === 9 ? l.c[3] : l.fit === 10 ? a : b, o = dk(shoe, .4), s = "";
    if (f === "pants") s = limb(126, 390, 126, 432, 32, cloth(l).skirt) + path("M110 440 L142 440", "", lt(cloth(l).skirt, .35), 9);
    else if (f === "tights") s = limb(126, 390, 126, 446, 21, l.fit === 9 ? w : lt(l.c[3], .12));
    else s = limb(126, 390, 126, 446, 21, f === "boots" ? SKIN : w, f === "boots" ? SKD : 0) + (f === "socks" ? path("M116 392 L136 392", "", a, 6) : limb(126, 412, 126, 448, 28, shoe));
    s += path("M106 464 C102 446 114 438 126 438 C140 438 150 446 147 464 C146 469 108 469 106 464Z", shoe, o, 4) + path("M106 464 C116 468 138 468 147 464", "", lt(shoe, .65), 5);
    s += l.fit === 6 ? el(118, 438, 5, 11, shoe, o, 3) + el(134, 438, 5, 11, shoe, o, 3) + el(120, 453, 2, 3, INK) + el(132, 453, 2, 3, INK) : path("M113 450 L139 450", "", lt(shoe, .4), 4);
    return { b: [96, 374, 62, 100], s: s };
}
