# QOQORO's plugins

Fonts, themes, mouse pointers, page templates and diagram blocks. None of them is on
until you want it, so QOQORO itself stays small. The one exception is Database Views: the
[sample notes](../samples) of a new QOQORO use it.

**Get one:** in QOQORO, open **Misc → Plugins** (or **Plugins** on the start page),
press **Download**. It is checked against its checksum, installed and switched on. The
switch turns it off again, **Uninstall** takes it away.

| Plugin | What it brings |
|---|---|
| Arabic عربي | Geometric Arabic NC and Noto Naskh Arabic, for right-to-left and upright text |
| Hebrew עברית | Noto Sans and Noto Serif Hebrew, with niqqud and cantillation marks |
| Google Fonts | 14 families: Noto Sans JP, Noto Serif JP, Klee One, Inter, Lora and more |
| Japanese | The themes Sakura and Cosmic Waves |
| Retro Computers | The themes Retro Windows and Pixel C64 |
| Pixel Cursors | 1-bit mouse pointers after the classic set |
| Database Views | One table drawn as table, board, gallery, list, calendar, timeline and chart |
| Report Kit | A lab report template and a revision stamp |
| Writing Kit | Blocks for diagrams about writing |
| Plugin Demo | A small example to start your own from |

Without a connection QOQORO shows the list it saw last. You can also install a plugin
from a .zip file: **Plugins → Another plugin → Upload .zip**, with a file from
[the plugin downloads](https://github.com/QOQORO-official/qoqoro/releases/tag/plugins).

## Make your own

A plugin is a folder with a `manifest.xml`:

```xml
<qnotePlugin id="com.example.my-pack" name="My Pack" version="1.0.0" author="Me">
  <description>What it adds.</description>
  <font family="My Font" label="My Font" fallback="sans-serif" lang="ja">
    <face src="fonts/my-font.woff2" weight="100 900" style="normal"/>
  </font>
  <theme id="paper" name="Paper">…</theme>
  <cursors id="set" name="My pointers">…</cursors>
  <template name="My page"><![CDATA[{"name": "My page", "objects": []}]]></template>
  <program name="Hello" language="luau"><![CDATA[print("Hello")]]></program>
</qnotePlugin>
```

- The `id` is letters, digits, `.`, `_` and `-`; the folder has the same name.
- Files a plugin may hold: `.xml .css .svg .png .jpg .jpeg .webp .gif .cur .woff .woff2
  .ttf .otf .txt .md .json .luau .lua .csv` and a licence. At most 16 MB each, 64 MB in all.
- A plugin cannot run anything by itself. Its programs run in QOQORO's sandbox, when you
  start them.
- [`com.qoqoro.plugin-demo`](com.qoqoro.plugin-demo) shows every part.

Put the folder into a public GitHub repository and anyone can install it: **Plugins →
Another plugin → GitHub**, with the address of the repository (and the folder, if it is
not at the top).

To offer it in QOQORO's own list, open a pull request that adds the folder here.
`node scripts/build-catalog.mjs --out out --zips <address>` packs the downloads and writes
`catalog.json`.

## Licences

Each plugin has its licence inside. The fonts are under the SIL Open Font License 1.1.
