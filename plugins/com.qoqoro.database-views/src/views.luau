-- ── Database Views · views (each returns QNote XML for putView) ──

-- Column widths by property type, scaled to the view width.
local TYPE_W = {title = 205, status = 105, select = 80, person = 78, date = 108, currency = 82, number = 62,
	formula = 62, checkbox = 52, relation = 160, text = 140}
local function scaled(ws, total)
	local sum = 0
	for _, w in ws do sum += w end
	local out = {}
	for _, w in ws do table.insert(out, math.floor(w * total / sum)) end
	return out
end
local function firstOfType(base, ty, prefer)
	if prefer and base.types[prefer] == ty then return prefer end
	for _, h in base.headers do if base.types[h] == ty then return h end end
	return nil
end
local function dateCols(base)
	local startCol, endCol
	for _, h in base.headers do
		if base.types[h] == "date" then
			local l = string.lower(h)
			if l:find("start") or l:find("begin") then startCol = startCol or h
			elseif l:find("due") or l:find("end") or l:find("deadline") then endCol = endCol or h
			elseif not endCol then endCol = h end
		end
	end
	return startCol, endCol or startCol
end
local function groupOrder(base, col, records)
	local seen, values = {}, {}
	local canon = {"not started", "todo", "to do", "backlog", "open", "in progress", "doing", "review", "blocked", "done", "complete", "completed",
		"critical", "urgent", "high", "medium", "normal", "low"}
	local present = {}
	for _, r in records do present[lower(r[col])] = r[col] end
	for _, c in canon do
		if present[c] and not seen[c] then seen[c] = true; table.insert(values, present[c]) end
	end
	for _, r in records do
		local k = lower(r[col])
		if not seen[k] then seen[k] = true; table.insert(values, r[col]) end
	end
	return values
end

-- ── Table ──
local function renderTable(base)
	local rows = viewRecords(base)
	local ws = {}
	for _, h in base.headers do table.insert(ws, TYPE_W[base.types[h]] or 140) end
	ws = scaled(ws, VIEW_W)
	local out = {}
	local head = {}
	for _, h in base.headers do table.insert(head, cell(headerXml(base, h), {borders = borders(LINE, {"t", "b", "r"})})) end
	table.insert(out, table.concat(head))
	for _, r in rows do
		local line = {}
		for ci, h in base.headers do
			local xml
			if ci == 1 then
				local depth = r.__depth or 0
				xml = (depth > 0 and R(string.rep("    ", depth - 1) .. "  ↳  ", {size = 10, color = FAINT}) or "")
					.. R(r[h], {size = 10.5, bold = depth == 0})
			else xml = valueXml(base, h, r[h], 10, {align = "right"}) end   -- numbers right-aligned in their column
			table.insert(line, cell(xml, {borders = borders(LINE, {"b", "r"})}))
		end
		table.insert(out, table.concat(line))
	end
	-- The calculations row: only where it means something.
	local foot = {}
	for ci, h in base.headers do
		local ty, label = base.types[h], ""
		if ci == 1 then label = "COUNT  " .. tostring(#rows)
		else
			local nums, on, bools = {}, 0, 0
			for _, r in rows do
				if ty == "checkbox" then
					bools += 1
					if lower(r[h]) == "true" or lower(r[h]) == "yes" then on += 1 end
				else
					local n = toNum(r[h]); if n then table.insert(nums, n) end
				end
			end
			if ty == "checkbox" and bools > 0 then label = `☑ {math.floor(on * 100 / bools + 0.5)}%`
			elseif ty == "currency" and #nums > 0 then
				local s = 0; for _, n in nums do s += n end
				label = "SUM  $" .. fmtNumber(s, 2)
			elseif (ty == "number" or ty == "formula") and #nums > 0 then
				local s = 0; for _, n in nums do s += n end
				label = "AVG " .. fmtNumber(s / #nums, 1)
			end
		end
		table.insert(foot, cell(R(label, {size = 8.5, color = FAINT}), {borders = false}))
	end
	table.insert(out, table.concat(foot))
	return tableXml(ws, out, {responsive = "scroll"}), viewCaption(base, #rows)
end

-- ── Board (Kanban) ──
local function cardXml(base, r, skip)
	local parts = {R(r[base.title], {size = 10.5, bold = true})}
	local tags = {}
	for _, h in base.headers do
		local ty = base.types[h]
		if h ~= skip and (ty == "status" or ty == "select") and trim(r[h]) ~= "" then table.insert(tags, pill(r[h], 8.5)) end
	end
	if #tags > 0 then table.insert(parts, R("\n", {size = 5}) .. table.concat(tags, R("  ", {size = 8}))) end
	local meta = {}
	local person = firstOfType(base, "person")
	if person and trim(r[person]) ~= "" then table.insert(meta, personXml(r[person], 9)) end
	local _, due = dateCols(base)
	if due and trim(r[due]) ~= "" then table.insert(meta, R("◷ " .. fmtDate(r[due], true), {size = 9, color = MUTED})) end
	if #meta > 0 then table.insert(parts, R("\n", {size = 9}) .. table.concat(meta, R("   ", {size = 9}))) end
	local money = firstOfType(base, "currency")
	if money and trim(r[money]) ~= "" then table.insert(parts, R("\n" .. fmtValue(base, money, r[money]), {size = 9, color = MUTED})) end
	return table.concat(parts)
end
local function renderBoard(base)
	local col = base.cfg.groupBy
	if not base.types[col] then col = firstOfType(base, "status") or firstOfType(base, "select") or base.headers[2] end
	local rows = viewRecords(base)
	local groups = groupOrder(base, col, rows)
	if #groups > 6 then groups = {table.unpack(groups, 1, 6)} end
	local lanes, depth = {}, 0
	for i, g in groups do
		lanes[i] = {}
		for _, r in rows do if lower(r[col]) == lower(g) then table.insert(lanes[i], r) end end
		depth = math.max(depth, #lanes[i])
	end
	local laneW, gap = math.floor((VIEW_W - 14 * (#groups - 1)) / #groups), 14
	local ws = {}
	for i = 1, #groups do
		table.insert(ws, laneW)
		if i < #groups then table.insert(ws, gap) end
	end
	local out, head = {}, {}
	for i, g in groups do
		local label = trim(g) == "" and "No " .. col or g
		table.insert(head, cell(pill(label, 9) .. R("   " .. tostring(#lanes[i]), {size = 9, color = FAINT}), {borders = false}))
		if i < #groups then table.insert(head, cell("", {borders = false})) end
	end
	table.insert(out, table.concat(head))
	for k = 1, math.max(depth, 1) do
		local line = {}
		for i = 1, #groups do
			local r = lanes[i][k]
			if r then table.insert(line, cell(cardXml(base, r, col), {borders = borders("#e3e2df")}))
			else table.insert(line, cell("", {fill = SOFT, borders = false})) end
			if i < #groups then table.insert(line, cell("", {borders = false})) end
		end
		table.insert(out, table.concat(line))
	end
	return tableXml(ws, out, {pad = {8, 10, 8, 10}, responsive = "scroll"}), `grouped by {col}  ·  ` .. viewCaption(base, #rows)
end

-- ── Gallery ──
local function renderGallery(base)
	local rows = viewRecords(base)
	local per, gap = (VIEW_W >= 760 and 3 or 2), 20
	local cardW = math.floor((VIEW_W - gap * (per - 1)) / per)
	local ws = {}
	for i = 1, per do table.insert(ws, cardW); if i < per then table.insert(ws, gap) end end
	local status = firstOfType(base, "status") or firstOfType(base, "select")
	local start, due = dateCols(base)
	local out = {}
	for i = 1, #rows, per do
		local line = {}
		for k = 0, per - 1 do
			local r = rows[i + k]
			if r then
				local accent = colorOf(status and r[status] or "")[3]
				local xml = {R(r[base.title], {size = 11.5, bold = true})}
				local tags = {}
				for _, h in base.headers do
					local ty = base.types[h]
					if (ty == "status" or ty == "select") and trim(r[h]) ~= "" then table.insert(tags, pill(r[h], 8.5)) end
				end
				if #tags > 0 then table.insert(xml, R("\n", {size = 6}) .. table.concat(tags, R("  ", {size = 8}))) end
				local person = firstOfType(base, "person")
				if person and trim(r[person]) ~= "" then table.insert(xml, R("\n", {size = 9}) .. personXml(r[person], 9.5)) end
				if start and due and trim(r[due]) ~= "" then
					table.insert(xml, R("\n◷  " .. (trim(r[start]) ~= "" and fmtDate(r[start], true) .. " → " or "") .. fmtDate(r[due]), {size = 9, color = MUTED}))
				end
				local money = firstOfType(base, "currency")
				if money and trim(r[money]) ~= "" then table.insert(xml, R("\n" .. fmtValue(base, money, r[money]), {size = 9, color = MUTED})) end
				table.insert(line, cell(table.concat(xml), {borders = `t:solid|4|{accent}~r:solid|1|#e3e2df~b:solid|1|#e3e2df~l:solid|1|#e3e2df`}))
			else table.insert(line, cell("", {borders = false})) end
			if k < per - 1 then table.insert(line, cell("", {borders = false})) end
		end
		table.insert(out, table.concat(line))
		if i + per <= #rows then
			local spacer = {}
			for k = 1, #ws do table.insert(spacer, cell(R("", {size = 3}), {borders = false})) end
			table.insert(out, table.concat(spacer))
		end
	end
	return tableXml(ws, out, {pad = {10, 12, 10, 12}, responsive = "cards"}), viewCaption(base, #rows)
end

-- ── List ──
local function renderList(base)
	local rows = viewRecords(base)
	local out = {}
	for _, r in rows do
		local chips = {}
		for _, h in base.headers do
			local ty = base.types[h]
			if h ~= base.title and trim(r[h]) ~= "" then
				if ty == "status" or ty == "select" then table.insert(chips, pill(r[h], 8.5))
				elseif ty == "person" then table.insert(chips, personXml(r[h], 9))
				elseif ty == "date" then table.insert(chips, R(fmtDate(r[h], true), {size = 9, color = MUTED}))
				elseif ty == "currency" then table.insert(chips, R(fmtValue(base, h, r[h]), {size = 9, color = MUTED}))
				elseif ty == "checkbox" then
					if lower(r[h]) == "true" then table.insert(chips, R("☑ " .. h, {size = 9, color = "#448361"})) end
				end
			end
		end
		local depth = r.__depth or 0
		local lead = depth > 0 and R(string.rep("    ", depth) .. "↳ ", {size = 10, color = FAINT}) or R("▤  ", {size = 10, color = FAINT})
		table.insert(out, cell(lead .. R(r[base.title], {size = 10.5, bold = depth == 0}) .. R("      ", {size = 9})
			.. table.concat(chips, R("   ", {size = 9})), {borders = borders(LINE, {"b"})}))
	end
	return tableXml({VIEW_W}, out, {pad = {6, 6, 6, 6}}), viewCaption(base, #rows)
end

-- ── Calendar (month grid) ──
local function dayOfWeek(y, m, d) -- 1 = Monday … 7 = Sunday
	local t = {0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4}
	if m < 3 then y -= 1 end
	local w = (y + y // 4 - y // 100 + y // 400 + t[m] + d) % 7 -- 0 = Sunday
	return w == 0 and 7 or w
end
local function daysIn(y, m)
	local dm = {31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}
	if m == 2 and ((y % 4 == 0 and y % 100 ~= 0) or y % 400 == 0) then return 29 end
	return dm[m]
end
local function renderCalendar(base)
	local rows = viewRecords(base)
	local _, due = dateCols(base)
	if not due then return tableXml({VIEW_W}, {cell(caption("No date column in Base_Data."))}), "" end
	local month = fieldVal("BaseCalendarMonth", "")
	local y, m = month:match("^(%d%d%d%d)%-(%d%d)$")
	if not y then
		for _, r in rows do
			y, m = trim(r[due]):match("^(%d%d%d%d)%-(%d%d)")
			if y then break end
		end
	end
	if not y then y, m = ActiveDocument.Now:match("^(%d%d%d%d)%-(%d%d)") end
	y, m = tonumber(y), tonumber(m)
	local status = firstOfType(base, "status") or firstOfType(base, "select")
	local byDay, undated = {}, {}
	for _, r in rows do
		local ry, rm, rd = trim(r[due]):match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
		if ry and tonumber(ry) == y and tonumber(rm) == m then
			local d = tonumber(rd)
			byDay[d] = byDay[d] or {}
			table.insert(byDay[d], r)
		elseif not ry then table.insert(undated, r) end
	end
	local ws = scaled({1, 1, 1, 1, 1, 1, 1}, VIEW_W)
	local out, head = {}, {}
	for _, n in {"Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"} do table.insert(head, cell(R(n, {size = 9, color = MUTED}), {borders = borders(LINE, {"b"})})) end
	table.insert(out, table.concat(head))
	local first = dayOfWeek(y, m, 1)
	local total = daysIn(y, m)
	local day = 1 - (first - 1)
	while day <= total do
		local line = {}
		for _ = 1, 7 do
			if day < 1 or day > total then table.insert(line, cell("", {fill = SOFT, borders = borders(LINE)}))
			else
				local xml = R(tostring(day), {size = 9, color = MUTED})
				for _, r in (byDay[day] or {}) do
					local c = colorOf(status and r[status] or "")
					xml ..= R("\n", {size = 4}) .. R(NBSP .. r[base.title] .. NBSP, {size = 8.5, color = c[2], fill = c[1]})
				end
				table.insert(line, cell(xml, {borders = borders(LINE)}))
			end
			day += 1
		end
		table.insert(out, table.concat(line))
	end
	local note = `{MONTHS[m]} {y}  ·  by {due}`
	if #undated > 0 then note ..= `  ·  {#undated} without a date` end
	return tableXml(ws, out, {pad = {6, 6, 10, 6}, responsive = "scroll"}), note
end

-- ── Timeline (Gantt) ──
local function dayNumber(s) -- days since 1970-01-01
	local y, m, d = trim(s):match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
	if not y then return nil end
	y, m, d = tonumber(y), tonumber(m), tonumber(d)
	if m <= 2 then y -= 1; m += 12 end
	return 365 * y + y // 4 - y // 100 + y // 400 + (153 * (m - 3) + 2) // 5 + d - 719469
end
local function renderTimeline(base)
	local rows = viewRecords(base)
	local startCol, endCol = dateCols(base)
	if not endCol then return tableXml({VIEW_W}, {cell(caption("No date columns in Base_Data."))}), "" end
	startCol = startCol or endCol
	local lo, hi
	for _, r in rows do
		local a, b = dayNumber(r[startCol]) or dayNumber(r[endCol]), dayNumber(r[endCol]) or dayNumber(r[startCol])
		if a then lo = math.min(lo or a, a); hi = math.max(hi or b, b) end
	end
	if not lo then return tableXml({VIEW_W}, {cell(caption("No dated records."))}), "" end
	local step = (hi - lo) > 45 and 7 or 1
	local n = (hi - lo) // step + 1
	local labelW = math.min(210, math.floor(VIEW_W * 0.26))
	local ws = {labelW}
	for _ = 1, n do table.insert(ws, (VIEW_W - labelW) / n) end
	local status = firstOfType(base, "status") or firstOfType(base, "select")
	-- the date under each column, from the first record date
	local firstDate
	for _, r in rows do
		for _, c in {startCol, endCol} do
			if dayNumber(r[c]) == lo then firstDate = trim(r[c]) end
		end
	end
	local fy, fm, fd = firstDate:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
	fy, fm, fd = tonumber(fy), tonumber(fm), tonumber(fd)
	local labels, weekend = {}, {}
	local cy, cmo, cd = fy, fm, fd
	for i = 1, n do
		labels[i] = step == 1 and tostring(cd) or fmtDate(string.format("%04d-%02d-%02d", cy, cmo, cd), true)
		weekend[i] = step == 1 and dayOfWeek(cy, cmo, cd) >= 6
		for _ = 1, step do
			cd += 1
			if cd > daysIn(cy, cmo) then cd = 1; cmo += 1; if cmo > 12 then cmo = 1; cy += 1 end end
		end
	end
	local out, head = {}, {}
	table.insert(head, cell(R(`{MONTHS[fm]} {fy}`, {size = 9, color = MUTED, bold = true}), {borders = borders(LINE, {"b", "r"})}))
	for i = 1, n do
		table.insert(head, cell(R(labels[i], {size = 7.5, color = FAINT, align = "center"}), {fill = weekend[i] and SOFT or "#ffffff", borders = borders(LINE, {"b"})}))
	end
	table.insert(out, table.concat(head))
	for _, r in rows do
		local a = dayNumber(r[startCol]) or dayNumber(r[endCol])
		local b = dayNumber(r[endCol]) or a
		local depth = r.__depth or 0
		local label = (depth > 0 and R(string.rep("  ", depth) .. "↳ ", {size = 9, color = FAINT}) or "")
			.. R(r[base.title], {size = 9.5, bold = depth == 0})
		local line = {cell(label, {borders = borders(LINE, {"b", "r"})})}
		local c = colorOf(status and r[status] or "")
		for i = 1, n do
			local d0 = lo + (i - 1) * step
			local on = a and d0 + step - 1 >= a and d0 <= b
			local fill = on and c[3] or (weekend[i] and SOFT or "#ffffff")
			table.insert(line, cell(R("", {size = 7}), {fill = fill, borders = borders(on and fill or LINE, {"b"})}))
		end
		table.insert(out, table.concat(line))
	end
	return tableXml(ws, out, {pad = {5, 1, 5, 1}, responsive = "scroll"}), `{startCol} → {endCol}  ·  one column per {step == 1 and "day" or "week"}  ·  colour = {status or "record"}`
end

-- ── Chart (horizontal bars) ──
local function renderChart(base)
	local rows = viewRecords(base)
	local x, y, agg = base.cfg.chartX, base.cfg.chartY, base.cfg.chartAgg
	if not base.types[x] then x = firstOfType(base, "status") or base.headers[2] end
	local yNum = base.types[y] == "currency" or base.types[y] == "number" or base.types[y] == "formula"
	if not yNum then agg = "count" end
	local groups = groupOrder(base, x, rows)
	local vals, maxV, total = {}, 0, 0
	for i, g in groups do
		local list = {}
		for _, r in rows do if lower(r[x]) == lower(g) then table.insert(list, toNum(r[y]) or 0) end end
		local v = 0
		if agg == "count" then v = #list
		elseif #list > 0 then
			local s, lo2, hi2 = 0, list[1], list[1]
			for _, q in list do s += q; lo2 = math.min(lo2, q); hi2 = math.max(hi2, q) end
			v = (agg == "avg" and s / #list) or (agg == "min" and lo2) or (agg == "max" and hi2) or s
		end
		vals[i] = v
		maxV = math.max(maxV, v)
		total += v
	end
	local bars = VIEW_W >= 760 and 24 or 14
	local ws = {170}
	for _ = 1, bars do table.insert(ws, 25) end
	table.insert(ws, 110); table.insert(ws, 90)
	ws = scaled(ws, VIEW_W)
	local function fmtV(v) return (base.types[y] == "currency" and agg ~= "count") and "$" .. fmtNumber(v, 2) or fmtNumber(v, 1) end
	local out = {}
	for i, g in groups do
		local c = colorOf(g)
		local filled = maxV > 0 and math.max(1, math.floor(vals[i] * bars / maxV + 0.5)) or 0
		local line = {cell(pill(trim(g) == "" and "(empty)" or g, 9), {borders = false})}
		for k = 1, bars do table.insert(line, cell(R("", {size = 9}), {fill = k <= filled and c[3] or "#ffffff", borders = false})) end
		table.insert(line, cell(R(fmtV(vals[i]), {size = 10, bold = true, align = "right"}), {borders = false}))
		table.insert(line, cell(R(total > 0 and string.format("%d%%", math.floor(vals[i] * 100 / total + 0.5)) or "", {size = 9, color = FAINT}), {borders = false}))
		table.insert(out, table.concat(line))
	end
	local footer = {cell(R("Total", {size = 9, color = MUTED}), {borders = borders(LINE, {"t"})})}
	for _ = 1, bars do table.insert(footer, cell("", {borders = borders(LINE, {"t"})})) end
	table.insert(footer, cell(R(fmtV(total), {size = 10, bold = true, align = "right"}), {borders = borders(LINE, {"t"})}))
	table.insert(footer, cell(R(`{#rows} records`, {size = 9, color = FAINT}), {borders = borders(LINE, {"t"})}))
	table.insert(out, table.concat(footer))
	local what = agg == "count" and "count of records" or `{string.upper(agg)} of {y}`
	return tableXml(ws, out, {pad = {4, 0, 4, 4}, responsive = "scale"}), `{what} by {x}`
end

-- ── Relations, lookups & rollups ──
local function renderRollups(base)
	local rows = viewRecords(base)
	local rel, roll, title = base.cfg.relCol, base.cfg.rollupCol, base.title
	local kids = {}
	for _, r in base.records do
		local p = trim(r[rel] or "")
		if p ~= "" then kids[p] = kids[p] or {}; table.insert(kids[p], r) end
	end
	local related, relTitle = {}, nil
	local relTable = findTable("Base_Related")
	if relTable then
		local recs, heads = relTable:ToRecords()
		relTitle = heads[1]
		for _, rr in recs do related[trim(rr[relTitle])] = rr end
	end
	local doneCol = firstOfType(base, "checkbox")
	local statusCol = firstOfType(base, "status")
	local function isDone(r)
		if doneCol then return lower(r[doneCol]) == "true" end
		return statusCol and (lower(r[statusCol]) == "done" or lower(r[statusCol]) == "complete") or false
	end
	local money = base.types[roll] == "currency"
	local function fm(v) return money and "$" .. fmtNumber(v, 2) or fmtNumber(v, 1) end
	local ws = scaled({230, 75, 120, 135, 120, 200, 150}, VIEW_W)
	local out = {}
	local heads = {"Record", "Sub-items", "Σ " .. roll .. " (self + sub)", "Avg · Min–Max (sub)", "Sub-items done", "Lookup: related track", "Target"}
	local head = {}
	for _, h in heads do table.insert(head, cell(R(h, {size = 9, color = MUTED}), {borders = borders(LINE, {"t", "b", "r"})})) end
	table.insert(out, table.concat(head))
	for _, r in rows do
		local name = r[title]
		local list = kids[name] or {}
		local own = toNum(r[roll]) or 0
		local s, lo2, hi2, d = 0, nil, nil, 0
		for _, k in list do
			local v = toNum(k[roll]) or 0
			s += v; lo2 = math.min(lo2 or v, v); hi2 = math.max(hi2 or v, v)
			if isDone(k) then d += 1 end
		end
		local depth = r.__depth or 0
		local line = {cell((depth > 0 and R(string.rep("  ", depth) .. "↳ ", {size = 9, color = FAINT}) or "") .. R(name, {size = 10, bold = depth == 0}), {borders = borders(LINE, {"b", "r"})})}
		table.insert(line, cell(R(#list > 0 and tostring(#list) or "—", {size = 10, color = #list > 0 and INK or FAINT}), {borders = borders(LINE, {"b", "r"})}))
		table.insert(line, cell(R(fm(own + s), {size = 10, bold = #list > 0}), {borders = borders(LINE, {"b", "r"})}))
		table.insert(line, cell(R(#list > 0 and `{fm(s / #list)}  ·  {fm(lo2)}–{fm(hi2)}` or "—", {size = 9, color = #list > 0 and INK or FAINT}), {borders = borders(LINE, {"b", "r"})}))
		local doneXml = R("—", {size = 9, color = FAINT})
		if #list > 0 then
			local pct = math.floor(d * 100 / #list + 0.5)
			doneXml = R(`{d}/{#list}  `, {size = 9.5}) .. R(string.rep("▰", math.floor(pct / 20 + 0.5)) .. string.rep("▱", 5 - math.floor(pct / 20 + 0.5)), {size = 9, color = "#448361"})
				.. R(`  {pct}%`, {size = 9, color = MUTED})
		end
		table.insert(line, cell(doneXml, {borders = borders(LINE, {"b", "r"})}))
		local hit, via = related[name], false
		if not hit and trim(r[rel] or "") ~= "" then hit = related[trim(r[rel])]; via = hit ~= nil end
		local lookXml, targetXml = R("—", {size = 9, color = FAINT}), R("—", {size = 9, color = FAINT})
		if hit then
			local hs = {}
			for k2, v2 in hit do if type(k2) == "string" and k2 ~= relTitle and k2:sub(1, 2) ~= "__" then hs[string.lower(k2)] = v2 end end
			lookXml = pill(hs.status or "linked", 8.5) .. R("  " .. (hs.milestone or ""), {size = 9, color = MUTED})
			if via then lookXml ..= R("  (via parent)", {size = 8, color = FAINT}) end
			local target = toNum(hs.targetbudget or hs.target or "")
			if target and not via then
				local actual = own + s
				local mark = actual > target and "▲ over" or (actual < target and "▼ under" or "✓ on target")
				targetXml = R(fm(target), {size = 9.5}) .. R("  " .. mark, {size = 8.5, color = actual > target and "#d44c47" or "#448361"})
			end
		end
		table.insert(line, cell(lookXml, {borders = borders(LINE, {"b", "r"})}))
		table.insert(line, cell(targetXml, {borders = borders(LINE, {"b"})}))
		table.insert(out, table.concat(line))
	end
	return tableXml(ws, out, {responsive = "scroll"}), `relation: {rel}  ·  rollup: {roll}  ·  lookup: Base_Related`
end

-- ── {{column}} live placeholders ──
local function activeRecord(base)
	local key = fieldVal("BaseActiveRow", "1")
	local rec = base.records[tonumber(key) or 0]
	if not rec then
		for _, r in base.records do if lower(r[base.title]) == lower(key) then rec = r; break end end
	end
	return rec or base.records[1]
end
local function resolveToken(base, token, active)
	local rowName, col = token:match("^(.-)%.([^%.]+)$")
	local rec = active
	if rowName and base.types[trim(col)] then
		rec = nil
		for _, r in base.records do if lower(r[base.title]) == lower(rowName) then rec = r; break end end
		token = trim(col)
	end
	token = trim(token)
	if rec and base.types[token] then return valueXml(base, token, rec[token], 10.5) end
	local f = ActiveDocument.Fields(token).Value
	if f ~= nil then return R(trim(f), {size = 10.5, bold = true}) end
	return R("{{" .. token .. "}}", {size = 10.5, color = "#d44c47"})
end
local function updateKpis(base)
	local done = 0
	local doneCol, statusCol = firstOfType(base, "checkbox"), firstOfType(base, "status")
	for _, r in base.records do
		if (doneCol and lower(r[doneCol]) == "true") or (not doneCol and statusCol and lower(r[statusCol]) == "done") then done += 1 end
	end
	local pct = #base.records > 0 and math.floor(done * 100 / #base.records + 0.5) or 0
	for name, value in {BaseTotalRows = tostring(#base.records), BaseDoneCount = tostring(done), BaseCompletionPct = pct .. "%"} do
		if ActiveDocument.Fields:Has(name) then ActiveDocument.Fields(name).Value = value end
	end
	return done, pct
end
local function renderLive(base)
	local template = fieldVal("BaseLiveTemplate", "")
	local active = activeRecord(base)
	local done, pct = updateKpis(base)
	local xml = {}
	-- {{Column}} / {{Row name.Column}}; {Column} too (a QNote template keeps
	-- single braces, while it fills in {{…}} as its own variables).
	for line in (template .. "\n"):gmatch("(.-)\n") do
		local at, parts = 1, {}
		while true do
			local a, b, token = string.find(line, "{{(.-)}}", at)
			local a1, b1, token1 = string.find(line, "{([^{}]+)}", at)
			if a1 and (not a or a1 < a) then a, b, token = a1, b1, token1 end
			if not a then table.insert(parts, R(line:sub(at), {size = 10.5})); break end
			if a > at then table.insert(parts, R(line:sub(at, a - 1), {size = 10.5})) end
			table.insert(parts, resolveToken(base, token, active))
			at = b + 1
		end
		table.insert(xml, table.concat(parts))
	end
	local body = table.concat(xml, R("\n", {size = 10.5}))
	local box = tableXml({VIEW_W}, {cell(body, {fill = SOFT, borders = "l:solid|3|#2383e2"})}, {pad = {10, 14, 10, 14}})
	return box, `active row: {active and active[base.title] or "—"}  ·  {done}/{#base.records} done ({pct}%)`
end

-- ── vault notes as a base (a vault folder → a table) ──
local function renderVault()
	if not Vault.Available then
		return tableXml({VIEW_W}, {cell(caption("Open this note from the vault to index notes (" .. tostring(Vault.Error) .. ")."), {fill = SOFT, borders = false})}), ""
	end
	-- BaseFolder names the folder (the editor reads it before the program runs).
	local folder = fieldVal("BaseFolder", "")
	if folder == "" then
		return tableXml({VIEW_W}, {cell(caption("Set the BaseFolder field to the vault folder whose notes to index."), {fill = SOFT, borders = false})}), ""
	end
	local files = Vault:Files(folder)
	if #files == 0 then
		return tableXml({VIEW_W}, {cell(caption(`No .qnote notes in "{folder}".`), {fill = SOFT, borders = false})}), ""
	end
	local spec, cols = fieldVal("BaseColumns", ""), {}
	if spec ~= "" then
		for c in (spec .. ","):gmatch("([^,]+),") do
			local name = trim(c)
			if name ~= "" and lower(name) ~= "name" and lower(name) ~= "title" then table.insert(cols, name) end -- the note itself is the first column
		end
	else
		local seen, found = {}, {}
		for _, f in files do
			for k in f.Fields do
				-- marker fields (nb_…, …_begin / …_end) and Base settings are not note properties
				local marker = k:sub(1, 3) == "nb_" or k:sub(1, 4) == "Base" or k:match("_begin$") or k:match("_end$")
				if not seen[k] and not marker then seen[k] = true; table.insert(found, k) end
			end
		end
		table.sort(found)
		for i = 1, math.min(5, #found) do table.insert(cols, found[i]) end
	end
	local ws = {260}
	for _ = 1, #cols do table.insert(ws, 150) end
	ws = scaled(ws, VIEW_W)
	local out, head = {}, {cell(R("Aa  ", {size = 9, color = FAINT}) .. R("Note", {size = 9.5, color = MUTED}), {borders = borders(LINE, {"t", "b", "r"})})}
	for _, c in cols do table.insert(head, cell(R("≡  ", {size = 9, color = FAINT}) .. R(c, {size = 9.5, color = MUTED}), {borders = borders(LINE, {"t", "b", "r"})})) end
	table.insert(out, table.concat(head))
	for _, f in files do
		local line = {cell(R("▤  ", {size = 10, color = FAINT}) .. `<link kind="note" target="{esc(f.Path)}" size="10.5" color="{INK}" underline="1" font="{FONT}">{esc(f.Name)}</link>`, {borders = borders(LINE, {"b", "r"})})}
		for _, c in cols do
			local v = lower(c) == "path" and f.Path or (lower(c) == "folder" and f.Folder or trim(f.Fields[c] or ""))
			local short = #v <= 24 and not v:find("%[") and NAMED[lower(v)] ~= nil
			table.insert(line, cell(short and pill(v, 8.5) or R(v, {size = 9.5, color = v:find("^%[") and FAINT or INK}), {borders = borders(LINE, {"b", "r"})}))
		end
		table.insert(out, table.concat(line))
	end
	return tableXml(ws, out, {responsive = "scroll"}), `{#files} notes in "{folder}"  ·  fields: {table.concat(cols, ", ")}  ·  double-tap a note to open it`
end
