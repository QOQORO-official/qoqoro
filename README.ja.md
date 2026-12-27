<p align="center">
<a href="https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Desktop-Windows-Setup.exe"><img src="docs/buttons/windows-ja.svg" alt="ダウンロード Windows" height="52"></a>
<a href="https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Desktop-Linux.deb"><img src="docs/buttons/linux-ja.svg" alt="ダウンロード Linux" height="52"></a>
<a href="https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Android.apk"><img src="docs/buttons/android-ja.svg" alt="ダウンロード Android" height="52"></a>
<a href="#ダウンロード"><img src="docs/buttons/server-ja.svg" alt="ダウンロード Server" height="52"></a>
</p>

<p align="center"><img src="docs/pictures/cover.jpg" alt="QOQORO" width="820"></p>

# QOQORO

**ノート、スライド、図、表計算、PDF。ぜんぶひとつのアプリで、自分の端末の中に。**
無料、アカウント不要、オフラインでも使えます。[English](README.md)

| | |
|---|---|
| **QoWrite** | ページのあるノート。表、数式、画像、手書き、プログラムが動くボタン。Wordファイルの読み書き |
| **Qoslides** | プレゼンテーション。PowerPointファイルを開いて保存 |
| **QoChart** | 図とフローチャート |
| **QoqoroSheet** | 表計算。ExcelとCSV |
| **QoReader** | PDF。ハイライトとメモ |
| **QOQORO Maid** | AIアシスタント。自分のAIアカウントで動きます |

<p align="center">
<img src="docs/pictures/write-ja.png" alt="QoWriteの「コースかんばん」。レッスン、タスク、資料を小さなプログラムが数えます" width="49%">
<img src="docs/pictures/views-ja.png" alt="ひとつの表を、表、ボード、ギャラリーで表示" width="49%">
<img src="docs/pictures/slides-ja.png" alt="Qoslidesのスライドと、表の行のメニュー" width="49%">
<img src="docs/pictures/read-ja.png" alt="QoReaderで開いたPDF" width="49%">
</p>

新しいQOQOROには、このサンプルが最初から入っています。レッスン、タスク、PDF資料をまとめた**コースかんばん**と、
**ひとつの表、いろいろな見え方**（表、ボード、ギャラリー、リスト、カレンダー、タイムライン、グラフ）。ボタンを押しても、
書きかえても、消してもかまいません。以前の版から更新した方は
[サンプルノート](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Sample-Notes-Japanese.zip)
をダウンロードして、スタート画面の Import vault で読み込めます。中身は [samples/](samples/) でも読めます。

## ダウンロード

すべて[**最新リリース**](https://github.com/QOQORO-official/qoqoro/releases/latest)にあります。

| | Windows 10 / 11 | Linux（64ビット） |
|---|---|---|
| **Desktop**<br>1台のパソコンで、オフライン | [セットアップ](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Desktop-Windows-Setup.exe) ・ [ポータブル版 .zip](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Desktop-Windows.zip) | [.deb](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Desktop-Linux.deb) ・ [.tar.gz](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Desktop-Linux.tar.gz) |
| **Desktop + Server**<br>同じものを、家のスマホやタブレットからも | [セットアップ](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Combo-Windows-Setup.exe) ・ [ポータブル版 .zip](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Combo-Windows.zip) | [.deb](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Combo-Linux.deb) ・ [.tar.gz](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Combo-Linux.tar.gz) |
| **Server**<br>自宅サーバーやVPSに。すべての端末から | [.zip](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Server-Windows.zip) | [.tar.gz](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Server-Linux.tar.gz) |

**Android：** [Google Play](https://play.google.com/store/apps/details?id=com.qoqorokaku.myapp) または
[.apk](https://github.com/QOQORO-official/qoqoro/releases/latest/download/QOQORO-Android.apk)。
2つは署名が違うため、互いに上書き更新できません。**切り替える前に保管庫を書き出してください**
（スタート画面 → Open → Export）。アプリを削除すると、アプリ内のデータも消えます。

## 1分でインストール

### Windowsのデスクトップ版
**セットアップ**を実行します。管理者権限は不要です。「WindowsによってPCが保護されました」と出たら
**詳細情報 → 実行** を選んでください（有料の署名がまだないためです。リリースページの `SHA256SUMS.txt` で
ファイルを確認できます）。ノートは「ドキュメント\QOQORO」に入ります。

### Linuxのデスクトップ版
```bash
sudo apt install ./QOQORO-Desktop-Linux.deb        # Ubuntu 22.04以降、Debian 12以降
```
ほかのLinuxでは `.tar.gz` を展開して `bash install.sh`（sudo不要）、または `./qoqoro` で起動します。

### Desktop + Server
Desktop版と同じです。スタート画面の **Use it on your other devices** でユーザー名とパスワードを決めて
オンにすると、表示されたアドレスをスマホで開けます。

### Linuxのサーバー
```bash
curl -fsSL https://raw.githubusercontent.com/QOQORO-official/qoqoro/main/installers/linux/install-server.sh -o install.sh
sudo bash install.sh
```
誰が開けるか（家のネットワークだけ、または独自ドメインとhttpsでどこからでも）と、ユーザー名、パスワードを
聞かれます。nginx、自動起動、ファイアウォールは自動で設定されます。
あとから：`sudo qoqoro-server update | password | backup | logs | uninstall`

### Windowsのサーバー
`.zip` を展開して **Install QOQORO Server.bat** をダブルクリックします。あとからの管理は、スタートメニューの
「Look after QOQORO Server」から。

https、バックアップ、設定の詳しい説明は [docs/server.md](docs/server.md)（英語）にあります。

## QOQORO Maid

<img src="docs/pictures/maid.png" alt="QOQORO Maid" width="300" align="right">

文章の推敲と翻訳、スライドの作成と整理、手描きの写真から図への変換、CSVからのグラフ、PDFからコピーした
文章の修復。`@` を入力すると、できることの一覧が出ます。

**自分のAIアカウント**で動きます。OpenAI、Anthropic、Google、OpenRouter、DeepSeekなど約25社、または自分の
パソコンのモデル（Ollama、LM Studio）。スタート画面か ⚙ で会社を選び、キーを貼り付け、モデルを選ぶだけ。
キーは自分のQOQOROの中だけに保存されます。

## プラグイン

フォント（アラビア語、ヘブライ語、Google Fonts）、テーマ、マウスポインター、テンプレートはプラグインです。
必要になるまでオフのまま。**Misc → Plugins → Download** で入れられます。サンプルで使う **Database Views** だけは、
最初からオンです。Luauのソースコードと作り方は、別のリポジトリにあります：
**[qoqoro-plugins](https://github.com/QOQORO-official/qoqoro-plugins)**

## 自分のウェブサイトに

ワープロと表計算は、`<script>` タグひとつで、サーバーなしでウェブページにも置けます：
**[qoqoro-cdn](https://github.com/QOQORO-official/qoqoro-cdn)**（[試してみる](https://qoqoro-official.github.io/qoqoro-cdn/)）。

## データについて

- ノートは、自分のフォルダーの中のファイルです。アカウントも、追跡も、広告もありません。
- 自動で行う通信は、プラグイン画面を開いたときにGitHubから一覧を取得することだけです。

うまく動かないときは [Issue](https://github.com/QOQORO-official/qoqoro/issues) へどうぞ。日本語でも大丈夫です。
