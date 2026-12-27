import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Super+Alt+G: "what should I do?" Typed text is parsed here and never handed to a shell.
PanelWindow {
    id: c
    property var sense
    property var brain
    property bool open: false
    property string reply: ""
    readonly property int known: DesktopEntries.applications.values.length   // loads the app list up front
    visible: open
    anchors { left: true; top: true }
    // opens right at her: under the window edge she sits on, above her head on the floor, beside her in the bar
    readonly property real sw: Quickshell.screens[0].width
    readonly property real sh: Quickshell.screens[0].height
    margins {
        left: brain.where === "bar" || brain.act !== "" ? 50 : Math.round(Math.max(50, Math.min(c.sw - 368, brain.px - 180)))
        top: Math.round(Math.max(8, Math.min(c.sh - box.height - 8, brain.act !== "" ? 12 : brain.where === "bar" ? brain.py - 60 : brain.mini ? brain.py + 28 : brain.py - 450 * brain.k - box.height - 34)))
    }
    // what she would do with the text so far. Dry run: nothing happens until Enter
    readonly property bool lost: /^I can't|^Nothing called/.test(peek)
    property string peek: ""
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 360; implicitHeight: box.height
    color: "transparent"
    WlrLayershell.layer: sense.fake.hidden ? WlrLayer.Background : WlrLayer.Overlay
    WlrLayershell.namespace: "minima-pal-command"
    WlrLayershell.keyboardFocus: open && !sense.fake.hidden ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    onOpenChanged: if (open) { input.text = ""; reply = ""; peek = ""; input.forceActiveFocus(); brain.searching() }

    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/"
    function apps(q) {   // same filter as Minima's launcher, best match first
        q = q.toLowerCase().trim(); if (!q) return []
        const rank = a => { const n = a.name.toLowerCase(); return n === q ? 0 : n.startsWith(q) ? 1 : n.includes(q) ? 2 : 3 }
        return DesktopEntries.applications.values.filter(a => !a.noDisplay && ((a.name || "") + " " + (a.genericName || "") + " " + (a.keywords || []).join(" ")).toLowerCase().includes(q))
            .sort((x, y) => rank(x) - rank(y) || x.name.localeCompare(y.name))
    }
    function run(line, dry) {   // returns what she says; dry = only report (used by tests)
        const t = line.trim(), w = t.toLowerCase().split(/\s+/), a = w[0], rest = t.slice(a.length).trim(), n = parseInt(w[1])
        const go = (args, move) => { if (!dry) { Quickshell.execDetached(args); if (move) brain.play(move) } }
        const ui = args => { if (!dry) sense.ipc(args) }
        const pct = isNaN(n) ? -1 : Math.max(0, Math.min(100, n))
        switch (a) {
        case "": return ""
        case "help": return "git · ports · freeport 3000 · docker · prs · todo · note … · done 1 · claude myproject · term myproject · open brave · timer 10 · break 5 · stop · play · next · prev · volume 40 · mute · brightness 60 · wifi · bluetooth · screenshot · record · wallpaper · dark · clipboard · lock · power · read · clear · find … · ask …"
        case "timer": case "focus": if (!dry) brain.begin("focus", 60 * (n > 0 ? Math.min(n, 600) : 25)); return "Focus: " + (n > 0 ? Math.min(n, 600) : 25) + " min"
        case "break": if (!dry) brain.begin("rest", 60 * (n > 0 ? Math.min(n, 600) : 5)); return "Break: " + (n > 0 ? Math.min(n, 600) : 5) + " min"
        case "stop": if (!dry) brain.stopTimer(); return "Timer stopped"
        case "play": case "pause": case "music": go(["playerctl", "play-pause"]); return "Music"
        case "next": go(["playerctl", "next"]); return "Next song"
        case "prev": go(["playerctl", "previous"]); return "Previous song"
        case "volume": case "vol": if (pct < 0) return "Try: volume 40"; go(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", pct + "%"]); return "Volume " + pct + "%"
        case "mute": go([bin + "vol", "mute"]); return "Mute"
        case "brightness": if (pct < 0) return "Try: brightness 60"; go(["brightnessctl", "-q", "set", Math.max(2, pct) + "%"]); return "Brightness " + Math.max(2, pct) + "%"
        case "wifi": ui(["control", "wifi"]); return "Wi-Fi panel"
        case "bluetooth": ui(["control", "bluetooth"]); return "Bluetooth panel"
        case "screenshot": case "shot": if (!dry) { c.open = false; brain.react("shot", true); shot.restart() } return "Say cheese"
        case "record": go([bin + "screen-record-toggle"], "director"); return "Recording on/off"
        case "wallpaper": case "wall": ui(["wall", "next"]); return "New wallpaper"
        case "dark": case "light": ui(["theme", "dark"]); return "Theme switched"
        case "clipboard": ui(["launcher", "clipboard"]); return "Clipboard"
        case "lock": go([bin + "minima-lock"]); return "Locking"
        case "power": case "shutdown": case "reboot": case "logout": case "sleep": ui(["power", "toggle"]); return "Power panel"
        case "read": return sense.notifs.length ? sense.notifs.slice(-4).reverse().map(x => x.app + ": " + x.title).join("\n") : "No new messages"
        case "clear": if (!dry) { ui(["notifs", "clear"]); sense.notifs = [] } return "Cleared"
        case "git": case "ports": case "docker": case "prs": case "todo": case "note": case "done": case "freeport":
            if (a === "note" && !rest) return "Try: note fix the login"
            if (a === "freeport" && isNaN(n)) return "Try: freeport 3000"
            if (!dry) { if (tool.running) return "One sec…"; tool.command = [bin + "pal-dev", a].concat(rest ? [rest] : []); tool.running = true } return "Checking…"
        case "term": case "claude": if (!rest) return "Try: " + a + " myproject"; if (!dry) { dirP.mode = a; dirP.command = [bin + "pal-dev", "dir", rest]; dirP.running = true } return "Opening " + rest
        case "find": { const f = apps(rest); return f.length ? f.slice(0, 6).map(x => x.name).join(" · ") : "Nothing called “" + rest + "”" }
        case "ask": if (!rest) return "Ask me what?"; if (!dry) { ai.q = rest; ai.running = true } return "Thinking…"
        }
        const q = a === "open" ? rest : t, f = apps(q)
        if (!f.length) { if (!dry) brain.react("fail", true); return "I can't find “" + q + "”. Try help." }
        if (!dry) { f[0].execute(); brain.react("done", true) }
        return "Opening " + f[0].name
    }
    readonly property var stay: /^(git|ports|docker|prs|todo|note|done|freeport|claude|term|help|find|ask|read|volume|vol|brightness)\b/i
    function snap(path) { box.grabToImage(i => i.saveToFile(path)) }
    function fakeKey(ch) { const w = input.text; input.text += ch; typed(w) }
    function typed(was) { peek = input.text.trim() ? run(input.text, true).split("\n")[0] : ""; brain.key(input.text.length > was.length ? input.text.slice(-1) : "⌫", lost) }
    function submit() { const l = input.text; if (!l.trim()) { open = false; return } peek = ""; brain.enter(); const r = run(l, false); reply = r; input.text = ""; if (!stay.test(l.trim()) && !/^I can't/.test(r)) shut.restart() }
    Timer { id: shut; interval: 700; onTriggered: c.open = false }
    Timer { id: shot; interval: 900; onTriggered: Quickshell.execDetached([c.bin + "shot-full"]) }
    Process { id: tool; stdout: StdioCollector { onStreamFinished: c.reply = this.text.trim().slice(0, 700) } }
    Process { id: dirP; property string mode; stdout: StdioCollector { onStreamFinished: {   // open a project in a terminal, or with Claude Code
        const d = this.text; if (!d) { c.reply = "No project like that in ~/projects"; return }
        Quickshell.execDetached(["kitty", "--directory", d].concat(dirP.mode === "claude" ? [c.bin + "claude"] : [])); c.brain.react("done", true); c.open = false
    } } }
    Process {   // only on "ask": question goes through stdin, no tools, nothing else attached
        id: ai
        property string q
        workingDirectory: Quickshell.env("XDG_RUNTIME_DIR")
        stdinEnabled: true
        command: ["claude", "-p", "--model", "haiku", "--tools", "", "--no-session-persistence", "--strict-mcp-config", "--setting-sources", "", "--disable-slash-commands",
                  "--system-prompt", "You are a small, kind desktop companion. Answer in at most two short plain sentences."]
        onStarted: { write(q); stdinEnabled = false; c.brain.play("think") }
        stdout: StdioCollector { onStreamFinished: c.reply = this.text.trim().slice(0, 600) || "No answer." }
        onExited: code => { stdinEnabled = true; if (code !== 0) c.reply = "Claude didn't answer (error " + code + ")." }
    }
    Rectangle {
        id: box
        width: parent.width; height: col.height + 20; radius: 10; color: c.sense.bg
        Column {
            id: col; x: 14; y: 10; width: parent.width - 28; spacing: 6
            TextInput {
                id: input; width: parent.width; height: 24; clip: true; verticalAlignment: TextInput.AlignVCenter
                color: c.sense.ink; selectionColor: c.sense.accent; font { family: "Space Grotesk"; pixelSize: 15; weight: Font.Medium }
                Keys.onEscapePressed: c.open = false
                onAccepted: c.submit()
                property string was: ""
                onTextEdited: { c.typed(was); was = text }
                onTextChanged: if (!text) was = ""
                Text { visible: !input.text; text: "open, timer, play, ask…"; color: c.sense.ink; opacity: .45; font: input.font; anchors.verticalCenter: parent.verticalCenter }
            }
            Text { visible: c.reply !== ""; width: parent.width; wrapMode: Text.Wrap; text: c.reply; textFormat: Text.PlainText; color: c.sense.ink; opacity: .75; font { family: "Space Grotesk"; pixelSize: 12 } }
        }
    }
}
