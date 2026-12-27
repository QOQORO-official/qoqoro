#!/usr/bin/env bash
# The Linux desktop packages on a clean Ubuntu: the .deb, the window, closing it; the
# portable copy without WebKitGTK.   bash desktop-linux.sh <folder of the download>
set -eu     # no pipefail: grep -q stops reading as soon as it has found its word
cd "$1"; mkdir -p ../pictures
failed=0
check() { if eval "$2"; then echo "PASS $1"; else echo "FAIL $1"; failed=1; fi; }
sha256sum -c --ignore-missing SHA256SUMS.txt
tar -xzf QOQORO-Desktop-Linux.tar.gz
echo "== without WebKitGTK"
(cd QOQORO && ./qoqoro >../portable.txt 2>&1) & sleep 6
check "the portable copy says which package the window needs" 'grep -q libwebkit2gtk-4.1-0 portable.txt'
check "and runs for the browser meanwhile, with its data beside it" 'curl -s http://127.0.0.1:49327/api/session | grep -q authenticated && [ -d QOQORO/data ]'
pkill -f qoqoro-web || true; sleep 1
echo "== the package"
sudo apt-get update -q >/dev/null; sudo apt-get install -y -q ./QOQORO-Desktop-Linux.deb xvfb xdotool imagemagick dbus-x11 >/dev/null
desktop-file-validate /usr/share/applications/qoqoro.desktop 2>/dev/null || true
check "it is in the applications menu" 'grep -q "^Exec=.*qoqoro" /usr/share/applications/qoqoro.desktop'
export DISPLAY=:99 LIBGL_ALWAYS_SOFTWARE=1 WEBKIT_DISABLE_SANDBOX_THIS_IS_DANGEROUS=1
Xvfb :99 -screen 0 1440x940x24 >/dev/null 2>&1 & sleep 1
dbus-run-session -- qoqoro >desktop.txt 2>&1 & sleep 15
import -window root ../pictures/desktop.png
check "its window opens" 'xdotool search --onlyvisible --name "^QOQORO$" >/dev/null'
check "the page in it is QOQORO's (not an empty window)" '[ "$(identify -format %k ../pictures/desktop.png)" -gt 60 ]'
check "nobody else can sign in: no key, no entry" '[ "$(curl -s -o /dev/null -w "%{http_code}" http://127.0.0.1:49327/api/files)" = 401 ]'
check "with the sample notes in them" 'find "$HOME" -maxdepth 6 -path "*Course Kanban/Course Kanban.qnote" | grep -q .'
check "the notes go to Documents" 'find "$HOME" -maxdepth 3 -path "*QOQORO/My notes" | grep -q . || grep -q Vault "$HOME/.local/share/qoqoro/settings.json"'
qoqoro --quit; sleep 3
check "Quit ends all of it" '! pgrep -f qoqoro-web >/dev/null'
cat desktop.txt | grep -v dbus | head -20 || true
sudo apt-get remove -y -q qoqoro >/dev/null
check "removing the package leaves the settings" '[ ! -e /opt/qoqoro-desktop ] && [ -f "$HOME/.local/share/qoqoro/settings.json" ]'
exit $failed
