"""Write "Database Views Showcase.qnote" from src/programs.json (run build.py first).
The views are empty sections here; AutoOpen draws them when the note opens.

    python3 src/build_showcase.py OUT.qnote
"""
import html, json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[1]
FONT = 'font="Segoe UI, Helvetica, Arial, sans-serif"'
INK, MUTED, FAINT, LINE, SOFT = '#37352f', '#787774', '#9b9a97', '#e9e9e7', '#f7f6f3'

def esc(s): return html.escape(str(s), quote=True)
def t(text, size=10.5, color=INK, bold=False):
    body = esc(text)
    if bold: body = f'<bold>{body}</bold>'
    return f'<qotext size="{size}" color="{color}" {FONT}>{body}</qotext>'
def field(name, value, size=10.5, color=INK, bold=False):
    body = esc(value)
    if bold: body = f'<bold>{body}</bold>'
    return f'<field name="{esc(name)}" size="{size}" color="{color}" {FONT}>{body}</field>'
def markers(name):
    return (field(f'nb_{name}', '\u200b', 1, '#ffffff') + t('\n', 1, '#ffffff') +
            field(f'nb_{name}_end', '\u200b', 1, '#ffffff') + t('\n', 10))
def heading(icon, text, note=''):
    out = t('\n', 8) + t(icon + '  ', 14, FAINT) + t(text + '\n', 15, INK, True)
    if note: out += t(note + '\n', 9.5, MUTED)
    return out
def button(caption, program):
    return (f'<textbox w="222" h="30" x="0" y="0" wrap="inline" fill="#ffffff" border="#dfdcd5" borderradius="6" autofit="0" '
            f'sizing="fixed" valign="middle" framefx="button" onpress="{esc(program)}" paddingtop="1" paddingright="8" paddingbottom="1" paddingleft="8">'
            f'<qotext size="9.5" color="{INK}" align="center" {FONT}>{esc(caption)}</qotext></textbox>')
def cell(content, fill='#ffffff', sides=('t', 'r', 'b', 'l'), color=LINE):
    b = '~'.join(f'{s}:solid|1|{color}' for s in sides)
    return f'<cell fill="{fill}" borders="{b}">{content}</cell>'
def data_table(name, widths, rows, responsive='scroll'):
    cw = ' '.join(str(w) for w in widths)
    resp = f' responsive="{responsive}"' if responsive else ''
    out = [f'<table name="{name}" cols="{len(widths)}" borderradius="0" paddingtop="5" paddingright="8" paddingbottom="5" paddingleft="8" '
           f'cw="{cw}" x="0" y="0" w="{sum(widths)}" h="30" size="10" color="{INK}" border="rgba(0,0,0,0)" fill="#ffffff"{resp}>']
    for i, row in enumerate(rows):
        out.append('<row>' + ''.join(cell(t(v, 9.5, MUTED) if i == 0 else t(v, 9.5), SOFT if i == 0 else '#ffffff') for v in row) + '</row>')
    out.append('</table>')
    return ''.join(out)

ROWS = [
    ['Name', 'Status', 'Priority', 'Owner', 'Start', 'Due', 'Budget', 'Done', 'Parent', 'Score'],
    ['Launch QOQORO Bases', 'In Progress', 'High', 'Ana', '2026-12-01', '2026-12-20', '4500', 'false', '', '=IF({Priority}=High,100,50)'],
    ['Sheet Sync Bridge', 'Done', 'High', 'Ken', '2026-12-02', '2026-12-10', '1800', 'true', 'Launch QOQORO Bases', '=ROUND({Budget}/100,1)'],
    ['Kanban & Gantt Views', 'In Progress', 'Medium', 'Ana', '2026-12-08', '2026-12-18', '1200', 'false', 'Launch QOQORO Bases', '=ROUND({Budget}/100,1)'],
    ['IndexedDB Vault Adapter', 'Todo', 'High', 'Mina', '2026-12-12', '2026-12-22', '2100', 'false', 'Launch QOQORO Bases', '=ROUND({Budget}/100,1)'],
    ['Write User Guide', 'Todo', 'Low', 'Ken', '2026-12-16', '2026-12-28', '600', 'false', '', '=ROUND({Budget}/100,1)'],
    ['Security Audit', 'Blocked', 'High', 'Mina', '2026-12-10', '2026-12-19', '1500', 'false', '', '=IF({Status}=Blocked,0,80)'],
]
RELATED = [
    ['Name', 'Status', 'Owner', 'Milestone', 'TargetBudget'],
    ['Launch QOQORO Bases', 'Active Track', 'Ana', 'v1.0 GA', '9600'],
    ['Write User Guide', 'Docs Track', 'Ken', 'v1.0 Docs', '800'],
    ['Security Audit', 'Gate Review', 'Mina', 'Release Sign-off', '1500'],
]
PROGRAMS = json.load(open(os.path.join(HERE, 'programs.json'), encoding='utf-8'))
NAMES = [p['name'] for p in PROGRAMS]
BUTTONS = [
    ('▦  Table', NAMES[0]), ('▤  Board', NAMES[1]), ('▣  Gallery & List', NAMES[2]), ('◷  Calendar & Timeline', NAMES[3]),
    ('▮  Chart', NAMES[4]), ('↗  Relations & rollups', NAMES[8]), ('{ }  Live placeholders', NAMES[9]), ('⌂  Vault notes', NAMES[10]),
    ('⇱  Open in QoqoroSheet', NAMES[5]), ('⇪  Push to sheet', NAMES[6]), ('⇩  Pull from sheet', NAMES[7]), ('↺  Restore sample', 'Showcase: Restore Sample Base_Data'),
]
RESTORE = '''local function findTable(name)
	for _, t in ActiveDocument.Tables do if t.Name == name then return t end end
	return nil
end
local tbl = findTable("Base_Data") or (#ActiveDocument.Tables >= 1 and ActiveDocument.Tables(1) or nil)
if not tbl then Selection:EndKey(); tbl = ActiveDocument.Tables:Add(7, 10) end
tbl.Name = "Base_Data"
tbl:Replace(''' + json.dumps(ROWS, ensure_ascii=False).replace('[', '{').replace(']', '}') + ''')
tbl:SetHeaderRow(true)
tbl:SetRowFill(1, "#f7f6f3")
ActiveDocument:Message("Restored the 6-row sample Base_Data · press a view button or reopen the note to redraw")
'''

body = []
body.append(t('▤', 30, FAINT) + t('\nDatabase Views — Showcase\n', 26, INK, True))
body.append(t('A Database-style database inside a QoWrite note: one source table (Base_Data) and the views Luau draws from it — '
              'table, board, gallery, list, calendar, timeline, chart — plus rollups, live {{column}} values, vault notes and QoqoroSheet sync. '
              'Every view is drawn again when the note opens; a button redraws one.\n\n', 10.5, MUTED))
props = [('◉', 'Status', 'In Progress'), ('⚑', 'Priority', 'High'), ('☺', 'Owner', 'Ana'), ('◷', 'Due', '2026-12-20'), ('≡', 'Tags', 'views, bases, qosheet')]
for i, (icon, name, value) in enumerate(props):
    body.append(t(f'{icon}  {name}   ', 10, MUTED) + field(name, value, 10.5) + t('\n' if i in (2, 4) else '          ', 10.5))

body.append(heading('⚙', 'Database settings', 'These fields configure every view. Edit a value, then press a view button.'))
settings = [('BaseName', 'QOQORO Product Roadmap'), ('BaseFilter', 'Status!=Blocked OR Priority=High'), ('BaseSort', 'Priority:desc,Due:asc'),
            ('BaseGroupBy', 'Status'), ('BaseSubtaskCol', 'Parent'), ('BaseRelationCol', 'Parent'), ('BaseRollupCol', 'Budget'),
            ('BaseChartX', 'Status'), ('BaseChartY', 'Budget'), ('BaseChartAgg', 'sum'), ('BaseSheetPath', 'bases/showcase-roadmap.csv'),
            ('BaseStorage', 'auto')]
for i, (n, v) in enumerate(settings):
    body.append(t(n + '  ', 9.5, FAINT) + field(n, v, 10, '#2383e2') + t('      ' if i % 3 != 2 else '\n', 10))

grid = ['<table cols="4" borderradius="0" paddingtop="4" paddingright="4" paddingbottom="4" paddingleft="0" cw="260 260 260 260" x="0" y="0" w="1040" h="40" '
        f'size="10" color="{INK}" border="rgba(0,0,0,0)" fill="#ffffff" responsive="stack">']
for r in range(3):
    grid.append('<row>' + ''.join(f'<cell fill="#ffffff">{button(*BUTTONS[r * 4 + c])}</cell>' for c in range(4)) + '</row>')
grid.append('</table>')
body.append(t('\n', 6) + ''.join(grid))

body.append(heading('▤', 'Base_Data — source records', 'The views read this table. Change a cell (a formula starts with =, e.g. =ROUND({Budget}/100,1)), then press a view button.'))
body.append(data_table('Base_Data', [180, 90, 70, 60, 90, 90, 70, 55, 160, 175], ROWS))
body.append(heading('↗', 'Base_Related — related tracks', 'Looked up by name from the rollups view.'))
body.append(data_table('Base_Related', [300, 180, 140, 240, 180], RELATED))

for icon, title, name, note in [
    ('▦', 'Table', 'table', ''), ('▤', 'Board', 'board', ''), ('▣', 'Gallery', 'gallery', ''), ('≡', 'List', 'list', ''),
    ('◷', 'Calendar', 'calendar', ''), ('▬', 'Timeline', 'timeline', ''), ('▮', 'Chart', 'chart', ''),
    ('↗', 'Relations, lookups & rollups', 'rollups', ''),
]:
    body.append(heading(icon, title, note) + markers(name))

body.append(heading('{ }', 'Live {{column}} placeholders',
                    'The template below is drawn with values from the active row; {{Row name.Column}} reads another row. Change the active row or the template, then press Live placeholders.'))
body.append(t('Template  ', 9.5, FAINT) + field('BaseLiveTemplate',
    'Lead item {{Name}} is {{Status}} ({{Priority}} priority), owned by {{Owner}} — budget {{Budget}}, due {{Due}}. '
    'The sheet bridge is owned by {{Sheet Sync Bridge.Owner}} and is {{Sheet Sync Bridge.Status}}.', 10, MUTED) + t('\n', 10))
body.append(t('Active row  ', 9.5, FAINT) + field('BaseActiveRow', '1', 10, '#2383e2') + t('      Records  ', 9.5, FAINT) + field('BaseTotalRows', '6', 10, INK, True)
            + t('      Done  ', 9.5, FAINT) + field('BaseDoneCount', '1', 10, INK, True) + t('      Completion  ', 9.5, FAINT) + field('BaseCompletionPct', '17%', 10, INK, True) + t('\n', 10))
body.append(markers('live'))

body.append(heading('⌂', 'Vault notes as a base', 'Every .qnote in BaseFolder becomes a row, its named fields the columns. Double-tap a note to open it.'))
body.append(t('BaseFolder  ', 9.5, FAINT) + field('BaseFolder', 'Course Tracker', 10, '#2383e2') + t('\n', 10))
body.append(markers('vault'))

body.append(heading('⇄', 'QoqoroSheet', 'Open in QoqoroSheet edits Base_Data as a spreadsheet; Push saves it to BaseSheetPath (server or IndexedDB vault) and Pull reads it back.'))
body.append(t('In QoqoroSheet, Templates › “Database Views — Format & Aggregate Sheet” styles the header row and adds SUM / COUNTA totals.\n', 10, MUTED))
body.append(t('Last sync  ', 9.5, FAINT) + field('BaseLastSync', 'not yet', 10, MUTED) + t('\n\n', 10))
body.append(field('nb_signature', '\u200b', 1, '#ffffff') + t('\n', 1, '#ffffff'))

programs = [{'name': p['name'], 'source': json.dumps({'language': 'lua', 'source': p['source']})} for p in PROGRAMS]
programs.insert(len(programs) - 1, {'name': 'Showcase: Restore Sample Base_Data', 'source': json.dumps({'language': 'lua', 'source': RESTORE})})
meta = {'pageSize': 'blog', 'orientation': 'portrait', 'marginTop': 40.0, 'marginBottom': 64.0, 'marginLeft': 56.0, 'marginRight': 56.0,
        'blogWidth': 1160, 'pageColor': '#ffffff', 'responsivePage': True, 'programs': programs}
doc = ('<?xml version="1.0" encoding="UTF-8"?><qnote v="1" fontsizeunit="pt"><doc qnote-meta="' + esc(json.dumps(meta, ensure_ascii=False, separators=(',', ':')))
       + '">' + ''.join(body) + '</doc></qnote>')
open(OUT, 'w', encoding='utf-8').write(doc)
print('wrote', OUT, len(doc), 'bytes ·', len(programs), 'programs')
