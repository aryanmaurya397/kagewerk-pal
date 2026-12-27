.pragma library
// What she says. Edit freely: event -> lines.
var L = {
pass:    ["passed, no crumbs", "green. W dev", "it works?? ship it", "clean run fr"],
flop:    ["it flopped 💀", "read the error bestie", "skill issue (jk)", "we debug at dawn"],
dirty:   ["commit your lore", "commit or it never happened", "one laptop crash from tears"],
poke:    ["bestie??", "that's my hoodie", "ok rizzler", "+100 aura", "no cap that tickled", "hiii", "we vibing?", "personal space era", "slay, I guess", "understood the assignment"],
spam:    ["bro chill", "touch grass fr", "this you? 💀", "I'm telling HR", "main character syndrome"],
pat:     ["W human", "peak behaviour", "you ate that", "green flag fr", "bestie privileges"],
fell:    ["not the floor 💀", "I'm cooked", "-1000 aura", "bruh.", "Phurr. Badtameezi.", "emotional damage"],
fu:      ["fuck you", "fuck YOU", "hey, fuck you", "fuck you and your tab"],
mail:    ["the tea has arrived ☕", "you've got lore", "reading your business, one sec", "mail call!!"],
nomail:  ["zero messages. awkward 💀", "nobody texted. I'm here tho", "dry inbox era"],
look:    ["how do I look? 🎀", "new fit, who dis", "ta-daaa!!", "am I cute or am I cute", "rate me. 10 only."],
food:    ["mine. not sharing.", "nom nom nom", "you want? too bad", "calories don't count here", "five more bites"],
naughty: ["hehehe", "it wasn't me", "catch me if you can", "I did nothing 😇", "you're it!"],
nap:     ["your typing is a lullaby", "just resting my eyes…", "five minutes…"],
woke:    ["huh?? I was working!!", "I wasn't sleeping!", "wha— who— spreadsheet"],
drop:    ["rent free no more", "evicted?? in this economy", "my seat!!", "that was lowkey rude"],
music:   ["this goes hard", "aux privileges: granted", "certified banger", "ate, no crumbs", "the vibes are immaculate"],
low:     ["we're cooked, plug in", "battery in its flop era", "running on vibes only", "charger. now. pls"],
charge:  ["we are so back", "W charger", "glow up loading", "ok energy!!"],
offline: ["wifi said nah", "it's giving 2003", "we've been ghosted", "internet left the chat"],
online:  ["we're so back", "wifi redemption arc"],
hot:     ["CPU is sweating fr", "who let him cook", "laptop's a toaster rn", "it's giving jet engine"],
focus:   ["lock in.", "lock in era", "no scrolling, I'm watching", "academic weapon mode"],
over:    ["you ate that session", "W focus", "academic weapon fr"],
late:    ["it's late bestie, sleep", "sleep is free btw", "3am coding is a red flag", "tomorrow-you is cooked"],
morning: ["rise and grind (gently)", "morning bestie", "new day, new lore"],
code:    ["let him cook", "vibe coding again?", "it works? ship it", "no bugs, only lore", "git commit, bestie"],
term:    ["hacker era", "sudo make me chai", "mainframe who?", "arch btw"],
youtube: ["one video, he said", "just one more, sure", "is this studying? 🤨", "brainrot detected"],
chat:    ["who we texting 👀", "spill the tea", "left on read? L", "reply to your mom"],
insta:   ["doomscroll alert", "touch grass o'clock", "10 min max, deal?"],
github:  ["green squares hit different", "PR looking kinda fine", "star farming, respect"],
ai:      ["cheating on me with AI?", "I'm right here??", "ask me instead"],
files:   ["that folder's lowkey a mess", "final_final_v2 era"],
many:    ["tab hoarder allegations", "so many windows, no doors", "close something, I beg"],
record:  ["act natural", "main character moment", "we're live??"],
shot:    ["ate that pic", "caught in 4K", "for the lore"],
done:    ["say less", "bet", "gotchu", "easy W"],
fail:    ["never heard of her", "that's a no from me", "404 bestie"],
long:    ["2 hours straight?? stretch", "your back called. it's crying", "stand up, NPC"],
water:   ["hydrate or diedrate", "water break bestie", "sip check"],
idle:    ["lowkey bored", "delulu is the solulu", "just here for the plot", "6 7", "it's giving productive", "npc hours", "thinking about snacks fr"],
empty:   ["clean desktop, W", "so aesthetic rn", "minimalist era"],
closed:  ["bye Felicia", "and he was never seen again", "gone. reduced to bricks"]
};
var last = "";
function line(k) { var l = (L[k] || []).filter(x => x !== last); return last = l[Math.floor(Math.random() * l.length)] || "" }
// focused window -> topic. Checked on this computer only.
function topic(cls, title) {
    var t = title.toLowerCase();
    if (/youtube|netflix|hotstar|prime video/.test(t)) return "youtube";
    if (/whatsapp|telegram|discord|vesktop|zapzap/.test(t + cls)) return "chat";
    if (/instagram|reddit|twitter|\/ x\b|facebook/.test(t)) return "insta";
    if (/github|gitlab/.test(t)) return "github";
    if (/chatgpt|gemini|claude|perplexity/.test(t) && !/kitty/.test(cls)) return "ai";
    if (/code|jetbrains|kate|antigravity|nvim/.test(cls)) return "code";
    if (/kitty|konsole/.test(cls)) return "term";
    if (/dolphin|thunar/.test(cls)) return "files";
    return "";
}
var face = { pass: "aura", flop: "facepalm", dirty: "sideeye", youtube: "sideeye", chat: "gossip", insta: "sideeye", github: "slay", ai: "bruh", code: "cook", term: "lockin", files: "sweep", many: "cooked", hot: "sweat", offline: "umbrella", online: "cheer", charge: "plug",
    low: "cooked", music: "griddy", late: "yawn", morning: "wave", long: "stretch", water: "water", record: "director", shot: "camera", done: "salute", fail: "bruh", idle: "sixseven", empty: "slay", closed: "salute", focus: "lockin", over: "aura" };
