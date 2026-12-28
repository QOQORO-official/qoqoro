#!/usr/bin/env bash
# What the owner asked for on the page Vault & Admin → Address and nginx.
#
# The server (user qoqoro) may not touch nginx. It leaves one line in a file, systemd (qoqoro-address.path) starts
# this script as root, and the script runs the installer's own steps: install.sh --only-nginx. Nothing of that line
# is used unless it is one of two words, a domain name or an e-mail address.
set -u
umask 022
export LC_ALL=C HOME=${HOME:-/root}      # a service has no HOME; the installer and certbot look there
PROGRAM=/opt/qoqoro DATA=/var/lib/qoqoro SETTINGS=/etc/qoqoro
OUT=/var/lib/qoqoro-address          # root's own folder: the server reads it and cannot write into it
install -d -m 0755 -o root -g root "$OUT"
say() { printf '%s\n' "$*" >"$OUT/state.new" && mv -f "$OUT/state.new" "$OUT/state"; }
refuse() { printf '%s\n' "$*" >"$OUT/log"; say failed; exit 0; }

# Read without following a link, 400 letters at most, and take the file away first: it is asked once.
LINE=$(dd if="$DATA/address-request" iflag=nofollow bs=400 count=1 2>/dev/null | head -n 1 | tr -d '\000')
say running      # before the request goes: the page must not see the result of the last one in between
: >"$OUT/log"
rm -f -- "$DATA/address-request"
case "$LINE" in *[!A-Za-z0-9@._%+\ -]*) refuse "That request was not understood." ;; esac
read -r FOR DOMAIN EMAIL REST <<<"$LINE"
[ -z "${REST:-}" ] || refuse "That request was not understood."
case "${FOR:-}" in
  network) [ -z "${DOMAIN:-}" ] || refuse "That request was not understood." ;;
  internet)
    { [ "${#DOMAIN}" -le 253 ] && printf '%s' "${DOMAIN:-}" | grep -Eq '^([a-z0-9]([a-z0-9-]*[a-z0-9])?\.)+[a-z][a-z0-9-]*[a-z0-9]$'; } || refuse "That is not a domain name."
    [ -z "${EMAIL:-}" ] || printf '%s' "$EMAIL" | grep -Eq '^[A-Za-z0-9][A-Za-z0-9._%+-]{0,63}@([A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?\.)+[A-Za-z]{2,24}$' || refuse "That is not an e-mail address." ;;
  *) refuse "That request was not understood." ;;
esac

# A certificate of one's own belongs to the name it was made for.
if [ "$FOR" = internet ] && [ -f "$SETTINGS/install.conf" ] && [ "$(sed -n 's/^DOMAIN=//p' "$SETTINGS/install.conf")" != "$DOMAIN" ]; then sed -i 's/^\(CERT\|KEY\)=.*/\1=/' "$SETTINGS/install.conf"; fi
ARGS=(--yes --only-nginx --for "$FOR")
[ "$FOR" = network ] || ARGS+=(--domain "$DOMAIN" --agree-tos)
[ -z "${EMAIL:-}" ] || ARGS+=(--email "$EMAIL")
if timeout 900 bash "$PROGRAM/install.sh" "${ARGS[@]}" </dev/null 2>&1 | sed -u 's/\x1b\[[0-9;]*m//g' >>"$OUT/log"; [ "${PIPESTATUS[0]}" = 0 ]; then say done; else say failed; fi
