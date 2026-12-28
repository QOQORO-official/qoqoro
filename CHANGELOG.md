# What is new

## 1.5.2

**Server**
- Vault & Admin has a new part, **Address and nginx**: choose who may open QOQORO, type your domain name, and a Linux
  server sets up nginx and a free certificate by itself. In a terminal: `sudo qoqoro-server address`. On Windows: Look
  after QOQORO Server → 5. If the new address does not work, the old one stays.
- "Import .zip" works on a server too, and Japanese file names in it stay as they are. A vault may have a Japanese name.

**Server, repaired**
- The Linux installer stopped at every yes-or-no question ("answer: unbound variable"): on a computer directly on the
  internet, and before the certificate for a domain name. It also stopped without a word where there was no network.

**Android**
- PDFs with a space in their name, or in the name of their folder, open again in QoReader.

**Reading and quoting**
- The list of references follows APA 7, IEEE and Chicago, and the citations in the text change with it. It is written in
  the font of the note.
- The library shows whole titles, without signs like `<i>` in them, and finds the author of a book by its ISBN.
- The same citation can be followed twice in a row. The lists of a PDF's marks open again.

**Writing**
- The height of a table row stays after saving. A picture after a table at the end of a note is accepted.
- Board, calendar, timeline and chart start from the menu of every table.
- What you type behind a link, or after pressing a button, looks like the rest of your text.
- The Sheet Editor is empty in a new note.
- "Save to server" is called "Save to vault".

## 1.5.1

**On the phone**
- Notes with many tables are much quicker: a tap in a cell takes about a quarter of the work it took, the blinking
  cursor a tenth, and a note that just lies there costs nothing.
- Zoom in or out: the text always fits the screen, and the page no longer slides sideways. Tables with "Scrollable
  width" first make their columns as narrow as their words allow; only what is still too wide scrolls inside the table.

**Tables**
- Borders: a new pen style, width or colour changes the selected cells at once. Press a position after that (Bottom
  Border, Outside Borders…) or the Border Painter, and the pen is used only there.

**Server on Linux**
- The installer waits for port 443, names the program that has it, and puts nginx's old settings back if it cannot start.

**On your website** ([qoqoro-cdn](https://github.com/QOQORO-official/qoqoro-cdn))
- Longer notes no longer stop the embedded editor. Slides open in an embedded workspace.

## 1.5.0

**Slides**
- Tables in Qoslides have the handles of QoWrite: pick a whole row or column, header row and column, insert, delete,
  colour, drag to reorder.
- An empty text box stays, with grey dots that show its place while you edit.
- In a slide show the mouse pointer is an arrow while it moves and disappears when it rests.
- Weekly report, paper introduction, research introduction: new slide templates.

**QOQORO Maid**
- The assistant has a name, a face and her own settings: 25 AI providers, or a model on your own computer.
- The block "Query LLM" in QoChart's scripts asks the same model.

**Plugins**
- Download them inside QOQORO, on the computer and on Android. None is on until you want it, except Database Views.
- Database Views: one table drawn as table, board, gallery, list, calendar, timeline and chart.

**Sample notes in a new vault**
- Course Kanban: lessons, tasks and PDFs to read, counted by a small program. One table, many views. In English or Japanese.

**Desktop, server, both**
- Desktop: opens without an account; your notes are in Documents/QOQORO.
- Desktop + Server: one switch lets your phone and tablet in.
- Server: an installer for Linux and Windows that sets up nginx, https and your account.
- Works at a plain `http://` address in a home network.
- Export a vault on one device, import it on another.

**Everywhere**
- Leaving with unsaved changes asks first.
- Buttons in a note can be made smaller, not only larger.
