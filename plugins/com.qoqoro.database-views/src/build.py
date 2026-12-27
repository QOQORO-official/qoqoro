"""Build com.qoqoro.database-views from src/: every view program is lib.luau +
views.luau + a short main, written into manifest.xml (programs 1-11, in menu
order) and into src/programs.json (the same programs plus AutoOpen and the
showcase's Restore Sample, for build_showcase.py).

    python3 src/build.py          (from the plugin folder)
"""
import json, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
LIB = open(os.path.join(HERE, 'lib.luau'), encoding='utf-8').read()
VIEWS = open(os.path.join(HERE, 'views.luau'), encoding='utf-8').read()

# views.luau in sections ("-- ── Table ──" …): a program takes only the views it draws.
_parts = re.split(r'(?m)^(?=-- ── )', VIEWS)
COMMON = _parts[0] + _parts[1]          # header comment + shared helpers
SECTIONS = {}
for _p in _parts[2:]:
	_first = _p.split('\n', 1)[0].lower().replace('-- ── ', '').split()[0].strip(',')
	SECTIONS[{'relations': 'rollups', '{{column}}': 'live'}.get(_first, _first)] = _p
NEEDS = {'timeline': ['calendar', 'timeline']}
def views_for(names):
	seen, out = set(), [COMMON]
	for n in names:
		for dep in NEEDS.get(n, [n]):
			if dep not in seen:
				seen.add(dep); out.append(SECTIONS[dep])
	return ''.join(out)
MANIFEST = os.path.join(ROOT, 'manifest.xml')
manifest = open(MANIFEST, encoding='utf-8').read()

PROGRAM_RE = re.compile(r'(<program name="([^"]*)"[^>]*?description=")([^"]*)("[^>]*><!\[CDATA\[)(.*?)(\]\]></program>)', re.S)
old = {m.group(2): m.group(5) for m in PROGRAM_RE.finditer(manifest)}
old_by_index = [m.group(5) for m in PROGRAM_RE.finditer(manifest)]

def view(*names):
    """Main for view programs: render each named view into its section."""
    calls = {
        'table': ('table', 'renderTable(base)'), 'board': ('board', 'renderBoard(base)'),
        'gallery': ('gallery', 'renderGallery(base)'), 'list': ('list', 'renderList(base)'),
        'calendar': ('calendar', 'renderCalendar(base)'), 'timeline': ('timeline', 'renderTimeline(base)'),
        'chart': ('chart', 'renderChart(base)'), 'rollups': ('rollups', 'renderRollups(base)'),
    }
    lines = ['local base = loadBase()']
    for n in names:
        key, call = calls[n]
        lines.append(f'do local xml, note = {call}; putView("{key}", xml, note) end')
    lines.append(f'print("Database Views: rendered {", ".join(names)} for " .. #base.records .. " record(s)")')
    return '\n'.join(lines) + '\n'

LIVE = '''local base = loadBase()
if fieldVal("BaseLiveTemplate", "") ~= "" then
	local xml, note = renderLive(base)
	putView("live", xml, note)
	print("Database Views: live placeholders resolved (" .. note .. ")")
else
	-- No BaseLiveTemplate field: replace literal {{Column}} / {{Row.Column}} text once (older documents).
	local active, replaced = activeRecord(base), 0
	for _, h in base.headers do
		local token = "{{" .. h .. "}}"
		if string.find(ActiveDocument.Text, token, 1, true) then
			ActiveDocument:ReplaceAll(token, fmtValue(base, h, active[h]), true); replaced += 1
		end
	end
	for _, r in base.records do
		for _, h in base.headers do
			local token = "{{" .. r[base.title] .. "." .. h .. "}}"
			if string.find(ActiveDocument.Text, token, 1, true) then
				ActiveDocument:ReplaceAll(token, fmtValue(base, h, r[h]), true); replaced += 1
			end
		end
	end
	updateKpis(base)
	print("Database Views: replaced " .. replaced .. " placeholder(s); add a BaseLiveTemplate field to keep them live")
end
'''

VAULT = '''if string.lower(fieldVal("BaseVaultTarget", "")) == "base_data" then
	-- Replace Base_Data with the notes (the older behaviour), then save the sheet.
	if not Vault.Available then error("Vault is unavailable: " .. tostring(Vault.Error), 2) end
	local folder = fieldVal("BaseFolder", "")
	if folder == "" then error("Set the BaseFolder field to the vault folder whose notes to index.", 2) end
	local files = Vault:Files(folder)
	if #files == 0 then print("No .qnote notes in '" .. folder .. "'"); return end
	local cols = {"Name"}
	local seen = {Name = true, Path = true}
	for _, f in files do for k in f.Fields do if not seen[k] then seen[k] = true; table.insert(cols, k) end end end
	table.insert(cols, "Path")
	local rows = {cols}
	for _, f in files do
		local row = {}
		for _, c in cols do
			table.insert(row, c == "Name" and f.Name or (c == "Path" and f.Path or tostring(f.Fields[c] or "")))
		end
		table.insert(rows, row)
	end
	local tbl = findTable("Base_Data") or (#ActiveDocument.Tables >= 1 and ActiveDocument.Tables(1) or nil)
	if not tbl then Selection:EndKey(); tbl = ActiveDocument.Tables:Add(math.clamp(#rows, 1, 100), math.clamp(#cols, 1, 20)) end
	tbl.Name = "Base_Data"
	tbl:Replace(rows)
	tbl:SetHeaderRow(true)
	tbl:SetRowFill(1, "#f7f6f3")
	print("Indexed " .. #files .. " note(s) from '" .. folder .. "' into Base_Data")
else
	local xml, note = renderVault()
	putView("vault", xml, note)
	print("Database Views: vault notes view — " .. note)
end
'''

AUTO = '''-- Database Views · AutoOpen: the views are drawn again when the note opens, but only
-- when Base_Data, Base_Related or a setting changed since the last time (a fingerprint
-- in the hidden nb_signature field); the vault-notes view is always refreshed.
local base = loadBase()
local parts = {}
for _, r in base.records do for _, h in base.headers do table.insert(parts, r[h]) end end
for _, h in base.headers do table.insert(parts, h) end
local rel = findTable("Base_Related")
if rel then
	local recs, hs = rel:ToRecords()
	for _, r in recs do for _, h in hs do table.insert(parts, tostring(r[h] or "")) end end
end
for _, n in {"BaseFilter", "BaseSort", "BaseGroupBy", "BaseSubtaskCol", "BaseRelationCol", "BaseRollupCol", "BaseChartX",
		"BaseChartY", "BaseChartAgg", "BaseLiveTemplate", "BaseActiveRow", "BaseCalendarMonth", "BaseName"} do
	table.insert(parts, fieldVal(n, ""))
end
local text, h1, h2 = table.concat(parts, "\\u{1F}"), 5381, 52711
for i = 1, #text do
	local b = string.byte(text, i)
	h1 = (h1 * 33 + b) % 2147483647
	h2 = (h2 * 31 + b) % 2147483629
end
local signature = "v1:" .. #text .. ":" .. h1 .. ":" .. h2
local fresh = not ActiveDocument.Fields:Has("nb_signature") or fieldVal("nb_signature", "") ~= signature
local drawn = 0
if fresh then
	for _, v in {{"table", renderTable}, {"board", renderBoard}, {"gallery", renderGallery}, {"list", renderList},
			{"calendar", renderCalendar}, {"timeline", renderTimeline}, {"chart", renderChart}, {"rollups", renderRollups}} do
		if ActiveDocument.Fields:Has("nb_" .. v[1]) then
			local xml, note = v[2](base)
			putView(v[1], xml, note)
			drawn += 1
		end
	end
	if ActiveDocument.Fields:Has("nb_live") and fieldVal("BaseLiveTemplate", "") ~= "" then
		local xml, note = renderLive(base); putView("live", xml, note); drawn += 1
	end
	if ActiveDocument.Fields:Has("nb_signature") then ActiveDocument.Fields("nb_signature").Value = signature end
end
if ActiveDocument.Fields:Has("nb_vault") then
	local xml, note = renderVault(); putView("vault", xml, note)
end
ActiveDocument:Message("Database Views · " .. #base.records .. " records · " .. (fresh and (drawn .. " views redrawn") or "views up to date"))
'''

def tweak_sheet(src):
	return src.replace('"#ede9fe"', '"#f7f6f3"')

def program(main, views):
	return '\n' + LIB + '\n' + views_for(views) + '\n-- ── main ──\n' + main

PROGRAMS = [
	# (manifest name, description, source)
	('Bases: Table View (Formulas, Filter, Sort & Summary)',
	 'Database-style table: formulas, AND/OR filter, multi-column sort, sub-items, typed columns (tags, people, dates, $, ☑) and a calculations row.',
	 program(view('table'), ['table'])),
	('Bases: Board View (Kanban)', 'Kanban lanes by BaseGroupBy with coloured lane tags, counts and property cards.', program(view('board'), ['board'])),
	('Bases: Gallery & List View', 'Card gallery (3 per row, colour band by status) and a single-line list with property chips.', program(view('gallery', 'list'), ['gallery', 'list'])),
	('Bases: Calendar & Timeline (Gantt) View', 'Month calendar by the due date, and a day/week Gantt timeline from start to due.', program(view('calendar', 'timeline'), ['calendar', 'timeline'])),
	('Bases: Chart View (Summary + Diagram)', 'Horizontal bar chart of BaseChartAgg(BaseChartY) by BaseChartX, with values and shares.', program(view('chart'), ['chart'])),
	('Bases: Open in Embedded QoqoroSheet', None, tweak_sheet(old_by_index[5])),
	('Bases: Sync Table -> QoqoroSheet (Server / IndexedDB)', None, tweak_sheet(old_by_index[6])),
	('Bases: Sync QoqoroSheet -> Table (Server / IndexedDB)', None, tweak_sheet(old_by_index[7])),
	('Bases: Relations, Lookups, Rollups & Subtasks', 'Sub-item rollups (sum, average, min–max, done) over BaseRelationCol, plus lookups into Base_Related and target checks.', program(view('rollups'), ['rollups'])),
	('Bases: Resolve {{column}} Live Placeholders', 'Draws the BaseLiveTemplate text with {{Column}} / {{Row.Column}} values from the active row, and updates the KPI fields.', program(LIVE, ['live'])),
	('Bases: Vault Notes -> Base Table', 'A table of the .qnote notes in BaseFolder and their fields, each linked to its note (BaseVaultTarget=Base_Data replaces Base_Data instead).', program(VAULT, ['vault'])),
]

def xml_attr(s):
	return s.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;').replace('"', '&quot;')

matches = list(PROGRAM_RE.finditer(manifest))
assert len(matches) == 11, len(matches)
out, at = [], 0
for m, (name, desc, src) in zip(matches, PROGRAMS):
	out.append(manifest[at:m.start()])
	assert ']]>' not in src
	out.append(m.group(1) + (xml_attr(desc) if desc else m.group(3)) + m.group(4) + src.rstrip('\n') + '\n' + m.group(6))
	at = m.end()
out.append(manifest[at:])
manifest = ''.join(out)

# The tracker template: live placeholders as a BaseLiveTemplate field ({Column}:
# a template fills in {{…}} as its own variables) and a section for each.
old_live = ('  {"type": "text", "content": "Lead item: {{Name}} — Status: {{Status}} (Priority: {{Priority}}, Budget: {{Budget}}, Due: {{Due}})\\n'
            'Use Right-Click on the table -> Database Views to switch Views or open the embedded QoqoroSheet editor.\\n"}')
new_live = ('  {"type": "text", "content": "Template: "},\n'
            '  {"type": "custom_field", "name": "BaseLiveTemplate", "value": "Lead item {Name} is {Status} ({Priority} priority), owned by {Owner}, budget {Budget}, due {Due}."},\n'
            '  {"type": "text", "content": "\\nRight-click the table → Database Views → Live placeholders draws it below; the other items draw each view.\\n"}')
if old_live in manifest:
	manifest = manifest.replace(old_live, new_live)
open(MANIFEST, 'w', encoding='utf-8').write(manifest)

showcase = [(n, s) for n, _, s in PROGRAMS]
showcase.append(('Showcase: Restore Sample Base_Data', None))
showcase.append(('AutoOpen', program(AUTO, ['table', 'board', 'gallery', 'list', 'calendar', 'timeline', 'chart', 'rollups', 'live', 'vault'])))
json.dump([{'name': n, 'source': s} for n, s in showcase if s is not None], open(os.path.join(HERE, 'programs.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('manifest programs:', len(matches), '· programs.json:', len([1 for _, s in showcase if s]), '· sizes:', [len(s) for _, s in showcase if s])
