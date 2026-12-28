"""Starts Kagewerk Pal in test mode and talks to her. Works on Windows and, with stand-in senses, on Linux."""
import json, os, socket, subprocess, sys, tempfile, time

WIN = sys.platform == "win32"


class Pal:
    def __init__(self, exe, folder, env=None):
        self.exe, self.folder = exe, folder
        os.makedirs(folder, exist_ok=True)
        self.log = open(os.path.join(folder, "log.txt"), "a+", encoding="utf-8", errors="replace")
        e = dict(os.environ, QT_FORCE_STDERR_LOGGING="1", **(env or {}))
        self.proc = subprocess.Popen([exe, "--test", folder], stderr=self.log, stdout=self.log, env=e)
        end = time.time() + 30
        while True:
            try:
                self.pipe = self._open(); self("state"); break
            except (OSError, ValueError):
                if self.proc.poll() is not None: raise SystemExit(f"she stopped on start, code {self.proc.returncode}\n{self.logs()}")
                if time.time() > end: raise SystemExit("no answer in 30 s\n" + self.logs())
                time.sleep(.2)

    def _open(self):
        if WIN: return open(r"\\.\pipe\KagewerkPal-test", "r+b", buffering=0)
        s = socket.socket(socket.AF_UNIX); s.connect(os.path.join(tempfile.gettempdir(), "KagewerkPal-test")); s.settimeout(20)
        return s.makefile("rwb", buffering=0)

    def __call__(self, line):
        self.pipe.write(line.encode() + b"\n")
        out = b""
        while not out.endswith(b"\n"):
            c = self.pipe.read(1)
            if not c: raise OSError("pipe closed")
            out += c
        return out.decode().strip()

    def state(self): return json.loads(self("state"))
    def fake(self, **kw): self("fake " + json.dumps(kw))

    def until(self, what, test, secs=15):
        end = time.time() + secs
        while time.time() < end:
            s = self.state()
            if test(s): return s
            time.sleep(.1)
        raise AssertionError(f"waited {secs} s for: {what}\n{json.dumps(s, indent=1)}")

    def quit(self):
        self("quit"); self.pipe.close(); return self.proc.wait(10)

    def logs(self):
        self.log.flush(); self.log.seek(0); return self.log.read()
