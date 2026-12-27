#!/usr/bin/env bash
# The newest QOQORO Server from GitHub, checked, over the one that is here
# (sudo qoqoro-server update). It asks nothing: the answers of the installation are kept.
set -euo pipefail
FROM=https://github.com/QOQORO-official/qoqoro/releases/latest/download
WORK=$(mktemp -d /tmp/qoqoro-update.XXXXXXXX)
cd "$WORK"
echo "Downloading the newest version…"
curl -fL --retry 3 --progress-bar -O "$FROM/QOQORO-Server-Linux.tar.gz"
curl -fsSL --retry 3 -O "$FROM/SHA256SUMS.txt"
grep ' QOQORO-Server-Linux.tar.gz$' SHA256SUMS.txt | sha256sum -c --quiet - || { echo "The download is damaged (its checksum is wrong). Nothing was changed."; exit 1; }
tar -xzf QOQORO-Server-Linux.tar.gz
if [ "$(QOQORO-Server/qoqoro-web --version)" = "$(/opt/qoqoro/qoqoro-web --version)" ] && [ "${1:-}" != --again ]; then
  echo "$(/opt/qoqoro/qoqoro-web --version) is the newest version already."
  exit 0
fi
exec bash QOQORO-Server/install.sh --yes
