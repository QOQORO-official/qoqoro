<p align="center">
<a href="https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Desktop-Windows-Setup.exe"><img src="docs/buttons/windows.svg" alt="Download for Windows" height="52"></a>
<a href="https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Desktop-Linux.deb"><img src="docs/buttons/linux.svg" alt="Download for Linux" height="52"></a>
<a href="https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Android.apk"><img src="docs/buttons/android.svg" alt="Download for Android" height="52"></a>
<a href="#server-on-linux"><img src="docs/buttons/server.svg" alt="Download for Server" height="52"></a>
</p>

<p align="center"><img src="docs/pictures/cover.jpg" alt="QOQORO" width="820"></p>

# QOQORO

**Notes, slides, diagrams, spreadsheets and PDFs in one app, on your own devices.**
Free, without an account, and it works offline. [日本語](README.ja.md)

| | |
|---|---|
| **QoWrite** | notes with real pages, tables, equations, pictures, handwriting, buttons that run small programs; reads and writes Word files |
| **Qoslides** | presentations; opens and saves PowerPoint files |
| **QoChart** | diagrams and flowcharts |
| **QoqoroSheet** | spreadsheets, Excel and CSV files |
| **QoReader** | PDFs with highlights and notes |
| **QOQORO Maid** | the AI assistant, with your own AI account |

<p align="center">
<img src="docs/pictures/write.png" alt="The Course Kanban in QoWrite: lessons, tasks and resources, counted by a small program" width="49%">
<img src="docs/pictures/views.png" alt="One table drawn as a table, a board and a gallery" width="49%">
<img src="docs/pictures/slides.png" alt="A slide in Qoslides with the menu of a table row open" width="49%">
<img src="docs/pictures/read.png" alt="A PDF in QoReader" width="49%">
</p>

These notes are waiting for you in a new QOQORO: a **Course Kanban** with lessons, tasks and PDFs to read, and
**One table, many views** (table, board, gallery, list, calendar, timeline, chart). Press the buttons, change the
words, or delete them. Updating from an older QOQORO? Download the
[sample notes](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Sample-Notes.zip)
([Japanese](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Sample-Notes-Japanese.zip)),
then start page → Import vault. To read them here: [samples/](samples/).

## Download

Everything is on the [**latest release**](https://github.com/QOQORO-official/qoqoro/releases/latest).

| | Windows 10, 11 | Linux (64-bit) |
|---|---|---|
| **Desktop**<br>one computer, offline | [Setup](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Desktop-Windows-Setup.exe) · [portable .zip](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Desktop-Windows.zip) | [.deb](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Desktop-Linux.deb) · [.tar.gz](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Desktop-Linux.tar.gz) |
| **Desktop + Server**<br>the same, and your phone and tablet at home | [Setup](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Combo-Windows-Setup.exe) · [portable .zip](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Combo-Windows.zip) | [.deb](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Combo-Linux.deb) · [.tar.gz](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Combo-Linux.tar.gz) |
| **Server**<br>a home server or VPS, for all your devices | [.zip](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Server-Windows.zip) | [.tar.gz](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Server-Linux.tar.gz) |

**Android:** [Google Play](https://play.google.com/store/apps/details?id=com.qoqorokaku.myapp) or the
[.apk](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Android.apk).
The two are signed differently, so one cannot update the other. **Before you switch, export your
vaults** (start page → Open → Export): Android deletes what is in App storage when an app is uninstalled.

## Install in a minute

### Desktop on Windows
Run the **Setup**. No administrator needed. If Windows shows "Windows protected your PC", choose
**More info → Run anyway**: QOQORO has no paid signature yet, and you can check the file against
`SHA256SUMS.txt` on the release page. Your notes are in *Documents\QOQORO*.

### Desktop on Linux
```bash
sudo apt install ./QOQORO-Desktop-Linux.deb        # Ubuntu 22.04+, Debian 12+
```
Any other Linux: unpack the `.tar.gz`, then `bash install.sh` (for you alone, no sudo) or just `./qoqoro`.
The window needs WebKitGTK 4.1; without it QOQORO opens in your browser and tells you the package.

### Desktop + Server
The same as Desktop. On its start page, under **Use it on your other devices**, choose a username and
a password and switch it on. Your phone opens the address it shows. Closing the window then leaves
QOQORO running for the others.

### Server on Linux
```bash
curl -fsSL https://raw.githubusercontent.com/QOQORO-official/qoqoro/main/installers/linux/install-server.sh -o install.sh
sudo bash install.sh
```
It asks who may open it (your home network, or everywhere at a domain name with a free https certificate)
and for your username and password. nginx, the service and the firewall are set up for you.
Later: `sudo qoqoro-server update | password | backup | logs | uninstall`.

### Server on Windows
Unpack the `.zip` and double-click **Install QOQORO Server.bat**. Same questions, same result, with a
"Look after QOQORO Server" entry in the Start menu.

More about both, https, backups and settings: [docs/server.md](docs/server.md).

## QOQORO Maid

<img src="docs/pictures/maid.png" alt="QOQORO Maid" width="300" align="right">

She improves and translates text, fills and rearranges slides, turns a photo of a sketch into a diagram,
draws charts from your CSV files and repairs text copied from PDFs. Type `@` for her skills.

She works with **your own AI account**: OpenAI, Anthropic, Google, OpenRouter, DeepSeek and twenty others,
or a model on your own computer (Ollama, LM Studio). On the start page or behind her ⚙, choose the provider,
paste the key, choose a model. The key stays with your QOQORO. Nothing is sent anywhere until you ask her
something, and then only what she needs for it. More: [docs/maid.md](docs/maid.md).

## Plugins

Fonts (Arabic, Hebrew, Google Fonts), themes, mouse pointers and templates are plugins: off until you want
them. **Misc → Plugins → Download**. Only **Database Views** is on from the start, because the sample notes use it.
They have a repository of their own, with their Luau code to read and how to make one:
**[qoqoro-plugins](https://github.com/QOQORO-official/qoqoro-plugins)**.

## On your own website

The word processor and the spreadsheet also go into any web page, with one `<script>` tag and no server:
**[qoqoro-cdn](https://github.com/QOQORO-official/qoqoro-cdn)** ([try it](https://qoqoro-official.github.io/qoqoro-cdn/)).

## Your data

- Your notes are files in a folder of yours. No account, no tracking, no advertising.
- QOQORO asks GitHub for the list of plugins when you open the Plugins dialog. That is all it does on its own.
- A server is for one owner: one username and password. After a few wrong tries it makes the caller wait.

## Questions

**Is it open source?** The installers here and the [plugins](https://github.com/QOQORO-official/qoqoro-plugins) are, under the Apache License 2.0. The programs in the
releases are free to use under the same licence; the source of the editors is not published.

**Something does not work.** [Open an issue](https://github.com/QOQORO-official/qoqoro/issues) with your system
and what you see. For the server, add what `sudo qoqoro-server logs` says. A security problem: see [SECURITY.md](SECURITY.md).

Fonts and libraries of others: [THIRD-PARTY-NOTICES.txt](THIRD-PARTY-NOTICES.txt).
