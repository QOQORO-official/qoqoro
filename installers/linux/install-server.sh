#!/usr/bin/env bash
# QOQORO Server for Linux: installs it, or updates the one that is here.
#
#   sudo bash install.sh
#
# It asks a few questions; Enter takes the answer in [brackets]. It sets up the
# program, a service that starts with the computer, nginx in front of it, and (with
# a domain name) a free https certificate. Your notes are in /var/lib/qoqoro and are
# never touched by an update.
#
# Without questions (every option can also be left to its default):
#   --yes                    ask nothing
#   --for network            open to devices on the home or office network (http)
#   --for internet           open to the internet at a domain name (https)
#   --for this-computer      open to this computer only, without nginx
#   --domain NAME            the domain name, for --for internet
#   --email ADDRESS          Let's Encrypt writes to it when a certificate has a problem
#   --agree-tos              you agree to Let's Encrypt's terms (letsencrypt.org/repository)
#   --cert FILE --key FILE   your own certificate (PEM) instead of Let's Encrypt's
#   --port NUMBER            the port for http on the network (80, or 8750 when 80 is taken)
#   --username NAME          the owner's account
#   --password-file FILE     its password, the first line of FILE (- reads it from the keyboard or a pipe)
#   --language en|ja         the language of the sample notes (this computer's)
#   --only-nginx             nginx only, in front of a QOQORO that already runs here (Desktop + Server)
#   --again                  ask again who may open it, whatever was answered last time
set -euo pipefail
umask 022

REPO=QOQORO-official/qoqoro
PROGRAM=/opt/qoqoro DATA=/var/lib/qoqoro SETTINGS=/etc/qoqoro ACME=/var/lib/qoqoro-acme
ASKED=/var/lib/qoqoro-address      # what the admin page asked for, how it went, and the address now
APP_PORT=49327
FOR="" DOMAIN="" EMAIL="" AGREE="" CERT="" KEY="" PORT="" USERNAME="" PASSWORD_FILE="" YES="" ONLY_NGINX="" AGAIN=""
SPEAKS=${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}
[ -n "$SPEAKS" ] || SPEAKS=$(sed -n 's/^LANG=//p' /etc/default/locale /etc/locale.conf 2>/dev/null | tr -d '"' | head -1 || true)

say()  { printf '%s\n' "$*"; }
step() { printf '\n\033[1m%s\033[0m\n' "$*"; }
warn() { printf '\033[33m%s\033[0m\n' "$*"; }
stop() { printf '\033[31m%s\033[0m\n' "$*" >&2; exit 1; }

while [ $# -gt 0 ]; do
  case "$1" in
    --yes|-y) YES=1 ;;
    --agree-tos) AGREE=1 ;;
    --only-nginx) ONLY_NGINX=1 ;;
    --again) AGAIN=1 ;;
    --for|--domain|--email|--cert|--key|--port|--username|--password-file|--language)
      [ $# -ge 2 ] || stop "$1 needs a value"
      case "$1" in
        --for) FOR=$2 ;; --domain) DOMAIN=$2 ;; --email) EMAIL=$2 ;; --cert) CERT=$2 ;; --key) KEY=$2 ;;
        --port) PORT=$2 ;; --username) USERNAME=$2 ;; --password-file) PASSWORD_FILE=$2 ;; --language) SPEAKS=$2 ;;
      esac; shift ;;
    --help|-h) sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
    *) stop "Unknown option $1 (--help lists them)" ;;
  esac
  shift
done

case "$SPEAKS" in ja*) SPEAKS=ja ;; *) SPEAKS=en ;; esac
[ "$(id -u)" = 0 ] || stop "Run it as the administrator:  sudo bash $0"
[ "$(uname -s)" = Linux ] || stop "This installer is for Linux."
case "$(uname -m)" in x86_64|amd64) ;; *) stop "QOQORO needs a 64-bit Intel or AMD computer; this one is $(uname -m)." ;; esac
command -v systemctl >/dev/null && [ -d /run/systemd/system ] || stop "This Linux does not use systemd, which starts QOQORO with the computer. See docs/server.md for running it by hand."

# The questions come from the keyboard also when this script comes through a pipe.
KEYBOARD=/dev/tty
[ -z "$YES" ] && ! { : <"$KEYBOARD"; } 2>/dev/null && stop "There is no keyboard to answer questions. Use --yes and the options (--help)."
ask() {  # ask VARIABLE "question" "default"
  local typed      # a name of its own: a caller's variable called the same would stay empty
  read -r -p "$2${3:+ [$3]}: " typed <"$KEYBOARD"
  printf -v "$1" '%s' "${typed:-$3}"
}
agree() { local answer=""; ask answer "$1 (y/n)" "${2:-n}"; case "$answer" in y|Y|yes|Yes|YES) return 0 ;; esac; return 1; }

# ── the package: beside this script, or downloaded and checked ──
HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || echo /nowhere)
[ -x "$HERE/qoqoro-web" ] || [ ! -x "$HERE/../qoqoro-web" ] || HERE=$(cd "$HERE/.." && pwd)
if [ -z "$ONLY_NGINX" ] && [ ! -x "$HERE/qoqoro-web" ]; then
  step "Downloading QOQORO Server"
  command -v curl >/dev/null || stop "Please install curl first."
  WORK=$(mktemp -d /tmp/qoqoro-install.XXXXXXXX)
  FROM=https://github.com/$REPO/releases/latest/download
  curl -fL --retry 3 --progress-bar -o "$WORK/QOQORO-Server-Linux.tar.gz" "$FROM/QOQORO-Server-Linux.tar.gz" || stop "The download did not work. Is this computer online?"
  curl -fsSL --retry 3 -o "$WORK/SHA256SUMS.txt" "$FROM/SHA256SUMS.txt" || stop "The list of checksums could not be downloaded."
  (cd "$WORK" && grep ' QOQORO-Server-Linux.tar.gz$' SHA256SUMS.txt | sha256sum -c --quiet -) || stop "The download is damaged (its checksum is wrong). Try again."
  tar -xzf "$WORK/QOQORO-Server-Linux.tar.gz" -C "$WORK"
  HERE=$WORK/QOQORO-Server
fi
REFRESHED=""
refresh() {   # apt's list of packages, once
  [ -z "$REFRESHED" ] || return 0
  REFRESHED=1
  apt-get update -q >/dev/null || warn "The list of packages could not be refreshed; going on with the one here."
}
install_packages() {
  [ $# -gt 0 ] || return 0
  step "Installing $*"
  if command -v apt-get >/dev/null; then refresh; DEBIAN_FRONTEND=noninteractive apt-get install -y -q "$@" >/dev/null || stop "apt-get could not install $*"
  elif command -v dnf >/dev/null; then dnf install -y -q "$@" >/dev/null || stop "dnf could not install $* (certbot is in EPEL on RHEL and its relatives: dnf install epel-release)"
  elif command -v yum >/dev/null; then yum install -y -q "$@" >/dev/null || stop "yum could not install $*"
  elif command -v zypper >/dev/null; then zypper --non-interactive --quiet install "$@" >/dev/null || stop "zypper could not install $*"
  elif command -v pacman >/dev/null; then pacman -Sy --noconfirm --needed "$@" >/dev/null || stop "pacman could not install $*"
  else stop "Please install $* first: this Linux has no package manager that I know."; fi
}
has_library() { ldconfig -p 2>/dev/null | grep "$1" >/dev/null || ls /usr/lib/*/"$1"* >/dev/null 2>&1 || ls /usr/lib/"$1"* >/dev/null 2>&1 || ls /usr/lib64/"$1"* >/dev/null 2>&1; }

if [ -z "$ONLY_NGINX" ]; then
  # What a very small or a very new Linux may lack: curl, SQLite and OpenSSL 3.
  LIBRARIES=()
  command -v curl >/dev/null || LIBRARIES+=(curl)
  if command -v apt-get >/dev/null; then
    has_library libsqlite3.so.0 || LIBRARIES+=(libsqlite3-0)
    has_library libssl.so.3 || { refresh; if apt-cache show libssl3t64 >/dev/null 2>&1; then LIBRARIES+=(libssl3t64); else LIBRARIES+=(libssl3); fi; }
  elif command -v pacman >/dev/null; then
    has_library libsqlite3.so.0 || LIBRARIES+=(sqlite)
    has_library libssl.so.3 || LIBRARIES+=(openssl)
  else      # RPM knows which package has a library
    has_library libsqlite3.so.0 || LIBRARIES+=('libsqlite3.so.0()(64bit)')
    has_library libssl.so.3 || LIBRARIES+=('libssl.so.3()(64bit)' 'libcrypto.so.3()(64bit)')
  fi
  install_packages ${LIBRARIES[@]+"${LIBRARIES[@]}"}
  VERSION=$("$HERE/qoqoro-web" --version 2>&1) || stop "QOQORO does not start on this Linux ($VERSION). It needs Ubuntu 22.04, Debian 12, Fedora 36, RHEL 9 or something newer."
  UPDATE=""; [ -f "$SETTINGS/server.env" ] && [ -x "$PROGRAM/qoqoro-web" ] && UPDATE=1
  step "$VERSION ${UPDATE:+— updating the one that is here}"
fi

# What the last installation was told; an update asks nothing again.
if [ -f "$SETTINGS/install.conf" ] && [ -z "$AGAIN" ]; then
  while IFS='=' read -r name value; do
    case "$name" in FOR|DOMAIN|EMAIL|CERT|KEY|PORT) [ -n "${!name}" ] || printf -v "$name" '%s' "$value" ;; esac
  done <"$SETTINGS/install.conf"
fi

# ── who may open it ──
if [ -z "$FOR" ]; then
  if [ -n "$DOMAIN" ]; then FOR=internet
  elif [ -n "$YES" ]; then FOR=network
  else
    say ""; say "Who should be able to open QOQORO?"
    say "  1) Devices on my home or office network (phones, tablets, other computers)"
    say "  2) Me, from anywhere: at a domain name of mine, encrypted (https)"
    say "  3) Only this computer"
    ask choice "Your choice" 1
    case "$choice" in 1) FOR=network ;; 2) FOR=internet ;; 3) FOR=this-computer ;; *) stop "Please answer 1, 2 or 3." ;; esac
  fi
fi
case "$FOR" in network|internet|this-computer) ;; *) stop "--for is network, internet or this-computer" ;; esac
[ -n "$ONLY_NGINX" ] && [ -z "$AGAIN" ] && [ "$FOR" = this-computer ] && stop "nginx is for other devices: choose network or internet."
if [ "$FOR" = internet ]; then
  if [ -z "$DOMAIN" ] && [ -z "$YES" ]; then
    say ""; say "Your domain name must already lead to this computer (a DNS record of type A with its address)."
    ask DOMAIN "The domain name, e.g. notes.example.org" ""
  fi
  DOMAIN=$(printf '%s' "$DOMAIN" | tr 'A-Z' 'a-z' | sed 's|^https\{0,1\}://||; s|/.*$||')
  printf '%s' "$DOMAIN" | grep -Eq '^([a-z0-9]([a-z0-9-]*[a-z0-9])?\.)+[a-z][a-z0-9-]*[a-z0-9]$' || stop "That is not a domain name: '${DOMAIN}'"
  if [ -z "$CERT" ] && [ -z "$AGREE" ] && [ ! -f "/etc/letsencrypt/live/$DOMAIN/fullchain.pem" ]; then
    [ -z "$YES" ] || stop "Let's Encrypt's certificate needs --agree-tos (its terms: https://letsencrypt.org/repository/)"
    say ""; say "The certificate comes from Let's Encrypt, a free service. Its terms: https://letsencrypt.org/repository/"
    agree "Do you agree to them?" y || stop "Then use a certificate of your own (--cert FILE --key FILE)."
    AGREE=1
    [ -n "$EMAIL" ] || ask EMAIL "Your e-mail, if they should write to you when something is wrong with it (or just Enter)" ""
  fi
  [ -z "$CERT" ] || { [ -f "$CERT" ] && [ -f "$KEY" ] || stop "--cert and --key need two files that exist"; }
  [ -z "$CERT" ] || { CERT=$(readlink -f "$CERT") KEY=$(readlink -f "$KEY"); }
fi
if [ "$FOR" = network ] && [ -z "$YES" ] && [ -z "${UPDATE:-}" ]; then
  MAIN=$(ip -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.* src \([0-9.]*\).*/\1/p' | head -1 || true)
  case "$MAIN" in
    ""|10.*|192.168.*|172.1[6-9].*|172.2[0-9].*|172.3[01].*|100.6[4-9].*|100.[7-9][0-9].*|100.1[01][0-9].*|100.12[0-7].*) ;;
    *) warn "This computer is directly on the internet ($MAIN). Without a domain name the connection is not encrypted: others on the way could read your password and your notes."
       agree "Go on all the same?" n || stop "Nothing was changed. With a domain name, choose 2 next time." ;;
  esac
fi

# ── nginx ──
if [ "$FOR" != this-computer ]; then
  PACKAGES="" HAD_NGINX=""; command -v nginx >/dev/null && HAD_NGINX=1
  [ -n "$HAD_NGINX" ] || PACKAGES="nginx"
  [ "$FOR" = internet ] && [ -z "$CERT" ] && ! command -v certbot >/dev/null && PACKAGES="$PACKAGES certbot"
  # shellcheck disable=SC2086
  install_packages $PACKAGES
fi

# ── the program ──
if [ -z "$ONLY_NGINX" ]; then
  step "The program: $PROGRAM"
  id qoqoro >/dev/null 2>&1 || useradd --system --home-dir "$DATA" --shell "$(command -v nologin || echo /bin/false)" --comment "QOQORO Server" qoqoro
  install -d -m 0750 -o qoqoro -g qoqoro "$DATA"
  install -d -m 0755 "$SETTINGS"
  # The new one is put beside the old one and takes its place in one step.
  NEXT=$PROGRAM.new-$$
  install -d -m 0755 "$NEXT"
  cp -r "$HERE/." "$NEXT/"
  chown -R root:root "$NEXT"; chmod -R u=rwX,go=rX "$NEXT"
  systemctl stop qoqoro.service 2>/dev/null || true
  if [ -d "$PROGRAM" ]; then mv "$PROGRAM" "$PROGRAM.old-$$"; fi
  mv "$NEXT" "$PROGRAM"
  if [ -d "$PROGRAM.old-$$" ]; then rm -r "/opt/qoqoro.old-$$"; fi
  if [ ! -f "$SETTINGS/server.env" ]; then
    cat >"$SETTINGS/server.env" <<ENV
# Settings of QOQORO Server. After a change: sudo systemctl restart qoqoro
QNOTE_HOST=127.0.0.1
QNOTE_PORT=$APP_PORT
QNOTE_DATA_DIR=$DATA
# en or ja: the sample notes of a new vault
QOQORO_LANGUAGE=$SPEAKS
ENV
    chmod 0644 "$SETTINGS/server.env"
  fi
  cat >/etc/systemd/system/qoqoro.service <<UNIT
[Unit]
Description=QOQORO Server
Documentation=https://github.com/$REPO
After=network.target

[Service]
User=qoqoro
Group=qoqoro
EnvironmentFile=$SETTINGS/server.env
WorkingDirectory=$DATA
ExecStart=$PROGRAM/qoqoro-web
Restart=on-failure
RestartSec=2
UMask=0077
NoNewPrivileges=yes
ProtectSystem=strict
ReadWritePaths=$DATA
ProtectHome=yes
PrivateTmp=yes
PrivateDevices=yes
ProtectKernelTunables=yes
ProtectKernelModules=yes
ProtectControlGroups=yes
RestrictSUIDSGID=yes
RestrictAddressFamilies=AF_INET AF_INET6 AF_UNIX
LockPersonality=yes

[Install]
WantedBy=multi-user.target
UNIT
  install -m 0755 "$PROGRAM/qoqoro-server" /usr/local/bin/qoqoro-server

  # The admin page's "Address and nginx": the server leaves a line, and this service (as root) does what this
  # installer does with nginx. See address.sh.
  if [ -f /etc/systemd/system/qoqoro-address.path ] && ! systemctl is-enabled --quiet qoqoro-address.path; then unlink "$ASKED/ready" 2>/dev/null || true      # switched off by hand
  elif [ -f "$PROGRAM/address.sh" ]; then
    cat >/etc/systemd/system/qoqoro-address.service <<UNIT
[Unit]
Description=QOQORO Server: nginx and the certificate, as asked on its admin page

[Service]
Type=oneshot
ExecStart=/bin/bash $PROGRAM/address.sh
UNIT
    cat >/etc/systemd/system/qoqoro-address.path <<UNIT
[Unit]
Description=QOQORO Server: waits for a request of its admin page

[Path]
PathExists=$DATA/address-request
Unit=qoqoro-address.service

[Install]
WantedBy=multi-user.target
UNIT
    install -d -m 0755 -o root -g root "$ASKED"; : >"$ASKED/ready"
    systemctl daemon-reload
    systemctl enable --quiet --now qoqoro-address.path || warn "The admin page cannot change nginx on this Linux; sudo qoqoro-server address can."
  fi

  # ── the owner's account ──
  has_account() { [ -f "$DATA/settings.json" ] && grep -Eq '"username" *: *"[^"]' "$DATA/settings.json"; }
  as_qoqoro() { (cd "$DATA" && env -i PATH="$PATH" TERM="${TERM:-dumb}" HOME="$DATA" QNOTE_DATA_DIR="$DATA" QOQORO_LANGUAGE="$SPEAKS" setpriv --reuid qoqoro --regid qoqoro --init-groups "$PROGRAM/qoqoro-web" "$@"); }
  if ! has_account; then
    if [ -n "$PASSWORD_FILE" ]; then
      step "Your account"
      if [ "$PASSWORD_FILE" = - ]; then as_qoqoro --create-admin --username "${USERNAME:-admin}" --password-stdin
      else as_qoqoro --create-admin --username "${USERNAME:-admin}" --password-stdin <"$PASSWORD_FILE"; fi
    elif [ -z "$YES" ]; then
      step "Your account"
      say "You sign in with it on every device."
      if [ -n "$USERNAME" ]; then as_qoqoro --create-admin --username "$USERNAME" <"$KEYBOARD"; else as_qoqoro --create-admin <"$KEYBOARD"; fi
    fi
  fi
  systemctl daemon-reload
  systemctl enable --quiet qoqoro.service
  systemctl restart qoqoro.service
  for _ in $(seq 1 50); do curl -fsS -o /dev/null "http://127.0.0.1:$APP_PORT/api/session" 2>/dev/null && break; sleep 0.2; done
  curl -fsS -o /dev/null "http://127.0.0.1:$APP_PORT/api/session" || { journalctl -u qoqoro -n 20 --no-pager || true; stop "QOQORO was installed but does not answer. The lines above say why."; }
fi

# ── nginx in front of it ──
ADDRESS="http://localhost:$APP_PORT"
# Open to nobody else any more: this installer's file for nginx goes. One that somebody wrote by hand stays.
if [ "$FOR" = this-computer ] && grep -qs '^# QOQORO Server\. Written by its installer' /etc/nginx/conf.d/qoqoro.conf; then
  step "nginx: closed for other devices"
  unlink /etc/nginx/conf.d/qoqoro.conf
  if nginx -t -q 2>/dev/null; then systemctl reload nginx || true; fi
fi
if [ "$FOR" != this-computer ]; then
  step "nginx"
  systemctl enable --quiet nginx 2>/dev/null || true
  CONF=/etc/nginx/conf.d/qoqoro.conf
  [ -d /etc/nginx/conf.d ] || install -d -m 0755 /etc/nginx/conf.d
  grep -Rqs 'conf\.d/\*\.conf' /etc/nginx/nginx.conf || stop "/etc/nginx/nginx.conf does not read /etc/nginx/conf.d/*.conf. Add 'include /etc/nginx/conf.d/*.conf;' to its http part and run this again."
  # Debian's and Ubuntu's welcome page is in the way of port 80. It goes when it is only that: nginx came with
  # QOQORO, or the page's settings are as the package brought them and there is nothing else to show.
  if [ -L /etc/nginx/sites-enabled/default ]; then
    if [ -z "$HAD_NGINX" ] || { command -v dpkg >/dev/null && ! dpkg -V nginx-common 2>/dev/null | grep 'sites-available/default$' >/dev/null &&
         [ -z "$(ls -A /var/www/html 2>/dev/null | grep -v '^index\.nginx-debian\.html$' || true)" ]; }; then unlink /etc/nginx/sites-enabled/default; fi
  fi
  DEFAULT=""
  if [ "$FOR" = network ]; then
    # Does another site of this nginx have that port?
    others() { grep -RhsE "^[[:space:]]*listen[[:space:]]+([^;]*:)?$1([[:space:];]|\$)" /etc/nginx/nginx.conf /etc/nginx/conf.d /etc/nginx/sites-enabled --exclude=qoqoro.conf 2>/dev/null || true; }
    claims() { others "$1" | grep default_server || true; }     # …and answers there for every address?
    if [ -n "$PORT" ] && [ -n "$(claims "$PORT")" ]; then stop "Another web site of this nginx answers on port $PORT already. Choose a free one, for example --port 8750."; fi
    if [ -z "$PORT" ]; then
      PORT=80
      if [ -n "$(claims 80)" ] || { [ -n "$HAD_NGINX" ] && [ -n "$(others 80)" ]; }; then PORT=8750
      elif [ -n "$(ss -Hltnp 'sport = :80' 2>/dev/null | grep -v nginx || true)" ]; then PORT=8750; fi
    fi
    printf '%s' "$PORT" | grep -Eq '^[0-9]{2,5}$' || stop "--port needs a number"
    DEFAULT=" default_server"
  fi
  rules() {   # what is inside the server block, whichever way it is reached
    cat <<RULES
    client_max_body_size 512m;
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_types text/css text/plain text/javascript application/javascript application/json application/xml image/svg+xml;
    add_header X-Content-Type-Options nosniff always;

    proxy_http_version 1.1;
    proxy_set_header Connection "";
    proxy_set_header Host \$http_host;
    proxy_set_header X-Real-IP \$remote_addr;
    proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto \$scheme;
    proxy_read_timeout 200s;

    # Signing in: small requests, and not many of them from one address.
    location ~ ^/api/(login|setup)\$ {
        limit_req zone=qoqoro_signin burst=10 nodelay;
        limit_req_status 429;
        client_max_body_size 16k;
        gzip off;
        proxy_pass http://127.0.0.1:$APP_PORT;
    }
    location = /api/session {
        gzip off;
        proxy_pass http://127.0.0.1:$APP_PORT;
    }
    location / {
        proxy_pass http://127.0.0.1:$APP_PORT;
    }
RULES
  }
  HEAD="# QOQORO Server. Written by its installer, and written again by an update.
limit_req_zone \$binary_remote_addr zone=qoqoro_signin:1m rate=30r/m;
"
  restart_nginx() {
    nginx -t -q 2>/tmp/qoqoro-nginx-$$ || { cat "/tmp/qoqoro-nginx-$$" >&2; stop "nginx does not accept its settings; the lines above say why."; }
    systemctl reload-or-restart nginx || { journalctl -u nginx -n 12 --no-pager >&2 || true; stop "nginx did not start; the lines above say why."; }
  }
  # …also when something later goes wrong, for example the check of the certificate.
  give_back() { if [ -n "$HAD_CONF" ]; then cat "$BEFORE" >"$CONF"; else unlink "$CONF" 2>/dev/null || true; fi; nginx -t -q 2>/dev/null && systemctl reload-or-restart nginx || true; }
  reached() { for _ in $(seq 24); do case "$(curl -sk --max-time 5 "$@" 2>/dev/null)" in *'"setup"'*) return 0 ;; esac; sleep 0.25; done; return 1; }
  # What nginx had before: if it cannot start with the new settings, these come back and what worked goes on working.
  BEFORE=$(mktemp); HAD_CONF=""; if [ -f "$CONF" ]; then cat "$CONF" >"$BEFORE"; HAD_CONF=1; fi
  answers() {   # answers <curl's options and address>: does QOQORO answer through nginx? A reload may have been missed; then it is started again.
    reached "$@" && return 0
    systemctl restart nginx 2>/dev/null || { sleep 3; systemctl restart nginx 2>/dev/null || true; }
    if ! systemctl is-active --quiet nginx; then
      journalctl -u nginx -n 8 --no-pager >&2 || true
      if [ -n "$HAD_CONF" ]; then cat "$BEFORE" >"$CONF"; else unlink "$CONF"; fi
      systemctl restart nginx 2>/dev/null || true
      stop "nginx could not start with the new settings; the lines above say why. Its old settings are back."
    fi
    reached "$@" ||
      warn "nginx is running, but QOQORO does not answer through it yet. See: sudo qoqoro-server logs, journalctl -u nginx"
  }
  free() {   # free <port>: is it nginx's to take? A program that is just leaving gets ten seconds.
    local who=""
    for _ in $(seq 20); do who=$(ss -Hltnp "sport = :$1" 2>/dev/null | grep -v '"nginx"' || true); [ -n "$who" ] || return 0; sleep 0.5; done
    who=$(sed -n 's/.*users:(("\([^"]*\)".*/\1/p' <<<"$who" | sort -u | paste -sd' ' -)
    stop "Port $1 is taken by ${who:-another program}, and https needs it. Stop that program and run this again, or let it pass $DOMAIN on to http://127.0.0.1:$APP_PORT."
  }
  if [ "$FOR" = network ]; then
    { printf '%s\n' "$HEAD"
      printf 'server {\n    listen %s%s;\n    listen [::]:%s%s;\n    server_name _;\n' "$PORT" "$DEFAULT" "$PORT" "$DEFAULT"
      rules; printf '}\n'; } >"$CONF"
    [ -f /proc/net/if_inet6 ] || sed -i '/listen \[::\]/d' "$CONF"
    restart_nginx
    answers "http://127.0.0.1:$PORT/api/session"
    MAIN=$(ip -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.* src \([0-9.]*\).*/\1/p' | head -1 || true)
    [ "$PORT" = 80 ] && ADDRESS="http://${MAIN:-localhost}" || ADDRESS="http://${MAIN:-localhost}:$PORT"
  else
    free 80; free 443
    install -d -m 0755 "$ACME"
    # nginx's service does not see /tmp and people's own folders: a certificate from there is copied.
    case "$CERT" in /tmp/*|/var/tmp/*|/home/*|"${HOME:-/root}"/*)
      install -d -m 0755 "$SETTINGS"; install -d -m 0700 "$SETTINGS/tls"
      install -m 0644 "$CERT" "$SETTINGS/tls/cert.pem"; install -m 0600 "$KEY" "$SETTINGS/tls/key.pem"
      CERT=$SETTINGS/tls/cert.pem KEY=$SETTINGS/tls/key.pem
      say "The certificate was copied to $SETTINGS/tls. When you get a new one, run this again with --cert and --key." ;;
    esac
    door() {   # port 80: the certificate's check, and everybody else to https
      printf 'server {\n    listen 80;\n    listen [::]:80;\n    server_name %s;\n    location ^~ /.well-known/acme-challenge/ { root %s; default_type text/plain; }\n    location / { return 301 https://$host$request_uri; }\n}\n' "$DOMAIN" "$ACME"
    }
    served() {   # does nginx hand out the files of the check already? A failed check counts: Let's Encrypt allows five in an hour.
      # Four times in a row: after a reload the old workers of nginx still answer for a moment.
      local file=.well-known/acme-challenge/qoqoro-$$ good=0
      install -d -m 0755 "$ACME/.well-known/acme-challenge"; echo yes >"$ACME/$file"
      for _ in $(seq 32); do
        if [ "$(curl -s --max-time 5 --resolve "$DOMAIN:80:127.0.0.1" "http://$DOMAIN/$file" || true)" = yes ]; then good=$((good + 1)); else good=0; fi
        [ $good -lt 4 ] || break; sleep 0.25
      done
      unlink "$ACME/$file"; [ $good -ge 4 ]
    }
    if [ -z "$CERT" ] && [ ! -f "/etc/letsencrypt/live/$DOMAIN/fullchain.pem" ]; then
      step "The certificate for $DOMAIN"
      { printf '%s\n' "$HEAD"; door; } >"$CONF"
      [ -f /proc/net/if_inet6 ] || sed -i '/listen \[::\]/d' "$CONF"
      restart_nginx
      served || { systemctl restart nginx || true; served; } || { give_back; stop "nginx does not hand out files for $DOMAIN. Does another web site of this nginx have that name? nginx is as it was before."; }
      MAIL=(--register-unsafely-without-email); [ -z "$EMAIL" ] || MAIL=(-m "$EMAIL" --no-eff-email)
      certbot certonly --webroot -w "$ACME" -d "$DOMAIN" --non-interactive --agree-tos "${MAIL[@]}" --deploy-hook "systemctl reload nginx" ||
        { give_back; stop "Let's Encrypt could not check that $DOMAIN leads to this computer. Does its DNS record point here, and is port 80 open in your router or your provider's firewall? Then try again. nginx is as it was before."; }
    fi
    FULL=${CERT:-/etc/letsencrypt/live/$DOMAIN/fullchain.pem} PRIVATE=${KEY:-/etc/letsencrypt/live/$DOMAIN/privkey.pem}
    H2=" http2" H2LINE=""
    if [ "$(printf '1.25.1\n%s\n' "$(nginx -v 2>&1 | sed 's|.*/||; s| .*||')" | sort -V | head -1)" = 1.25.1 ]; then H2="" H2LINE="    http2 on;"; fi
    { printf '%s\n' "$HEAD"; door
      printf 'server {\n    listen 443 ssl%s;\n    listen [::]:443 ssl%s;\n%s\n    server_name %s;\n' "$H2" "$H2" "$H2LINE" "$DOMAIN"
      printf '    ssl_certificate %s;\n    ssl_certificate_key %s;\n    ssl_protocols TLSv1.2 TLSv1.3;\n    ssl_session_cache shared:qoqoro_tls:2m;\n    ssl_session_timeout 1d;\n    add_header Strict-Transport-Security "max-age=31536000" always;\n' "$FULL" "$PRIVATE"
      rules; printf '}\n'; } >"$CONF"
    [ -f /proc/net/if_inet6 ] || sed -i '/listen \[::\]/d' "$CONF"
    restart_nginx
    answers --resolve "$DOMAIN:443:127.0.0.1" "https://$DOMAIN/api/session"
    ADDRESS="https://$DOMAIN"
  fi
  # SELinux (Fedora, RHEL) keeps nginx from other local programs until it is told.
  if command -v getenforce >/dev/null && [ "$(getenforce)" = Enforcing ]; then setsebool -P httpd_can_network_connect 1; fi
  unlink "$BEFORE" 2>/dev/null || true
  OPEN=$PORT; [ "$FOR" = internet ] && OPEN="80 443"
  for p in $OPEN; do
    if command -v ufw >/dev/null && ufw status 2>/dev/null | grep '^Status: active' >/dev/null; then ufw allow "$p/tcp" >/dev/null && say "The firewall (ufw) lets port $p in."; fi
    if command -v firewall-cmd >/dev/null && firewall-cmd --state >/dev/null 2>&1; then firewall-cmd --quiet --permanent --add-port="$p/tcp" && firewall-cmd --quiet --reload && say "The firewall lets port $p in."; fi
  done
fi

install -d -m 0755 "$SETTINGS"
{ for name in FOR DOMAIN EMAIL CERT KEY PORT; do printf '%s=%s\n' "$name" "${!name}"; done; printf 'ADDRESS=%s\n' "$ADDRESS"; } >"$SETTINGS/install.conf"
chmod 0600 "$SETTINGS/install.conf"
if [ -d "$ASKED" ]; then printf 'FOR=%s\nDOMAIN=%s\nADDRESS=%s\n' "$FOR" "$DOMAIN" "$ADDRESS" >"$ASKED/now"; chmod 0644 "$ASKED/now"; fi

step "Done. QOQORO is at $ADDRESS"
if [ -z "$ONLY_NGINX" ]; then
  if ! has_account; then
    say "The first time it asks for a username, a password and this setup code: $(cat "$DATA/setup-code.txt" 2>/dev/null || true)"
    say "Directly: $ADDRESS/setup.html#code=$(cat "$DATA/setup-code.txt" 2>/dev/null || true)"
  fi
  say "Your notes: $DATA"
  say "Later: sudo qoqoro-server update | password | address | backup | logs | uninstall"
fi
