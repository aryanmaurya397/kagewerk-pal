# Kagewerk Pal

![Demo](demo.gif)

**A small girl who lives on your Hyprland desktop.** She walks, climbs up the side of your screen, sits on your windows, naps when you leave, and keeps your focus timer.

She never covers your work: she stays on the empty parts of the screen, and clicks go straight through everywhere except on her.

## What she does

- **Moves.** Over a hundred small moves: walk, skip, moonwalk, climb, tumble, stretch, dance, sip tea, and more.
- **Dresses up.** 9 hairstyles, 12 outfits and 10 accessories, in many colours. All of it is drawn in code as SVG; there are no image files.
- **Keeps time.** 25 minutes of focus, then a 5 minute break.
- **Notices things.** Low battery, no Wi-Fi, music, late nights, uncommitted git work, and a long command that just finished.
- **Takes orders.** Open her box and type `timer 10`, `open firefox`, `todo`, `ports`, `volume 40`, or `help`.

## Install

You need Hyprland and [Quickshell](https://quickshell.org). Made on Arch Linux.

```bash
git clone https://github.com/aryanmaurya397/kagewerk-pal
cd kagewerk-pal
./install.sh --dry-run   # shows every step, changes nothing
./install.sh
systemctl --user start minima-pal
```

She uses the font [Space Grotesk](https://fonts.google.com/specimen/Space+Grotesk) if you have it.

## Mouse

| Do this | She does this |
| --- | --- |
| Click | Reacts to a poke |
| Drag and let go | Gets thrown |
| Click three times | Opens her box |
| Right-click | Menu: timer, quiet mode, slang, window seat, hide |

## Keys

She sets no keys herself. Add the ones you want to your Hyprland config:

```lua
-- hyprland.lua
hl.bind("SUPER + G",         hl.dsp.exec_cmd("qs -c minima-pal ipc call pal toggle"))
hl.bind("SUPER + SHIFT + G", hl.dsp.exec_cmd("qs -c minima-pal ipc call pal focus"))
hl.bind("SUPER + ALT + G",   hl.dsp.exec_cmd("qs -c minima-pal ipc call pal command"))
```

To see one move: `qs -c minima-pal ipc call pal play moonwalk`. To list them all: `qs -c minima-pal ipc call pal moves`.

## How it works

- `Looks.js` draws her. A look is only a number, so the same number always gives the same outfit.
- `Moves.js` holds the motions: small functions of time that give the angle of each arm, leg and tail.
- `Girl.qml` joins the parts, `Senses.qml` watches the computer, and `shell.qml` decides what she does next.
- She remembers a few things (energy, favourites, your settings) in `~/.config/minima/pal.json`.

## Good to know

- **She swears now and then**, and has one rude hand gesture, when you annoy her. Right-click and turn **Slang** off to stop her comments. The gesture stays.
- Everything she notices stays on your computer, with one exception: `ask …` sends that question to Claude through the `claude` command line tool, if you have it. `prs` uses the `gh` tool.
- She is an optional part of the bigger Kagewerk desktop. Alone, a few commands do nothing: notifications, Wi-Fi and Bluetooth panels, wallpaper, dark mode, clipboard, lock, power, and recording.
- She keeps a strip free at the top of the screen so she has somewhere to sit. Right-click and turn **Window seat** off to get it back.
- Tested on one laptop with one screen. She lives on the first screen only.

## The Kagewerk family

*Kage* (影) is Japanese for shadow, *Werk* is German for craft: small details you only notice when they move.

- [kagewerk](https://github.com/aryanmaurya397/kagewerk): the whole desktop
- [kagewerk-pal](https://github.com/aryanmaurya397/kagewerk-pal): the desktop girl
- [kagewerk-music](https://github.com/aryanmaurya397/kagewerk-music): the music panel
- [kagewerk-download](https://github.com/aryanmaurya397/kagewerk-download): the `download` command

## Credits and licence

Built on [Quickshell](https://quickshell.org) and [Hyprland](https://hypr.land). Code and drawings are my own, under the [MIT licence](LICENSE).
