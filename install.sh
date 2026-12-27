#!/usr/bin/env bash
# Kagewerk Pal installer. Look first:  ./install.sh --dry-run
#   --dry-run   print every step, change nothing
#   --no-pkgs   do not install packages (pacman)
# Files it would replace are first copied to ~/.local/share/kagewerk-pal/backup-<time>/
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
dry=0 pkgs=1 venv=1
for a in "$@"; do
  case "$a" in
    --dry-run) dry=1 ;; --no-pkgs) pkgs=0 ;; 
    -h|--help) grep '^# ' "$0" | head -5 | cut -c3-; exit 0 ;;
    *) echo "Unknown option: $a (try --help)" >&2; exit 2 ;;
  esac
done
[[ $EUID -ne 0 ]] || { echo "Run this as your normal user, not root." >&2; exit 1; }

backup="$HOME/.local/share/kagewerk-pal/backup-$(date +%Y%m%d-%H%M%S)"
say() { printf '\033[1m==>\033[0m %s\n' "$*"; }
run() { if (( dry )); then printf '   would run:'; printf ' %q' "$@"; echo; else "$@"; fi; }
keep() {   # back up a file that is about to change
  local b="$backup/${1#"$HOME"/}"
  [[ -e "$1" ]] || return 0
  run mkdir -p "$(dirname "$b")"; run cp -a "$1" "$b"
}
put() {    # put <from repo> <to>
  if [[ -f "$2" ]] && cmp -s "$here/$1" "$2"; then return 0; fi
  keep "$2"; run mkdir -p "$(dirname "$2")"; run cp -a --remove-destination "$here/$1" "$2"
}
need() {
  (( pkgs )) || return 0
  if command -v pacman >/dev/null; then say "Packages"; run sudo pacman -S --needed "$@"
  else say "No pacman here. Install these with your own package manager:"; echo "   $*"; fi
}

need quickshell hyprland python playerctl brightnessctl ttf-jetbrains-mono-nerd noto-fonts-emoji
say "Files"
for f in "$here"/pal/*; do put "pal/${f##*/}" "$HOME/.config/quickshell/minima-pal/${f##*/}"; done
put bin/pal-dev "$HOME/.local/bin/pal-dev"
put shell/pal.bash "$HOME/.config/minima/pal.bash"
put systemd/minima-pal.service "$HOME/.config/systemd/user/minima-pal.service"
run systemctl --user daemon-reload
run systemctl --user enable minima-pal.service

echo
if (( dry )); then echo "Dry run only: nothing was changed."; exit 0; fi
[[ -d "$backup" ]] && echo "Your old files: $backup"
echo "Done. Start her now:   systemctl --user start minima-pal"
echo "Optional, so she reacts when long commands finish, add this to ~/.bashrc:"
echo "   . ~/.config/minima/pal.bash"
