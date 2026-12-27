#!/usr/bin/env bash
# Puts QOQORO into your applications menu, for you alone: no administrator needed.
#   bash install.sh              install, or update the one that is here
#   bash install.sh --remove     take it away again (your notes stay)
# Your notes are then in Documents/QOQORO. Without installing, start ./qoqoro: a
# portable copy that keeps the notes in this folder.
set -euo pipefail
HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
SHARE=${XDG_DATA_HOME:-$HOME/.local/share}
APP=$SHARE/qoqoro-app
[ "$(id -u)" != 0 ] || { echo "Run it as yourself, not with sudo."; exit 1; }
if [ -x "$APP/QOQORO" ]; then "$APP/qoqoro" --quit >/dev/null 2>&1 || true; sleep 1; fi
if [ "${1:-}" = --remove ]; then
  rm -rf "$SHARE/qoqoro-app"
  rm -f "$SHARE/applications/qoqoro.desktop" "$SHARE/icons/hicolor/256x256/apps/qoqoro.png" "$HOME/.local/bin/qoqoro" "${XDG_CONFIG_HOME:-$HOME/.config}/autostart/qoqoro.desktop"
  command -v update-desktop-database >/dev/null && update-desktop-database -q "$SHARE/applications" || true
  echo "QOQORO is gone from this computer. Your notes stay in Documents/QOQORO."
  exit 0
fi
[ -x "$HERE/QOQORO" ] || { echo "Run it from the unpacked folder of QOQORO."; exit 1; }
mkdir -p "$SHARE/applications" "$SHARE/icons/hicolor/256x256/apps" "$HOME/.local/bin"
rm -rf "$SHARE/qoqoro-app"
mkdir -p "$APP"
cp -r "$HERE/." "$APP/"
rm -f "$APP/portable.txt"
rm -rf "$APP/data"
install -m 0644 "$HERE/qoqoro.png" "$SHARE/icons/hicolor/256x256/apps/qoqoro.png"
sed "s|@EXEC@|\"$APP/qoqoro\"|g" "$HERE/qoqoro.desktop" >"$SHARE/applications/qoqoro.desktop"
ln -sfn "$APP/qoqoro" "$HOME/.local/bin/qoqoro"
command -v update-desktop-database >/dev/null && update-desktop-database -q "$SHARE/applications" || true
echo "QOQORO is installed. You find it in the applications menu; your notes will be in Documents/QOQORO."
if ldd "$APP/QOQORO" 2>/dev/null | grep 'not found' >/dev/null; then "$APP/qoqoro" --version >/dev/null 2>&1 || true
  echo "One library for its window is missing. Debian, Ubuntu: sudo apt install libwebkit2gtk-4.1-0 · Fedora: sudo dnf install webkit2gtk4.1 · Arch: sudo pacman -S webkit2gtk-4.1"; fi
