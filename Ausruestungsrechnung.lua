-- Die Rechnung hinter dem Fenster "Ausruestung": Besitz, Questbelohnungen und weitere Vorschlaege (Beute, Haendler,
-- Handwerk) je Platz vergleichen. Wann gerechnet wird, steht in der Hauptdatei (Find.ausrRequest, Find.ausrStep), die
-- Vergleiche selbst in Bewertung.lua, das Zusammenfuehren in Ausruestung.lua.
--
-- Eingaben: Find (Hauptdatei) und Polestars Codex, Lookup, Gear und ItemDB. Ergebnis: st.next, die Zeilen der Tabelle.
-- Grenze: laeuft nur in einer Coroutine und gibt ab, sobald die Zeit fuer das Bild verbraucht ist (AUSR_SLICE); um eine
-- Abgabe darf kein pcall stehen (Lua 5.1).

local _, priv = ...
local Find = priv.Find

-- Vorschlaege ueber Questbelohnungen hinaus: Teile aus Polestars Codex mit Stufe von Stufe-12 bis Stufe+3, die ein Upgrade
-- sind und eine annehmbare Quelle haben (Beute ab 5 %, Haendler, bekanntes Rezept), die es in WoW Forever schon gibt.
Find.AUSR_AHEAD = 3
Find.AUSR_BEHIND = 12
Find.AUSR_SKIP_INV = { [4] = true, [18] = true, [19] = true, [24] = true, [27] = true } -- Hemd, Tasche, Wappenrock, Munition, Koecher

Find.AUSR_SLICE = 3 -- Millisekunden je Bild; ein angefangener Schritt wird noch fertig

-- Die Funktion, die zwischen zwei Schritten der Rechnung gerufen wird: Ist die Zeit fuer dieses Bild verbraucht, gibt
-- sie ab. Nach der Zeit statt nach der Zahl der Schritte, weil Polestar vieles beim ersten Lesen erst aufbaut.
function Find.ausrTicker()
	local start = debugprofilestop()
	return function()
		if debugprofilestop() - start < Find.AUSR_SLICE then return end
		coroutine.yield()
		start = debugprofilestop()
	end
end

-- Fuehrt fn in einer eigenen Coroutine aus und reicht deren Abgaben nach aussen weiter: ein Fehler darin bricht nur fn ab.
function Find.ausrSub(fn)
	local co = coroutine.create(fn)
	while true do
		local ok = coroutine.resume(co)
		if not ok or coroutine.status(co) == "dead" then return ok end
		coroutine.yield()
	end
end

-- Die Welt des Spielers fuer Erreichbar.lua; nil, wenn die Datei nach einem Update noch nicht geladen ist.
function Find.ausrWorld(ns)
	if not priv.Erreichbar then return nil end
	return { npc = ns.Codex.Npc, side = ns.Lookup.PlayerInfo().code, chance = Find.A.MIN_CHANCE }
end

-- Aus den Kandidaten die, an die man heute herankommt
function Find.ausrReach(ns, ids, tick)
	local world, out = Find.ausrWorld(ns), {}
	if not world then return ids end
	for _, id in ipairs(ids) do
		tick()
		if priv.Erreichbar.item(ns.Codex.Item(id), world) then out[#out + 1] = id end
	end
	return out
end

-- Kandidaten der Stufe (im Speicher gemerkt je Stufe)
function Find.ausrCand(ns, DB, level, tick)
	local st = Find.ausr
	if st.cand and st.cand.level == level then return st.cand.ids end
	local C = ns.Codex
	if not (C and C.Each and DB.Get) then return {} end
	if C.IsLoaded and not C.IsLoaded() and C.Load and not InCombatLockdown() then pcall(C.Load) end
	if C.IsLoaded and not C.IsLoaded() then return {} end
	local all = {}
	pcall(C.Each, "item", function(id, _, quality, status)
		if (quality or 0) >= 2 and status ~= "retired" then all[#all + 1] = id end
	end)
	local ids = {}
	local lo, hi = level - Find.AUSR_BEHIND, level + Find.AUSR_AHEAD
	for _, id in ipairs(all) do
		tick()
		local okG, rec = pcall(DB.Get, id)
		if okG and type(rec) == "table" and (rec.inv or 0) > 0 and not Find.AUSR_SKIP_INV[rec.inv] then
			local req = rec.req or 0
			if req >= lo and req <= hi then ids[#ids + 1] = id end
		end
	end
	st.cand = { level = level, ids = Find.ausrReach(ns, ids, tick) }
	return st.cand.ids
end

-- Schreibt die erste annehmbare Quelle des Kandidaten c in seine Felder (kind, npc, place, chance ...) -> true | false
function Find.ausrSource(ns, DB, c, world)
	local C = ns.Codex
	local okS, rows = pcall(ns.Lookup.Sources, "item", c.item, true)
	if not okS or type(rows) ~= "table" then return false end
	local item = world and C.Item(c.item)
	for _, row in ipairs(rows) do
		local kind = Find.A.acceptSource(row, Find.knownRecipe, item, world)
		if kind then
			local place = row.zone
			if row.instance and C.Instance then
				local okI, inst = pcall(C.Instance, row.instance)
				if okI and type(inst) == "table" and inst.name then place = inst.name end
			end
			local okR, rec = pcall(DB.Get, c.item)
			c.kind, c.npc, c.place, c.prof = kind, row.label, place, row.label
			c.inst = row.instance -- Polestars Schluessel des Dungeons, fuer Find.ausrPlaces
			c.chance, c.price = row.chance, row.price
			c.limited = type(row.src) == "table" and row.src.limited and true or false
			c.req = okR and type(rec) == "table" and rec.req or nil
			return true
		end
	end
	return false
end

---------------------------------------------------------------- Eine Sicht: ein Stand (Bewertung.lua) und was er ergibt
-- run = { ns, G, DB, tick, ownedIds, pending } gilt fuer die ganze Rechnung; pending: Das Spiel laedt noch Teile.

-- Was man besitzt -> Teile, die sich lohnen, und die uebrigen
local function ownParts(run, state)
	local owned, others = {}, {}
	for _, o in ipairs(Find.ownGear()) do
		run.tick()
		run.ownedIds[o.id] = true -- was man hat, ist kein Vorschlag, auch wenn es nichts taugt
		local kind, pend = Find.ownCheck(run.G, o, state)
		if pend then run.pending = true end
		if kind == "better" then owned[#owned + 1] = o elseif kind then others[#others + 1] = o end
	end
	return owned, others
end

-- Belohnungen der Quests auf Polestars Route; alle jeder Quest, nicht nur die beste. add nimmt eine Belohnung auf.
local function routeRewards(run, state, list, add)
	for _, e in ipairs(list) do
		run.tick()
		if e.kind == "quest" and e.quest and e.item then
			local function reward(item, r)
				add({ slot = r.slot, delta = r.delta, pct = r.pct, empty = r.empty and true or false, effect = r.effect,
					item = item, quest = e.quest, title = e.questTitle })
			end
			if not state then reward(e.item, e) end
			for _, itemID in ipairs(Find.questItems(run.DB, e.quest)) do
				local r, pend = Find.reward(run.G, itemID, state)
				if pend then run.pending = true end
				if r then reward(itemID, r) end
			end
		end
	end
end

-- Questbelohnungen: Polestars Route zuerst, dann die Quests im Log und die annehmbaren. Ohne state gilt die Route
-- allein, wenn sie etwas hergibt.
local function questRewards(run, state)
	local rewards, seen = {}, {}
	local function add(c)
		local key = tostring(c.quest) .. ":" .. tostring(c.item)
		if c.slot and not seen[key] then seen[key] = true; rewards[#rewards + 1] = c end
	end
	local okR, list, meta = pcall(run.G.RouteUpgrades, true)
	if not (okR and type(meta) == "table") then meta = {} end
	if okR and type(list) == "table" then routeRewards(run, state, list, add) end
	if meta.pending then run.pending = true end
	if state or #rewards == 0 or meta.noGuide then
		local found = {}
		local _, pend = Find.scanGear(run.ns, run.G, run.DB, found, run.tick, state)
		if pend then run.pending = true end
		for _, c in ipairs(found) do add(c) end
	end
	return rewards
end

-- Belohnungen werden Vorschlaege der Art "quest": Gebiet der Quest und Stufe des Teils dazu
local function describe(run, rewards)
	local zones = {}
	for _, r in ipairs(rewards) do
		run.tick()
		r.kind = "quest"
		if zones[r.quest] == nil then
			local okQ, q = pcall(run.DB.Quest, r.quest)
			zones[r.quest] = okQ and type(q) == "table" and q.zoneName or false
		end
		r.zone = zones[r.quest] or nil
		if run.DB.Get then
			local okG, rec = pcall(run.DB.Get, r.item)
			if okG and type(rec) == "table" then r.req = rec.req end
		end
	end
end

-- Die Kandidaten, die mit diesem Stand besser sind als das Getragene -> { [Platz] = Liste, bestes zuerst }
local function betterParts(run, state)
	local per = {}
	for _, id in ipairs(Find.ausrCand(run.ns, run.DB, UnitLevel("player") or 1, run.tick)) do
		if not run.ownedIds[id] then
			run.tick()
			local r, pend = Find.reward(run.G, id, state)
			if pend then run.pending = true end
			if r and r.slot then
				local list = per[r.slot] or {}
				per[r.slot] = list
				list[#list + 1] = { slot = r.slot, delta = r.delta, pct = r.pct, empty = r.empty, effect = r.effect, item = id }
			end
		end
	end
	for _, list in pairs(per) do table.sort(list, Find.A.better) end
	return per
end

-- Weitere Vorschlaege (Beute, Haendler, Handwerk) in die Liste extra. Je Platz geht es vom groessten Gewinn abwaerts,
-- bis genug Teile eine annehmbare Quelle haben: Oft fehlt den staerksten Ruf oder Rezept.
function Find.ausrSuggest(run, state, extra)
	local Lk, C = run.ns.Lookup, run.ns.Codex
	if not (Lk and Lk.Sources and C and C.Each and run.DB.Get) then return end
	local world = Find.ausrWorld(run.ns)
	for _, list in pairs(betterParts(run, state)) do
		local found = 0
		for _, c in ipairs(list) do
			run.tick()
			if Find.ausrSource(run.ns, run.DB, c, world) then
				extra[#extra + 1] = c
				found = found + 1
				if found == Find.A.MAX_ALTS then break end
			end
		end
	end
end

-- Die Vorschlaege bekommen fuer ihren Tooltip noch das Urteil der anderen Sicht.
local function secondOpinion(run, state, rows)
	for _, row in ipairs(rows) do
		for _, c in ipairs(row.alts) do
			run.tick()
			c.second = Find.S.verdict(state, Find.V.Second(state, "item:" .. c.item, true, c.slot))
		end
	end
end

-- Die Zeilen der Tabelle fuer einen Stand; ohne state vergleicht Polestar.
local function view(run, state, equipped)
	local owned, others = ownParts(run, state)
	local rewards, extra = questRewards(run, state), {}
	describe(run, rewards)
	-- Ein Fehler in den weiteren Vorschlaegen laesst den Rest der Tabelle stehen.
	Find.ausrSub(function() Find.ausrSuggest(run, state, extra) end)
	local rows = Find.A.merge(equipped, owned, rewards, extra, others)
	if state then secondOpinion(run, state, rows) end
	return rows
end

-- Womit gerechnet wird -> run; ohne Polestars Ausruestungsdaten nil
local function prepare()
	local ns = Polestar
	local G, DB = ns and ns.Gear, ns and ns.ItemDB
	if not (G and G.RouteUpgrades and G.CompareToEquipped and G.IsUpgrade) then return nil end
	if not (DB and DB.IsLoaded and DB.Quest) then return nil end
	if not DB.IsLoaded() and DB.Load and not InCombatLockdown() then pcall(DB.Load) end
	if not DB.IsLoaded() then return nil end
	return { ns = ns, G = G, DB = DB, tick = Find.ausrTicker(), ownedIds = {}, pending = false }
end

-- Der letzte Platz heisst je nach Klasse Fernkampf oder Relikt; Ausruestung.lua kennt die Klasse nicht.
local function nameLast(rows)
	for _, row in ipairs(rows) do
		if row.slot == 18 then row.label = Find.slotName(18) end
	end
	return rows
end

-- Wo Vorschlaege ohne Dungeon herkommen
local WHERE = { quest = "Questbelohnungen", vendor = "Händler", craft = "Handwerk" }

-- Zaehlt die Vorschlaege beider Sichten je Fundort, jedes Teil einmal; was sich nicht vergleichen laesst, zaehlt nicht.
-- -> Zahl der Teile, { { name, n, key }, ... }; key: Polestars Schluessel des Dungeons, sonst nil
function Find.ausrPlaces(rows)
	local total, list, byName, seen = 0, {}, {}, {}
	local function take(c)
		if c.effect or seen[c.item] then return end
		seen[c.item], total = true, total + 1
		local name = not c.inst and WHERE[c.kind] or c.place or "Beute in der Welt"
		if not byName[name] then
			byName[name] = { name = name, n = 0, key = c.inst }
			list[#list + 1] = byName[name]
		end
		byName[name].n = byName[name].n + 1
	end
	for _, row in ipairs(rows) do
		for _, c in ipairs(row.alts) do take(c) end
		for _, c in ipairs(row.twin and row.twin.alts or {}) do take(c) end
	end
	return total, list
end

-- Die Rechnung (laeuft in einer Coroutine). Schreibt das Ergebnis erst am Ende. Die Zeilen gelten fuer die aktive
-- Skillung und ihren Zweck; twin an jeder Zeile ist derselbe Platz aus der anderen Sicht (state.other), etwa solo statt
-- Raid.
function Find.ausrWork(st)
	local equipped, run = Find.ausrEquipped(), prepare()
	local state, wait, rows
	if run and Find.V then state, wait = Find.V.State() end
	if run then
		run.pending = wait and true or false
		rows = view(run, state, equipped)
		if state then
			for i, twin in ipairs(view(run, state.other, equipped)) do rows[i].twin = twin end
		end
	else
		rows = Find.A.merge(equipped, {}, {}, {}, {})
	end
	local okK, rec = pcall(Find.stockRec)
	st.next = { rows = nameLast(rows), pending = run and run.pending or false, noGear = not run,
		bankSeen = okK and rec.bankTime ~= nil or false, line = state and state.line or nil }
end
