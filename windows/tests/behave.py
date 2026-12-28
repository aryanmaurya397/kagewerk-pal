"""Her behaviour with made-up windows: python behave.py <exe> <part> <folder>. Parts: moves, life, perch, timer, wardrobe"""
import json, os, sys, time
from pal import Pal

exe, part, folder = sys.argv[1:4]
p = Pal(exe, folder)
ok = lambda name, good=True: (print(("ok   " if good else "FAIL ") + name, flush=True), good or sys.exit(1))
win = lambda x, y, w, h, i="1": dict(id=i, x=x, y=y, w=w, h=h)
still = lambda s: not s["flying"] and not s["falling"] and s["act"] == ""
base = dict(cpu=5, music=False, online=True, battery=90, charging=True, typing=0, fullscreen=False, app="x", title="x")
fake = lambda **k: p.fake(**{**base, **k})
shot = lambda n: p("shot " + os.path.join(folder, n + ".png"))

fake(wins=[])
s = p.state(); W, H, F = s["w"], s["h"], s["floorY"]
p.until("she comes out onto the free floor", lambda s: s["where"] == "desk" and still(s), 20)
p("freeze")

if part == "moves":
    moves = p("moves").split()
    for m in moves:
        p("show " + m); time.sleep(.12)
        assert p.state()["move"] == m, m
        if m in ("breathe", "danceA", "climb", "sleep", "tea"): time.sleep(.5); shot("move-" + m)
    ok(f"all {len(moves)} moves play")
if part == "life":
    p("throw 500 100 200 -100"); p.until("lands on the floor after a throw", lambda s: not s["falling"] and abs(s["py"] - (F - 1)) < 2); ok("throw lands on the floor")
    s = p.until("sulk over", still); assert s["move"] != "flip"; ok("clean by default")
    p("set " + json.dumps({"spicy": True})); p("play flip"); ok("spicy brings the rude move back", p.state()["move"] == "flip"); p("set " + json.dumps({"spicy": False}))
    p("play flip"); ok("and off again", p.state()["move"] == "angry")
    p("stop"); a = p.state()["px"]; p("play walk"); time.sleep(1.5); ok("walks", p.state()["px"] != a); p("stop")
    p("throw 400 500 0 0"); p.until("down", still); x = p.until("home row", still)["px"]
    p("climb"); s = p.until("climbing the edge", lambda s: s["act"] == "climb", 20); time.sleep(1); shot("climb"); ok("climbs the left edge", s["px"] < 30)
    s = p.until("parachutes back down", lambda s: s["act"] == "" and still(s), 40); ok("parachutes down without sulking", abs(s["py"] - (F - 1)) < 2)
if part == "perch":
    # a window with free space above it, the floor is covered
    big = win(0, H * .55, W, H * .45); fake(wins=[big])
    s = p.until("sits on the window's edge", lambda s: s["perch"] == "1" and still(s), 25); time.sleep(.4); shot("perch"); ok("sits on a window", abs(s["py"] - H * .55) < 2)
    fake(wins=[win(80, H * .55 + 40, W, H * .45)]); p.until("tumbles when it is dragged", lambda s: s["act"] == "fall", 5); ok("tumbles when her window is dragged")
    p.until("climbs back onto it", lambda s: s["perch"] == "1" and still(s), 45); ok("climbs back up onto it")
    fake(wins=[win(0, 0, W, F)]); p.until("goes home when everything is covered", lambda s: s["where"] == "home" and still(s), 30); shot("home"); ok("goes home when a window covers the screen")
    fake(wins=[win(0, 0, W, F)], fullscreen=True); p.until("hidden", lambda s: not s["up"], 5); ok("hides in fullscreen")
    fake(wins=[win(0, 0, W, F)]); p.until("back", lambda s: s["up"], 5)
    for name, f, want in (("music", dict(music=True), "nod danceA danceB floss griddy"), ("low battery", dict(battery=9, charging=False), "hungry"), ("offline", dict(online=False), "umbrella"), ("busy CPU", dict(cpu=95), "sweat")):
        fake(wins=[win(0, 0, W, F)], **f); p.until(name, lambda s: s["base"] in want.split(), 5); ok("reacts to " + name)
if part == "timer":
    p("focus 2"); s = p.until("focus", lambda s: s["phase"] == "focus"); shot("focus"); ok("focus starts", s["base"] == "type")
    p.until("break follows", lambda s: s["phase"] == "rest", 6); p("break 1")
    p.until("break ends", lambda s: s["phase"] == "over", 5); p.until("back to normal", lambda s: s["phase"] == "", 15); ok("focus, break, end")
    p("menu 1"); time.sleep(.3); shot("menu"); ok("menu opens", p.state()["menu"])
if part == "wardrobe":
    a = p.state()["look"]; p("back"); s = p.until("new outfit after unlock", lambda s: s["look"] != a, 12); time.sleep(1.5); shot("dress"); ok("new outfit after unlock")
    p.until("show over", still, 15); p("tap 1"); time.sleep(.5); shot("poke"); love = p.state()["love"]; ok("poke")
    look = p.state()["look"]; ok("clean quit", p.quit() == 0)
    p = Pal(exe, folder); s = p.state(); ok("settings survive a restart", s["look"] == look and s["love"] == love)

p.quit()
bad = [l for l in p.logs().splitlines() if any(w in l for w in ("Error", "rror:", "Unable", "undefined", "loop", "Cannot", "qrc:", "failed"))]
print("\n".join(bad[:20])); ok("no QML warnings", not bad)
