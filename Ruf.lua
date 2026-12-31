-- Ruf.lua (ab 1.47.0): Welche Quests bringen bei welcher Fraktion noch Ruf, und auf welchem Weg macht man sie?
--
-- Eingaben: Polestars Questdatenbank, der Stand des Charakters (erledigt, Questlog, Rufstand, Taschen) und die Haken
-- der Spielweise. Ergebnisse: Find.repScan und Find.repOne -> Stand der Fraktionen, gezeigt in Ziele.lua;
-- Find.words.rep -> Fuehrung "Ruf: <Fraktion>".
--
-- Grenzen: Gezaehlt wird nur, was Polestar in WoW Forever gesehen hat. Wie viel Ruf eine Quest bringt, steht in
-- Polestars Daten; ob graue Quests auf Stufe 60 weniger geben, ist unbekannt, deshalb heisst es in den Texten "bis
-- zu". Abgaben, die man wiederholen kann, zaehlen nie als offene Quest. Sie kommen dazu, wenn das Noetige in den
-- Taschen liegt.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
local Find = priv.Find

-- nie allein oder zu fuenft, nur zum Fest, nur auf dem Schlachtfeld
local SKIP = { raid = true, event = true, pvp = true }
local EXALTED = 8
local FAR = 7200 -- Sekunden; kennt Polestar keine Reisezeit, kommt der Ort zuletzt

---------------------------------------------------------------- Bestand: Fraktion -> ihre Quests

-- Fuer die Sitzung: [Fraktion] = { quests = { { id, rep, grey } }, hand = { { id, rep } }, high = Zahl ab GOLD_FROM }
local stock

-- Gibt es die Quest in WoW Forever, und kann dieser Charakter sie irgendwann annehmen?
local function mine(q, p, Lk)
	if not q.seen or q.unseen or not q.level or SKIP[q.kind] then return false end
	local why = Lk.QuestBlock(q, p)
	return why ~= "faction" and why ~= "race" and why ~= "class"
end

local function enter(made, q)
	local again = q.repeatable
	local grey = q.level < Find.GOLD_FROM
	for _, r in ipairs(q.rep) do
		if r.value > 0 then
			local f = made[r.faction] or { quests = {}, hand = {}, high = 0 }
			made[r.faction] = f
			local list = again and f.hand or f.quests
			list[#list + 1] = { id = q.id, rep = r.value, grey = grey }
			if not (again or grey) then f.high = f.high + 1 end
		end
	end
end

-- Der erste Aufruf geht alle Quests durch. pause wird je Quest gerufen, damit eine Coroutine dazwischen abgeben kann.
local function stocked(ns, pause)
	if stock then return stock end
	local C, Lk, made = ns.Codex, ns.Lookup, {}
	if C.Load then C.Load() end
	local p = Lk.PlayerInfo()
	C.Each("quest", function(id)
		if pause then pause() end
		local q = C.Quest(id)
		if type(q) == "table" and q.rep and mine(q, p, Lk) then enter(made, q) end
	end)
	stock = made -- erst jetzt: eine abgebrochene Rechnung hinterlaesst nichts Halbes
	return stock
end

---------------------------------------------------------------- Stand: was davon heute offen ist

-- Womit es bei der Quest weitergeht -> sie selbst oder das erste offene Glied ihrer Kette, und ob es schon im Questlog
-- steht; nil, wenn man derzeit nicht herankommt.
local function nextLink(ns, q, p)
	local T, K, Lk = Find.tools, ns.Compat, ns.Lookup
	if T.inLog(q.id, K) then return q, true end
	if K.IsOnQuest(q.id) or T.hidden(q.id) or Lk.QuestBlock(q, p) then return nil end
	local link = Find.firstLink(q, ns.Codex, K)
	if not link or link == q then return link, false end
	if T.inLog(link.id, K) then return link, true end
	if link.unseen or K.IsOnQuest(link.id) or T.hidden(link.id) or Lk.QuestBlock(link, p) then return nil end
	return link, false
end

-- Passen die Quest und das Glied, mit dem es weitergeht, zu den Haken der Spielweise?
local function fits(ns, q, link, p)
	local T = Find.tools
	local function ok(one) return T.allowedClass(one, ns.Codex, ns.Dungeons, p.code, T.col()) end
	return ok(q) and (link == q or ok(link))
end

-- Manche Quest gibt es bei mehreren Gebern, annehmen kann man sie nur bei einem: Die Fassungen schliessen einander aus.
-- taken: { [id] = quest }, was schon genommen ist.
local function twin(q, taken)
	for _, id in ipairs(q.closedBy or {}) do
		for _, back in ipairs(taken[id] and taken[id].closedBy or {}) do
			if back == q.id then return true end
		end
	end
	return false
end

-- Ruft fn(eintrag, quest, glied, imLog, passt) fuer jede offene Quest der Fraktion; grey: nur graue (true), nur die ab
-- GOLD_FROM (false) oder alle (nil).
local function walk(ns, f, p, grey, pause, fn)
	for _, e in ipairs(f.quests) do
		if grey == nil or e.grey == grey then
			if pause then pause() end
			local q = ns.Codex.Quest(e.id)
			local link, logged = nextLink(ns, q, p)
			if link then fn(e, q, link, logged, fits(ns, q, link, p)) end
		end
	end
end

-- Wie oft reicht der Tascheninhalt fuer die Abgabe? Dazu ein Kennwort fuer das, was sie verlangt.
local function supply(q, K)
	local times, key = nil, {}
	for _, o in ipairs(q.objectives or {}) do
		if o.type ~= "item" or not o.id then return 0 end
		local n = math.floor((K.GetItemCount(o.id) or 0) / (o.count or 1))
		times = math.min(times or n, n)
		key[#key + 1] = o.id
	end
	return times or 0, table.concat(key, " ")
end

-- Was sich jetzt aus den Taschen abgeben laesst: { { quest, times, rep } }. Nehmen mehrere Geber dasselbe, gilt der
-- naechste.
local function handIns(ns, f, p)
	local T, C, K, Lk = Find.tools, ns.Codex, ns.Compat, ns.Lookup
	local out, byKey = {}, {}
	for _, e in ipairs(f.hand) do
		local q = C.Quest(e.id)
		local times, key = supply(q, K)
		local giver = times > 0 and not Lk.QuestBlock(q, p) and T.prereqsDone(q, K) and T.giverAnywhere(q, C, Lk, p)
		if giver then
			local cost = ns.TravelCost(nil, giver) or FAR
			local h = byKey[key]
			if not h then
				h = { cost = math.huge }
				byKey[key], out[#out + 1] = h, h
			end
			if cost < h.cost then h.quest, h.times, h.rep, h.cost = q, times, e.rep, cost end
		end
	end
	return out
end

local function nameOf(ns, id)
	local rec = ns.Codex.Faction(id)
	return ns.Names.Faction(id) or rec and rec.name or "Fraktion " .. id
end

-- Der Stand einer Fraktion: n Quests ab GOLD_FROM mit zusammen rep Ruf, more weitere nur mit Gruppe, grey graue mit
-- greyRep.
local function count(ns, id, f, p, pause)
	local o = { id = id, name = nameOf(ns, id), n = 0, rep = 0, more = 0, grey = 0, greyRep = 0,
		hands = handIns(ns, f, p), repeats = #f.hand, late = f.high * 2 >= #f.quests }
	o.standing, o.value, o.lo, o.hi = ns.Compat.GetFactionStanding(id)
	o.top = o.standing == EXALTED
	local taken = {}
	walk(ns, f, p, nil, pause, function(e, q, _, _, ok)
		if twin(q, taken) then return end
		taken[q.id] = q
		if e.grey and ok then
			o.grey, o.greyRep = o.grey + 1, o.greyRep + e.rep
		elseif ok then
			o.n, o.rep = o.n + 1, o.rep + e.rep
		elseif not e.grey then
			o.more = o.more + 1
		end
	end)
	return o
end

-- Fraktionen der Gegenseite und blosse Ueberschriften der Rufliste ("Allianz") haben fuer den Charakter keinen Stand.
local function counts(ns, id, p)
	local rec = ns.Codex.Faction(id)
	if rec and rec.side and rec.side ~= p.faction then return false end
	local d = C_Reputation and C_Reputation.GetFactionDataByID and C_Reputation.GetFactionDataByID(id)
	return not (d and d.isHeader and not d.isHeaderWithRep)
end

-- Fraktionen, deren Quests ueberwiegend auf der Hoechststufe liegen (late), kommen vor den Hauptstaedten; ehrfuerchtig
-- zuletzt.
local function before(a, b)
	if a.top ~= b.top then return b.top end
	if a.late ~= b.late then return a.late end
	for _, k in ipairs({ "n", "more", "grey" }) do
		if a[k] ~= b[k] then return a[k] > b[k] end
	end
	return a.name < b.name
end

-- Alle Fraktionen, bei denen noch etwas zu holen ist, die ergiebigsten zuerst (Felder siehe count)
function Find.repScan(ns, pause)
	local p, out = ns.Lookup.PlayerInfo(), {}
	for id, f in pairs(stocked(ns, pause)) do
		if counts(ns, id, p) then
			local o = count(ns, id, f, p, pause)
			if o.n + o.more + o.grey + o.repeats > 0 then out[#out + 1] = o end
		end
	end
	table.sort(out, before)
	return out
end

-- Dasselbe fuer eine Fraktion; nil, wenn es fuer sie keine Quests gibt
function Find.repOne(ns, id, pause)
	local f = stocked(ns, pause)[id]
	return f and count(ns, id, f, ns.Lookup.PlayerInfo(), pause) or nil
end

---------------------------------------------------------------- Fuehrung

-- Wo es weitergeht: im Log dort, wo das naechste offene Ziel liegt (dieses Gebiet zuerst), sonst am Anfang
-- -> Karte, x, y
local function place(run, step, id, logged)
	if not logged then
		for _, g in ipairs(step.goals) do
			if g.map and g.x and g.y then return g.map, g.x, g.y end
		end
		return nil
	end
	local maps = { run.zone or 0 }
	for _, g in ipairs(step.goals) do maps[#maps + 1] = g.map end
	for _, map in ipairs(maps) do
		local x, y = Find.tools.logAnchor(step, id, map, run.ns.Compat)
		if x then return map, x, y end
	end
	return nil
end

-- Ein Halt mit Polestars eigenem Questschritt: fuer Quests im Log und solche, die nicht bei einem NPC beginnen
local function addStep(run, link, logged)
	local D = run.ns.Dungeons
	local lead = logged and "Schon im Questlog." or "Beginnt nicht bei einem NPC."
	local step = Find.tools.logStep(link, run.ns.Lookup, run.from, lead,
		{ inLog = logged, inside = D and D.InsideEntrance })
	if not step then return end
	local map, x, y = place(run, step, link.id, logged)
	run.stops[#run.stops + 1] = { step = step, log = logged, map = map, x = x, y = y, quests = {} }
end

-- Der Halt des Questgebers, in diesem Gebiet, wenn er auch hier steht; nil, wenn die Quest bei keinem NPC beginnt
local function giverStop(run, link)
	local T, C, Lk = Find.tools, run.ns.Codex, run.ns.Lookup
	local g = T.giverIn(link, run.zone, C, Lk, run.p) or T.giverAnywhere(link, C, Lk, run.p)
	if not g then return nil end
	local s = run.byNpc[g.npc]
	if not s then
		s = g
		s.quests, s.chain = {}, {}
		run.byNpc[g.npc], run.stops[#run.stops + 1] = s, s
	end
	return s
end

local function addQuest(run, q, link, logged)
	local s = not logged and giverStop(run, link)
	if s and link ~= q then
		local c = s.chain[link.id] or { first = q.title, more = -1 }
		c.more = c.more + 1
		s.chain[link.id] = c
	end
	if run.seen[link.id] then return end
	run.seen[link.id] = true
	if s then s.quests[#s.quests + 1] = link else addStep(run, link, logged) end
end

local function collect(run, f, grey)
	walk(run.ns, f, run.p, grey, nil, function(_, q, link, logged, ok)
		if ok then addQuest(run, q, link, logged) end
	end)
end

-- Die Halte nach Gebieten: dieses zuerst, die uebrigen nach Reisezeit -> { { map, stops } }, Halte ohne Ort
local function zones(run)
	local list, byMap, lost = {}, {}, {}
	for _, s in ipairs(run.stops) do
		local z = s.map and byMap[s.map]
		if s.map and not z then
			z = { map = s.map, stops = {}, cost = s.map == run.zone and -1 or run.ns.TravelCost(nil, s) or FAR }
			byMap[s.map], list[#list + 1] = z, z
		end
		local to = z and z.stops or lost
		to[#to + 1] = s
	end
	table.sort(list, function(a, b)
		if a.cost ~= b.cost then return a.cost < b.cost end
		return a.map < b.map
	end)
	return list, lost
end

-- Im Gebiet geht es immer zum naechsten Halt; anderswo beginnt der Weg beim Geber mit den meisten Quests.
local function route(run)
	local out = {}
	local list, lost = zones(run)
	for _, z in ipairs(list) do
		local start = z.map == run.zone and run.from
		if not start then
			start = z.stops[1]
			for _, s in ipairs(z.stops) do
				if #s.quests > #start.quests then start = s end
			end
		end
		Find.tools.takeNearest(z.stops, out, start.x, start.y)
	end
	-- takeNearest hoert bei zehn Halten auf; was im Questlog steht, kommt trotzdem dazu.
	for _, z in ipairs(list) do
		for _, s in ipairs(z.stops) do
			if s.log then out[#out + 1] = s end
		end
	end
	for _, s in ipairs(lost) do out[#out + 1] = s end
	return out
end

-- Von Quests, die einander ausschliessen, bleibt die am fruehesten Halt; Halte, an denen dann nichts mehr zu holen ist,
-- fallen weg.
local function single(stops)
	local taken, out = {}, {}
	for _, s in ipairs(stops) do
		local quests = {}
		for _, q in ipairs(s.quests) do
			if not twin(q, taken) then taken[q.id], quests[#quests + 1] = q, q end
		end
		s.quests = quests
		if s.step or #quests > 0 then out[#out + 1] = s end
	end
	return out
end

-- Annehmen beim Geber eines Halts
function Find.acceptGoal(stop, q)
	return { t = "accept", quest = q.id, title = q.title, npc = stop.npc, npcName = stop.name,
		map = stop.map, x = stop.x, y = stop.y, f = stop.f, minLevel = q.minLevel }
end

local function giverStep(run, s)
	local goals, levels, note = {}, {}, {}
	for i, q in ipairs(s.quests) do
		goals[i], levels[i] = Find.acceptGoal(s, q), tostring(q.level)
		local c = s.chain[q.id]
		if c then
			local others = c.more > 0 and (" und %d weiteren"):format(c.more) or ""
			note[#note + 1] = ("\"%s\" kommt vor \"%s\"%s."):format(q.title, c.first, others)
		end
	end
	table.insert(note, 1, "Stufe " .. table.concat(levels, ", ") .. ".")
	if s.map ~= run.zone then table.insert(note, 1, "Steht in " .. Find.tools.zoneName(s.map) .. ".") end
	return { title = s.name or "Questgeber", note = table.concat(note, " "), goals = goals }
end

local function newRun(ns)
	local K = ns.Compat
	local zone = K.GetUnitZone and K.GetUnitZone("player")
	local map, x, y = K.GetPlayerMapPosition()
	local from = map and map == zone and x and y and { map = map, x = x, y = y } or nil
	return { ns = ns, p = ns.Lookup.PlayerInfo(), zone = zone, from = from, stops = {}, byNpc = {}, seen = {} }
end

-- Fuehrung "rep<Fraktion>": erst die Quests ab GOLD_FROM, die grauen, wenn davon keine mehr offen ist, Abgaben am Ende
function Find.words.rep(ns, id)
	local f = stocked(ns)[id]
	if not f then return nil, "noguide" end
	local run, steps = newRun(ns), {}
	collect(run, f, false)
	if #run.stops == 0 then collect(run, f, true) end
	for i, s in ipairs(single(route(run))) do steps[i] = s.step or giverStep(run, s) end
	for _, h in ipairs(handIns(ns, f, run.p)) do
		steps[#steps + 1] = Find.tools.logStep(h.quest, ns.Lookup, run.from,
			("Abgabe aus deinen Taschen, reicht für %d Mal, je %d Ruf."):format(h.times, h.rep))
	end
	return { title = "Ruf: " .. nameOf(ns, id), steps = steps } -- ohne Schritte sagt Polestar selbst "noguide"
end
