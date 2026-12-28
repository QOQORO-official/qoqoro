# QOQORO Server

For a home server, a VPS or the computer that is always on. All your devices open it in the browser.

## What the installer does

| | Linux | Windows |
|---|---|---|
| Program | `/opt/qoqoro` | `C:\Program Files\QOQORO Server` |
| Your notes, account and settings | `/var/lib/qoqoro` | `C:\ProgramData\QOQORO-Server\data` |
| Starts with the computer | service `qoqoro`, as its own user | task *QOQORO Server*, as LOCAL SERVICE |
| In front of it | nginx, `/etc/nginx/conf.d/qoqoro.conf` | nginx from nginx.org, task *QOQORO Server nginx* |
| Settings | `/etc/qoqoro/server.env` | `C:\ProgramData\QOQORO-Server\server.env` |

QOQORO itself listens on this computer only (`127.0.0.1:49327`). Other devices reach it through nginx.

It needs a 64-bit Intel or AMD processor and Ubuntu 22.04, Debian 12, Fedora 36, RHEL 9 or newer, or Windows 10,
11 or Server 2019 and newer. 512 MB of memory are enough.

## Without questions

```bash
sudo bash install.sh --yes --for network --username me --password-file password.txt
sudo bash install.sh --yes --for internet --domain notes.example.org --email me@example.org --agree-tos \
  --username me --password-file password.txt
```
```powershell
.\install-server.ps1 -Yes -For network -Username me -PasswordFile password.txt
```
`bash install.sh --help` lists everything.

**No username given?** Then the first page you open asks for one. From another computer it also asks for the setup
code, which the installer prints and which is in `setup-code.txt` beside your notes: nobody else can take a server
that has no account yet.

## https

A browser on another device treats `http://` as not secure. QOQORO works that way on a home network, with two limits:
notes cannot be kept on the device for offline use, and what you type travels unencrypted. Use https for anything that
leaves your home.

- **Linux with a domain name.** Let the name lead to the server (a DNS record of type A), open ports 80 and 443, and
  choose *Me, from anywhere*. The certificate comes from Let's Encrypt and renews itself.
- **Your own certificate.** Linux: `--cert fullchain.pem --key privkey.pem`. Windows: choice 2, or
  `-CertFile` and `-KeyFile`. A free one for Windows: [win-acme](https://www.win-acme.com), with PEM files as the store.
- **No domain, no open ports.** [Tailscale](https://tailscale.com) connects your devices privately: install it on the
  server and the devices, choose *Only this computer* in QOQORO's installer, then
  `tailscale serve --bg 49327`. Your notes are at `https://<computer>.<your-tailnet>.ts.net`.

## Change the address later

You installed it for your home network, and now you want your notes everywhere? Nothing is installed again.

- **In the browser** (Linux): the three dots at the top right → **Vault & Admin** → **Address and nginx**. Choose who
  may open QOQORO, type the domain name, press **Does it lead here?**, then **Set it up**. A minute or two later QOQORO
  is at the new address, with https. If it does not work, the page says why, and nginx is as it was before.
- **In a terminal** (Linux): `sudo qoqoro-server address`.
- **Windows**: Start menu → **Look after QOQORO Server** → 5.

The server may not touch nginx itself. It leaves a request of one line, and a small service of the installer
(`qoqoro-address`, as root) checks it and runs the installer's own steps. You do not want that service?
`sudo systemctl disable --now qoqoro-address.path` switches it off, also for later updates.

## Another web server in front

Leave the installer's nginx out (*Only this computer*) and forward to `http://127.0.0.1:49327`. Pass on:

```
Host               the address in the browser, with its port
X-Real-IP          the visitor's address
X-Forwarded-For    the same
X-Forwarded-Proto  https or http
```
Allow uploads of 512 MB and answers that take 200 seconds.

## Update, backup, move

- `sudo qoqoro-server update`, or *Look after QOQORO Server → 3* on Windows. The notes stay.
- `sudo qoqoro-server backup` writes one file with everything. To move to another computer: install QOQORO there, stop
  it, unpack the backup over `/var/lib`, `sudo chown -R qoqoro: /var/lib/qoqoro`, start it.
- One vault only: start page → Open → Export gives a .zip, **Import vault** reads it on any QOQORO, the Android app
  included.

## Settings

Lines of `server.env`; afterwards `sudo systemctl restart qoqoro`.

| Name | Meaning | |
|---|---|---|
| `QNOTE_HOST`, `QNOTE_PORT` | where it listens | `127.0.0.1`, `49327` |
| `QNOTE_DATA_DIR` | notes, account, settings | |
| `QNOTE_VAULT` | another folder for the main vault | `<data>/Vault` |
| `QOQORO_LANGUAGE` | the sample notes of a new vault: `en` or `ja` | this computer's |
| `QOQORO_LOG` | write what the server says into this file | |
| `QOQORO_PLUGIN_CATALOG_URL` | another list of plugins | [qoqoro-plugins](https://github.com/QOQORO-official/qoqoro-plugins)' |
| `QNOTE_CORS_ORIGINS` | web sites that may embed this QOQORO | none |

## By hand

```bash
tar -xzf QOQORO-Server-Linux.tar.gz && cd QOQORO-Server
QNOTE_DATA_DIR=$HOME/qoqoro-data ./qoqoro-web --create-admin
QNOTE_DATA_DIR=$HOME/qoqoro-data ./qoqoro-web
```
It answers at `http://localhost:49327`. `./qoqoro-web --help` lists the rest.

## Forgot the password?

`sudo qoqoro-server password`, or *Look after QOQORO Server → 2*.
