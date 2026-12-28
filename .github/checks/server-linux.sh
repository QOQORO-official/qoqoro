#!/usr/bin/env bash
# The Linux server package on a clean computer: checksum, installation, signing in,
# a note, restart, update, backup, https, uninstall.   bash server-linux.sh <folder of the download>
set -eu     # no pipefail: grep -q stops reading as soon as it has found its word
cd "$1"
failed=0
check() { if eval "$2"; then echo "PASS $1"; else echo "FAIL $1"; failed=1; fi; }
sudo=; [ "$(id -u)" = 0 ] || sudo=sudo
grep ' QOQORO-Server-Linux.tar.gz$' SHA256SUMS.txt | sha256sum -c -
tar -xzf QOQORO-Server-Linux.tar.gz
echo 'garden chair 42' >password.txt
# GitHub's computers have nginx and Apache already: Ubuntu 24.04 is made clean here, 22.04 stays as it is.
if [ -n "${GITHUB_ACTIONS:-}" ] && grep -q '24\.04' /etc/os-release; then sudo apt-get purge -y -q 'nginx*' 'apache2*' >/dev/null; sudo rm -rf /etc/nginx /var/www/html; fi
$sudo bash QOQORO-Server/install.sh --yes --for network --username tester --password-file password.txt --language ja
site=$($sudo sed -n 's/^ADDRESS=//p' /etc/qoqoro/install.conf)
echo "Site: $site"
jar=$(mktemp)
call() { curl -sS -b "$jar" -c "$jar" -H "Origin: $site" "$@"; }
check "the service runs as its own user" '[ "$(ps -o user= -C qoqoro-web | head -1 | tr -d " ")" = qoqoro ]'
check "nginx answers with the sign-in page" '[ "$(curl -s -o /dev/null -w "%{redirect_url}" $site/)" = "$site/auth/login" ]'
check "QOQORO itself is not open to the network" '! ss -Hltn | grep -E "(0\.0\.0\.0|\[::\]|\*):49327"'
check "a wrong password is refused" '[ "$(call -o /dev/null -w "%{http_code}" -H "Content-Type: application/json" -d "{\"username\":\"tester\",\"password\":\"nope\"}" $site/api/login)" = 401 ]'
check "the right one signs in" 'call -H "Content-Type: application/json" -d "{\"username\":\"tester\",\"password\":\"garden chair 42\"}" $site/api/login | grep -q "\"ok\":true"'
check "a request from another site is refused" '[ "$(curl -s -o /dev/null -w "%{http_code}" -b "$jar" -H "Origin: http://evil.example" -H "Content-Type: application/json" -d "{\"path\":\"X.qnote\"}" $site/api/fs/create)" = 403 ]'
check "a note is made" 'call -H "Content-Type: application/json" -d "{\"path\":\"First.qnote\"}" $site/api/fs/create >/dev/null; call $site/api/files | grep -q First.qnote'
check "the editor's files arrive compressed and complete" '[ "$(curl -s -o /dev/null -w "%{http_code}" $site/vaults.js)" = 200 ] && curl -s -o /dev/null -D - -H "Accept-Encoding: gzip" $site/vaults.js | grep -qi "^content-encoding: gzip"'
check "a new vault has the sample notes, in the language asked for" 'call $site/api/files | grep -q "コースかんばん/タスク.qnote"'
check "and the plugin that draws their tables is on, the only one" '[ "$(call $site/api/plugins | grep -o "\"enabled\":true" | wc -l)" = 1 ] && call $site/api/plugins | grep -q com.qoqoro.database-views'
check "the note is where the installer says" '$sudo test -f /var/lib/qoqoro/Vault/First.qnote'
check "other users of this computer cannot read it" '! runuser -u nobody -- cat /var/lib/qoqoro/Vault/First.qnote 2>/dev/null && ! $sudo -u nobody cat /var/lib/qoqoro/Vault/First.qnote 2>/dev/null'
check "the list of plugins is there" 'call "$site/api/plugins/catalog" | grep -q com.qoqoro.hebrew'
$sudo systemctl restart qoqoro; for _ in $(seq 40); do curl -fs -o /dev/null $site/api/session && break; sleep .25; done
check "it comes back after a restart" 'curl -fs $site/api/session | grep -q "\"setup\":false"'
# Vault & Admin → Address and nginx: the server asks, a service of root's does it. First what works, then what cannot.
# Before the update below: while this release is a pre-release, that one fetches the version before it.
address() { call -H "Content-Type: application/json" -d "$1" $site/api/address | grep -q '"ok":true' || { echo "refused"; return; }; for _ in $(seq 240); do sleep 1; case "$(call $site/api/address 2>/dev/null | grep -o '"state":"[a-z]*"')" in *waiting*|*running*|*'""'|'') ;; *) break ;; esac; done; call $site/api/address; }
call -H "Content-Type: application/json" -d '{"username":"tester","password":"garden chair 42"}' $site/api/login >/dev/null
check "the admin page may set up nginx here" 'call $site/api/address | grep -q "\"helper\":true"'
check "it does: the own network" 'address "{\"for\":\"network\"}" | grep -q "\"state\":\"done\""'
before=$($sudo cat /etc/nginx/conf.d/qoqoro.conf | sha256sum)
check "a name that cannot have a certificate: it says so" 'address "{\"for\":\"internet\",\"domain\":\"notes.example.test\",\"agree\":true}" | tee /tmp/said.json | grep -q "\"state\":\"failed\""' || true
[ $failed = 0 ] || tail -c 1500 /tmp/said.json
check "…and nginx is as it was before" '[ "$($sudo cat /etc/nginx/conf.d/qoqoro.conf | sha256sum)" = "$before" ] && curl -fs $site/api/session | grep -q "\"setup\":false"'
# The update as people do it: the installer of this repository downloads the newest release itself.
if curl -fsIL -o /dev/null "https://github.com/${GITHUB_REPOSITORY:-QOQORO-official/qoqoro}/releases/latest/download/QOQORO-Server-Linux.tar.gz"; then
  cp ../installers/linux/install-server.sh /tmp/install.sh; $sudo bash /tmp/install.sh --yes; $sudo qoqoro-server update
else $sudo bash QOQORO-Server/install.sh --yes; fi
check "an update keeps the notes and the account" '$sudo test -f /var/lib/qoqoro/Vault/First.qnote && call -H "Content-Type: application/json" -d "{\"username\":\"tester\",\"password\":\"garden chair 42\"}" $site/api/login | grep -q "\"ok\":true"'
check "qoqoro-server says where it is" '$sudo qoqoro-server | grep -q "It is running: http"'
check "a backup" '$sudo qoqoro-server backup /tmp/qoqoro-backup.tar.gz && $sudo tar -tzf /tmp/qoqoro-backup.tar.gz | grep -q First.qnote'
# Some of GitHub's machines keep port 443 for a proxy of their own: https cannot be tried there.
if [ -n "$($sudo ss -Hltn 'sport = :443')" ]; then echo "https is not tried: this machine uses port 443 itself"; $sudo ss -ltnp 'sport = :443'; else
# https with a certificate of one's own
openssl req -x509 -newkey rsa:2048 -nodes -keyout /tmp/key.pem -out /tmp/cert.pem -days 2 -subj /CN=notes.example.test -addext subjectAltName=DNS:notes.example.test 2>/dev/null
# The installer of this repository, as "Install in a minute" fetches it. First with port 443 taken: it names the program, and what worked goes on.
cp ../installers/linux/install-server.sh /tmp/install-https.sh
https_install() { $sudo bash /tmp/install-https.sh --yes --for internet --domain notes.example.test --cert /tmp/cert.pem --key /tmp/key.pem; }
$sudo openssl s_server -accept 443 -cert /tmp/cert.pem -key /tmp/key.pem -quiet </dev/null >/dev/null 2>&1 & sleep 1
said=$(https_install 2>&1 || true); echo "$said" | tail -3
check "port 443 is taken: the installer says by whom" 'echo "$said" | grep -q "Port 443 is taken by openssl"'
check "…and QOQORO still answers as before" 'call $site/api/session | grep -q "\"setup\":false"'
$sudo pkill -x openssl || true; sleep 1
https_install || { $sudo ss -ltnp; }
https() { curl -sS --cacert /tmp/cert.pem --resolve notes.example.test:443:127.0.0.1 "$@"; }
check "https" 'https https://notes.example.test/api/session | grep -q "\"setup\":false"'
sleep 1
[ $failed = 0 ] || { $sudo journalctl -u nginx -n 15 --no-pager; $sudo tail -5 /var/log/nginx/error.log; $sudo cat /etc/nginx/conf.d/qoqoro.conf | head -30; }
check "http leads to https" '[ "$(curl -s -o /dev/null -w "%{redirect_url}" -H "Host: notes.example.test" http://127.0.0.1/)" = "https://notes.example.test/" ]'
check "signing in over https sets a Secure cookie" 'https -i -H "Origin: https://notes.example.test" -H "Content-Type: application/json" -d "{\"username\":\"tester\",\"password\":\"garden chair 42\"}" https://notes.example.test/api/login | grep -i "^set-cookie:" | grep -q Secure'
for i in $(seq 1 30); do code=$(https -o /dev/null -w "%{http_code}" -H "Origin: https://notes.example.test" -H "Content-Type: application/json" -d '{"username":"tester","password":"guess"}' https://notes.example.test/api/login); [ "$code" = 429 ] && break; done
check "somebody who guesses has to wait" '[ "$code" = 429 ]'
fi
if [ -t 0 ] || command -v script >/dev/null; then
  script -qec "$sudo qoqoro-server uninstall" /dev/null <<<'y' >/dev/null || true
  check "uninstalling leaves the notes" '[ ! -e /opt/qoqoro ] && $sudo test -f /var/lib/qoqoro/Vault/First.qnote && ! systemctl is-active --quiet qoqoro'
fi
exit $failed
