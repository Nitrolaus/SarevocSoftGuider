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

Find.AUSR_SLICE = 3 -- so viele Millisekunden rechnet das Fenster hoechstens je Bild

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

-- Kandidaten der Stufe (im Speicher gemerkt je Stufe); gibt etwa alle 300 Pruefungen ab. Nur in einer Coroutine rufen.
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
	local ids, n = {}, 0
	local lo, hi = level - Find.AUSR_BEHIND, level + Find.AUSR_AHEAD
	for _, id in ipairs(all) do
		n = n + 1
		if n % 300 == 0 then coroutine.yield() end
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
			c.chance, c.price = row.chance, row.price
			c.limited = type(row.src) == "table" and row.src.limited and true or false
			c.req = okR and type(rec) == "table" and rec.req or nil
			return true
		end
	end
	return false
end

-- Sucht die Vorschlaege und haengt sie an extra; acc.pending meldet noch ladende Gegenstandsdaten. Je Platz geht es vom
-- groessten Gewinn abwaerts, bis genug Teile eine annehmbare Quelle haben: Oft fehlt den staerksten Ruf oder Rezept.
function Find.ausrSuggest(ns, G, DB, ownedIds, extra, tick, acc, state)
	local A, Lk, C = Find.A, ns.Lookup, ns.Codex
	if not (Lk and Lk.Sources and C and C.Each and DB.Get) then return end
	local level = UnitLevel("player") or 1
	local world = Find.ausrWorld(ns)
	local per = {}
	for _, id in ipairs(Find.ausrCand(ns, DB, level, tick)) do
		if not ownedIds[id] then
			tick()
			local r, pend = Find.reward(G, id, state)
			if pend then acc.pending = true end
			if r and r.slot then
				local list = per[r.slot] or {}
				per[r.slot] = list
				list[#list + 1] = { slot = r.slot, delta = r.delta, pct = r.pct, empty = r.empty, effect = r.effect, item = id }
			end
		end
	end
	for _, list in pairs(per) do
		table.sort(list, A.better)
		local found = 0
		for _, c in ipairs(list) do
			tick()
			if Find.ausrSource(ns, DB, c, world) then
				extra[#extra + 1] = c
				found = found + 1
				if found == A.MAX_ALTS then break end
			end
		end
	end
end

-- Die Rechnung (laeuft in einer Coroutine): Besitz, Belohnungen, Vorschlaege, Zusammenfuehrung. Schreibt das Ergebnis erst am Ende.
function Find.ausrWork(st)
	local A, V = Find.A, Find.V
	local owned, others, rewards, extra, pending = {}, {}, {}, {}, false
	local tick = Find.ausrTicker()
	local equipped = Find.ausrEquipped()
	local ns = Polestar
	local G, DB = ns and ns.Gear, ns and ns.ItemDB
	local noGear = not (G and G.RouteUpgrades and G.CompareToEquipped and G.IsUpgrade and DB and DB.IsLoaded and DB.Quest)
	if not noGear then
		if not DB.IsLoaded() and DB.Load and not InCombatLockdown() then pcall(DB.Load) end
		if not DB.IsLoaded() then noGear = true end
	end
	-- Der Stand fuer alle Vergleiche: Talentlinie, Gewichte, Getragenes samt Verzauberung; ohne ihn vergleicht Polestar.
	local state
	if V and not noGear then
		local wait
		state, wait = V.State()
		if wait then pending = true end
	end
	if not noGear then
		-- Besitz: Taschen, dann die gemerkte Bank.
		local ownedIds = {}
		for _, o in ipairs(Find.ownGear()) do
			tick()
			ownedIds[o.id] = true -- was man hat, ist kein Vorschlag, auch wenn es nichts taugt
			local kind, pend = Find.ownCheck(G, o, state)
			if pend then pending = true end
			if kind == "better" then owned[#owned + 1] = o elseif kind then others[#others + 1] = o end
		end
		-- Belohnungen: Polestars Route zuerst (dazu alle Belohnungen jeder Quest), dann die Quests im Log und die annehmbaren.
		-- Ohne state gilt die Route allein, wenn sie etwas hergibt.
		local okR, list, meta = pcall(G.RouteUpgrades, true)
		if not (okR and type(meta) == "table") then meta = {} end
		local seenQ = {}
		local function add(c)
			local key = tostring(c.quest) .. ":" .. tostring(c.item)
			if c.slot and not seenQ[key] then seenQ[key] = true; rewards[#rewards + 1] = c end
		end
		if okR and type(list) == "table" then
			for _, e in ipairs(list) do
				tick()
				if e.kind == "quest" and e.quest and e.item then
					if not state then
						add({ slot = e.slot, delta = e.delta, pct = e.pct, empty = e.empty and true or false, item = e.item,
							quest = e.quest, title = e.questTitle })
					end
					for _, itemID in ipairs(Find.questItems(DB, e.quest)) do
						local r, pend = Find.reward(G, itemID, state)
						if pend then pending = true end
						if r then
							add({ slot = r.slot, delta = r.delta, pct = r.pct, empty = r.empty, effect = r.effect, item = itemID,
								quest = e.quest, title = e.questTitle })
						end
					end
				end
			end
		end
		if meta.pending then pending = true end
		if state or #rewards == 0 or meta.noGuide then
			local found = {}
			local _, pend = Find.scanGear(ns, G, DB, found, tick, state)
			if pend then pending = true end
			for _, c in ipairs(found) do add(c) end
		end
		-- Questbelohnungen werden Vorschlaege der Art "quest": Gebiet der Quest und Stufe des Teils dazu.
		local zones = {}
		for _, r in ipairs(rewards) do
			r.kind = "quest"
			if zones[r.quest] == nil then
				local okQ, q = pcall(DB.Quest, r.quest)
				zones[r.quest] = okQ and type(q) == "table" and q.zoneName or false
			end
			r.zone = zones[r.quest] or nil
			if DB.Get then
				local okG, rec = pcall(DB.Get, r.item)
				if okG and type(rec) == "table" then r.req = rec.req end
			end
		end
		-- Weitere Vorschlaege: Beute, Haendler, Handwerk. Ein Fehler darin laesst den Rest der Tabelle stehen.
		local acc = { pending = false }
		Find.ausrSub(function() Find.ausrSuggest(ns, G, DB, ownedIds, extra, tick, acc, state) end)
		if acc.pending then pending = true end
	end
	local rows = A.merge(equipped, owned, rewards, extra, others)
	-- Was in der Tabelle steht, bekommt noch das zweite Urteil: mit der anderen Skillung oder fuer den anderen Zweck.
	local function second(link, plan, slot) return Find.S.verdict(state, V.Second(state, link, plan, slot)) end
	for _, row in ipairs(state and rows or {}) do
		local o = row.owned or row.other
		if o then o.second = second(o.link, o.needs or false, o.slot) end
		for _, c in ipairs(row.alts) do c.second = second("item:" .. c.item, true, c.slot) end
	end
	local okK, rec2 = pcall(Find.stockRec)
	st.next = { rows = rows, pending = pending, noGear = noGear,
		bankSeen = okK and rec2.bankTime ~= nil or false, line = state and state.line or nil }
end
