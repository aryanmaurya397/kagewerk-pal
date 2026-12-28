"""Real windows, real mouse: python desktop.py <exe> <folder>. Moves the mouse, so run it on a test machine."""
import ctypes, json, os, subprocess, sys, time
from ctypes import wintypes as w
import psutil
from PIL import ImageGrab
from pal import Pal

u = ctypes.windll.user32
u.SetProcessDPIAware()
u.WindowFromPoint.argtypes = [w.POINT]; u.WindowFromPoint.restype = w.HWND
u.GetForegroundWindow.restype = u.GetAncestor.restype = u.FindWindowW.restype = w.HWND
u.GetWindowLongPtrW.restype = ctypes.c_ssize_t
u.SetWindowPos.argtypes = [w.HWND, w.HWND] + [ctypes.c_int] * 4 + [w.UINT]
exe, folder = sys.argv[1:3]
fails = []
def ok(name, good=True):
    print(("ok   " if good else "FAIL ") + name, flush=True)
    if not good: fails.append(name)
def shot(n): ImageGrab.grab(include_layered_windows=True).save(os.path.join(folder, n + ".png"))
def click(x, y, right=False):
    u.SetCursorPos(int(x), int(y)); time.sleep(.4)
    for f in ((8, 16) if right else (2, 4)): u.mouse_event(f, 0, 0, 0, 0); time.sleep(.06)
    time.sleep(.5)
def windows(pid=None):
    out = []
    @ctypes.WINFUNCTYPE(w.BOOL, w.HWND, w.LPARAM)
    def each(h, _):
        p = w.DWORD(); u.GetWindowThreadProcessId(h, ctypes.byref(p)); t = ctypes.create_unicode_buffer(200); u.GetWindowTextW(h, t, 200)
        if u.IsWindowVisible(h) and (pid is None or p.value == pid): out.append((h, t.value))
        return True
    u.EnumWindows(each, 0); return out
def edges(h):
    r = w.RECT(); ctypes.windll.dwmapi.DwmGetWindowAttribute(w.HWND(h), 9, ctypes.byref(r), ctypes.sizeof(r)); return r
def move(h, x, y, cx, cy): u.SetWindowPos(h, None, x, y, cx, cy, 0x14)
still = lambda s: not s["flying"] and not s["falling"] and s["act"] == ""

SW, SH = u.GetSystemMetrics(0), u.GetSystemMetrics(1)
print("screen", SW, SH, "windows", sys.getwindowsversion().build)
p = Pal(exe, folder)
for _ in range(3):                                   # a clean desktop: put everything else away
    for x in p.state()["wins"]: u.ShowWindow(int(x["id"]), 6)
    time.sleep(1)
s = p.state(); print("left open:", s["wins"], "| battery", s["battery"], "online", s["online"], "| floor", s["floorY"], "home", s["homeX"], "of", s["w"], s["h"])
ok("finds the taskbar", s["h"] - 80 < s["floorY"] < s["h"] - 20)
ok("sees the network", s["online"])
p.until("comes out onto the free desktop", lambda s: s["where"] == "desk" and still(s), 20); time.sleep(2); shot("1-floor"); ok("comes out onto the free desktop")
p("freeze")

me = [h for h, t in windows(p.proc.pid) if t == "Kagewerk Pal"][0]
ex = u.GetWindowLongPtrW(w.HWND(me), -20)
ok("on top, not in Alt+Tab, never takes focus", bool(ex & 8) and bool(ex & 0x80) and bool(ex & 0x08000000))

note = subprocess.Popen(["notepad.exe"]); time.sleep(3)
hn = next(h for h, t in windows() if "Notepad" in t)
top = int(SH * .5); move(hn, -8, top, SW + 16, SH - top)
s = p.until("sits on Notepad", lambda s: s["perch"] == str(hn) and still(s), 25); time.sleep(1); shot("2-on-notepad")
ok("sits exactly on Notepad's top edge", abs(s["py"] + 1 - edges(hn).top) <= 2)

u.SetForegroundWindow(hn); time.sleep(.3); ok("(Notepad has focus)", u.GetForegroundWindow() == hn); x, y = s["px"], s["py"]
# the mouse
def at(x, y): return u.GetAncestor(u.WindowFromPoint(w.POINT(int(x), int(y))), 2)
u.SetCursorPos(int(x + 200 if x < SW / 2 else x - 200), int(y + 60)); time.sleep(.4); q = w.POINT(); u.GetCursorPos(ctypes.byref(q))
ok("clicks beside her reach the window behind", at(q.x, q.y) == hn)
hx, hy, hw, hh = s["hit"]; cx, cy = hx + hw / 2, hy + hh / 2
u.SetCursorPos(int(cx), int(cy + 1)); time.sleep(.4); ok("the mouse finds her", at(cx, cy + 1) == me)
love = p.state()["love"]; click(cx, cy + 1); time.sleep(.6); ok("a click pokes her", p.state()["love"] == love + 1); shot("3-poke")
ok("without taking focus from Notepad", u.GetForegroundWindow() == hn)
p.until("poke is over", lambda s: s["move"] == "sit", 12)
click(cx, cy + 1, True); ok("right click opens the menu", p.state()["menu"]); shot("4-menu")
s = p.state(); mx, my, mw, mh = s["menuAt"]; click(mx + 60, my + 5 + 26 * 6.5); ok("a menu item works (Size)", p.state()["mem"]["size"] == 1.3); p('set {"size":1}')
u.SetCursorPos(5, 5); p.until("menu closes by itself", lambda s: not s["menu"], 5); ok("menu closes when the mouse leaves")

move(hn, -8, top + 60, SW + 16, SH - top)
p.until("tumbles", lambda s: s["act"] == "fall", 4); ok("tumbles when Notepad is moved")
p.until("climbs the screen edge", lambda s: s["act"] == "climb", 20); time.sleep(1); shot("5-climb")
p.until("sits on Notepad again", lambda s: s["perch"] == str(hn) and still(s), 40); ok("climbs back up and sits down again")
u.ShowWindow(hn, 3); p.until("home on the taskbar", lambda s: s["where"] == "home" and still(s), 20); time.sleep(1); shot("6-home"); ok("maximised window: sits on the taskbar")
s = p.state(); u.SetCursorPos(int(s["px"]), int(s["py"] - 20)); time.sleep(.5); ok("she is above the taskbar, not behind it", at(s["px"], s["py"] - 20) == me); u.SetCursorPos(5, 5)

# pick her up and throw her
move_to = lambda x, y: (u.SetCursorPos(int(x), int(y)), time.sleep(.03))
u.ShowWindow(hn, 6); s = p.until("out again", lambda s: s["where"] == "desk" and still(s), 20)
time.sleep(.5); s = p.state(); hx, hy, hw, hh = s["hit"]; x, y = hx + hw / 2, hy + hh / 2; u.SetCursorPos(int(x), int(y)); time.sleep(.4)
u.mouse_event(2, 0, 0, 0, 0); d = 1 if x < SW / 2 else -1
for i in range(20): move_to(x + d * i * 8, y - i * 14)
ok("can be picked up", p.state()["dragging"]); shot("7-drag"); u.mouse_event(4, 0, 0, 0, 0); time.sleep(.15)
ok("flies when thrown", p.state()["falling"]); p.until("lands", still, 15); ok("lands"); u.SetCursorPos(5, 5); u.ShowWindow(hn, 3)

full = subprocess.Popen([sys.executable, "-c", "import tkinter as t; r=t.Tk(); r.title('film'); r.attributes('-fullscreen',1); r.after(300, r.focus_force); r.after(6000, r.destroy); r.mainloop()"])
try: p.until("hides", lambda s: not s["up"], 6); ok("hides for a fullscreen app")
except AssertionError as e: ok("hides for a fullscreen app", False); print(e)
full.wait(); p.until("comes back", lambda s: s["up"], 6); ok("comes back after it")

ok("start with Windows: on", p("autostart 1") == "true")
r = subprocess.run(["reg", "query", r"HKCU\Software\Microsoft\Windows\CurrentVersion\Run", "/v", "KagewerkPal"], capture_output=True, text=True).stdout
ok("the entry points at this file", os.path.abspath(exe).lower() in r.lower()); ok("start with Windows: off", p("autostart 0") == "false")

me2 = psutil.Process(p.proc.pid); me2.cpu_percent(); time.sleep(12)
print(f"at rest: CPU {me2.cpu_percent() / psutil.cpu_count():.1f}% of the whole PC ({psutil.cpu_count()} cores, no graphics card), memory {me2.memory_info().rss / 1e6:.0f} MB, private {me2.memory_info().private / 1e6:.0f} MB")

p.pipe.close()
two = subprocess.run([exe, "--test", folder], timeout=15); n = sum(q.info["name"] == "KagewerkPal.exe" for q in psutil.process_iter(["name"]))
ok("a second copy doesn't open", two.returncode == 0 and n == 1)
p.pipe = p._open(); ok("quits cleanly", p.quit() == 0); time.sleep(1)
ok("nothing left running", not any(q.info["name"] == "KagewerkPal.exe" for q in psutil.process_iter(["name"])))
note.kill()
print("log:", p.logs()); sys.exit(1 if fails else 0)
