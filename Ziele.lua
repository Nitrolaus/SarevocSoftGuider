-- Ziele.lua (ab 1.47.0): Was lohnt sich auf der Hoechststufe noch, wie weit ist es, und was tut ein Haken? Baut die
-- Seiten "Meine Ziele" und "Ruf" fuer das Zielfenster und stellt im Dungeon-Fenster die Dungeons mit besseren Teilen
-- nach oben.
--
-- Eingaben: Polestars Raidzugaenge, die Zaehlungen aus Ruf.lua und der Gebietssuche, der Stand aus Wochenquest.lua, das
-- Ergebnis der Ausruestungsrechnung. Ergebnis: Zeilen fuer Zielfenster.lua. Ein Haken oeffnet eine Fuehrung als festen
-- Weg (Find.open), ein zweiter Klick beendet sie wie das rote X. Von selbst startet hier nichts.
--
-- Grenze: Ruf und Gebiete gehen durch alle Quests. Das laeuft je Bild ein Stueck (Find.ausrTicker); bis dahin stehen
-- die alten Zahlen da oder "wird gezählt ...". Um eine Abgabe darf kein pcall stehen (Lua 5.1).
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
local Find = priv.Find

local RED, YELLOW, GREEN = { 0.77, 0.27, 0.16 }, { 0.62, 0.47, 0.10 }, { 0.24, 0.59, 0.27 } -- Balken
local BRIGHT, PALE = { 0.25, 0.84, 0.24 }, { 0.6, 0.6, 0.6 } -- Woerter ohne Balken
local WAIT, BROKEN = "wird gezählt ...", "Das ging nicht, der Grund steht im Chat."
local NEUTRAL = 4 -- Rufstufe
local ZONES = 4 -- so viele Gebiete nennt die Zeile

local counted = {} -- letzte Zaehlung: rep (aus Find.repScan), zones (Gebiete, die meisten Quests zuerst), failed
local build -- die Funktion, die die offene Seite baut
local told = {} -- [Titel] = true: seit dem Oeffnen schon gemeldet

---------------------------------------------------------------- Haken

-- Kennung des Reiters, der gerade fuehrt: der feste Weg, sonst der gewaehlte Reiter
local function leading()
	local lock = Find.locked()
	if lock then return lock.gid end
	local tabs, active = Polestar.Engine.GetTabs()
	return tabs[active] and tabs[active].guideId or ""
end

-- Gibt der Zeile ihren Haken. on: Dieses Ziel fuehrt gerade. start() ist wahr, wenn die Fuehrung offen ist.
local function tick(row, on, start)
	row.on = on and true or nil
	row.go = function()
		if on then
			Find.reset()
			Find.goalsRefresh()
		elseif start() then
			Find.tools.afterButton()
			Find.goalHide()
		end
	end
	return row
end

local function guide(kind, arg, title)
	local gid, err = Find.open(Polestar, kind, arg, nil, nil, { title = title })
	if not gid then Find.fail(err, title) end
	return gid
end

-- { { name, n }, ... } -> "Stratholme 3, Scholomance 2"; sortiert die Liste, die meisten zuerst
local function byCount(list)
	table.sort(list, function(a, b)
		if a.n ~= b.n then return a.n > b.n end
		return a.name < b.name
	end)
	local out = {}
	for i, e in ipairs(list) do out[i] = e.name .. " " .. e.n end
	return table.concat(out, ", ")
end

---------------------------------------------------------------- Raidzugang

-- Zaehlt die Schritte -> erledigt, alle. Mehrere Gegner fuer denselben Gegenstand sind zusammen einer, ebenso Quests,
-- von denen eine genuegt.
local function progress(st)
	local group, seen, done, all = {}, {}, 0, 0
	for _, e in ipairs(st.steps) do
		for _, id in ipairs(e.step.afterAny or {}) do group[id] = e.step.afterAny[1] end
	end
	for _, e in ipairs(st.steps) do
		local s = e.step
		local key = group[s.id] or s.id or s
		if (s.kind == "drop" or s.kind == "object") and s.item then key = "item " .. s.item.id end
		if not seen[key] and e.state ~= "na" and e.state ~= "skip" then
			seen[key], all = true, all + 1
			if e.state == "done" then done = done + 1 end
		end
	end
	return done, all
end

-- Was als Naechstes ansteht und wo: "Drachkin-Bedrohung, Brennende Steppe"
local function stepText(s, state)
	local what = s.title or s.item and s.item.name or "siehe Polestar"
	if state == "log" then return what .. ", im Questlog" end
	local spot = s.start
	if state == "ready" then what, spot = what .. " abgeben", s.finish end
	local inst = s.instance and Polestar.Dungeons.Get(s.instance)
	local place = inst and inst.name or spot and spot.map and Find.tools.zoneName(spot.map)
	return place and what .. ", " .. place or what
end

local function raidRow(raid, a)
	local title, st = "Raidzugang: " .. raid.name, Polestar.Dungeons.AttunementState(a)
	if st.done then
		return { title = title, sub = "Geschafft: " .. a.name, bar = { part = 1, text = "fertig", color = GREEN } }
	end
	local done, all = progress(st)
	local row = { title = title, bar = { part = done / math.max(all, 1), text = done .. " / " .. all, color = RED } }
	local now = st.steps[st.next or 0]
	if not now then
		row.sub = done == all and "Alle Schritte erledigt, aber nicht in deinen Taschen: " .. a.name
			or "Im Moment geht es hier nicht weiter"
		return row
	end
	row.sub = ("Schritt %d von %d: %s"):format(done + 1, all, stepText(now.step, now.state))
	local arg = raid.key .. ":" .. a.id
	return tick(row, leading() == "lookup/attune/" .. arg, function() return guide("attune", arg, title) end)
end

-- Je offenem Raid, der einen Zugang verlangt, eine Zeile
local function raidRows()
	local D, side, rows = Polestar.Dungeons, Polestar.Lookup.PlayerInfo().code, {}
	local ok, why = D.Load()
	if not ok then
		local sub = why == "off" and "Dungeons sind in Polestar ausgeschaltet."
			or "Polestars Dungeons sind nicht geladen."
		return { { title = "Raidzugang", sub = sub } }
	end
	for _, d in ipairs(D.List()) do
		if d.kind == "raid" and d.attune[side] > 0 then
			for _, a in ipairs(D.Attunements(d.key, side)) do
				if a.open ~= false then rows[#rows + 1] = raidRow(d, a) end
			end
		end
	end
	return rows
end

---------------------------------------------------------------- Ruf

local function repBar(e)
	if not e.standing then return { part = 0, text = "noch unbekannt", color = GREEN } end
	local name = _G["FACTION_STANDING_LABEL" .. e.standing]
	if e.top then return { part = 1, text = name, color = GREEN } end
	local have, all = e.value - e.lo, e.hi - e.lo
	return { part = have / math.max(all, 1), text = ("%s %s / %s"):format(name, Find.P.dots(have), Find.P.dots(all)),
		color = e.standing < NEUTRAL and RED or e.standing == NEUTRAL and YELLOW or GREEN }
end

local function many(n, one, more) return n .. " " .. (n == 1 and one or more) end
local function upTo(rep) return ", bis zu " .. Find.P.dots(rep) .. " Ruf" end

local function repText(e)
	if e.top then return "Mehr Ruf geht hier nicht" end
	local out = {}
	if e.n > 0 then out[1] = many(e.n, "Quest", "Quests") .. upTo(e.rep) end
	if e.more > 0 then
		local what = out[1] and e.more .. " weitere" or many(e.more, "Quest", "Quests")
		out[#out + 1] = what .. " mit Gruppe"
	end
	if e.grey > 0 then out[#out + 1] = e.grey .. " graue" .. (out[1] and "" or upTo(e.greyRep)) end
	if #e.hands > 0 then out[#out + 1] = many(#e.hands, "Abgabe", "Abgaben") .. " bereit" end
	return out[1] and table.concat(out, ", ") or "Keine Quests mehr offen, Ruf gibt es noch über Abgaben"
end

-- Laesst sich bei der Fraktion mit der jetzigen Spielweise etwas tun?
local function doable(e) return not e.top and e.n + e.grey + #e.hands > 0 end

local function repRow(e, before)
	local row = { title = before .. e.name, sub = repText(e), bar = repBar(e) }
	if not doable(e) then return row end
	return tick(row, leading() == "lookup/sgfind/rep" .. e.id, function()
		Find.tools.db().goalRep = e.id
		return guide("sgfind", "rep" .. e.id, "Ruf: " .. e.name)
	end)
end

-- Die Zeile in "Meine Ziele": die zuletzt gewaehlte Fraktion, solange bei ihr etwas geht, sonst die ergiebigste
local function repGoal()
	if not counted.rep then return { title = "Ruf", sub = counted.failed and BROKEN or WAIT } end
	local last, pick = Find.tools.db().goalRep, nil
	for _, e in ipairs(counted.rep) do
		if doable(e) and (not pick or e.id == last) then pick = e end
	end
	return pick and repRow(pick, "Ruf: ") or { title = "Ruf", sub = "Keine Quests mehr offen, die dir Ruf bringen" }
end

---------------------------------------------------------------- Ausruestung

local function better(n) return many(n, "besseres Teil", "bessere Teile") end

local function showGear()
	Find.goalHide()
	if not Find.ausrBuild():IsShown() then Find.ausrOpen() end
end

-- Wohin der Haken fuehrt: zum Dungeon, der schon gefuehrt wird, wenn dort etwas Besseres liegt, sonst zu dem mit den
-- meisten besseren Teilen. Raids nicht, dorthin geht niemand allein. -> sein Schluessel, ob er gerade gefuehrt wird
local function gearDungeon(places)
	local now, best = leading():match("^lookup/sgdungeon/(.+)$"), nil
	for _, e in ipairs(places) do
		local d = e.key and Polestar.Dungeons.Get(e.key)
		if d and d.kind ~= "raid" and (not best or e.key == now) then best = e.key end
	end
	return best, best ~= nil and best == now
end

local function gearRow()
	local st, row = Find.ausr, { title = "Ausrüstung", more = { text = "Teile ansehen", run = showGear } }
	local n, places = Find.ausrPlaces(st.rows or {})
	if n == 0 then
		row.sub = not st.rows and "wird gerechnet ..." or st.noGear and "Polestars Ausrüstungsdaten sind nicht geladen"
			or "Kein besseres Teil bekannt, an das du gerade herankommst"
		return row
	end
	row.title, row.sub = "Ausrüstung: " .. better(n), byCount(places)
	local key, on = gearDungeon(places)
	if not key then return row end
	return tick(row, on, function()
		-- waehlen wie mit dem Haken im Dungeon-Fenster: Dann kennt ihn auch das Abgeben nach dem Lauf
		Polestar.UI.DungeonsSection.Pick(key, true)
		return Find.tools.goDungeon(key)
	end)
end

---------------------------------------------------------------- Wochenquest und Gebiete

local function weekRow()
	local w = Find.weekState(Polestar)
	if not w then return nil end
	local row = { title = Find.WEEK_TITLE }
	if w.done then
		row.sub, row.mark = "Diese Woche erledigt", { text = "erledigt", color = PALE }
		return row
	end
	if not w.quest then
		row.sub, row.mark = "Diese Woche noch offen", { text = "offen", color = BRIGHT }
	elseif w.ready then
		row.sub, row.mark = "Alles beisammen, abgeben bei " .. w.giver.name, { text = "abgeben", color = BRIGHT }
	else
		row.sub = "Fehlt noch: " .. byCount(w.missing)
		row.bar = { part = w.have / w.all, text = w.have .. " / " .. w.all, color = YELLOW }
	end
	return tick(row, leading() == "lookup/sgfind/weekly", function()
		return guide("sgfind", "weekly", Find.WEEK_TITLE)
	end)
end

local function openList()
	Find.goalHide()
	Find.tools.nextZone()
end

local function zoneRow()
	local T, zones = Find.tools, counted.zones
	local row = { title = "Gebiete mit offenen Quests", more = { text = "Liste öffnen", run = openList } }
	if not zones or #zones == 0 then
		row.sub = zones and "Kein Gebiet mehr mit genug offenen Quests" or counted.failed and BROKEN or WAIT
		return row
	end
	local names = {}
	for i = 1, math.min(ZONES, #zones) do names[i] = T.zoneName(zones[i].map) .. " " .. zones[i].n end
	row.sub = table.concat(names, ", ") .. (#zones > ZONES and " und mehr" or "")
	return tick(row, leading():find("^lookup/sgzone/"), function() return T.openZone(zones[1].map) end)
end

---------------------------------------------------------------- Seiten

-- Eine Zeile oder keine -> Liste, wie sie raidRows liefert
local function one(make)
	return function() return { make() } end
end

local PARTS = { { "Raidzugang", raidRows }, { "Ruf", one(repGoal) }, { "Ausrüstung", one(gearRow) },
	{ "Wochenquest", one(weekRow) }, { "Gebiete", one(zoneRow) } }

local function report(title, err)
	if not told[title] then Find.tools.say("error", title .. " ging nicht: " .. tostring(err)) end
	told[title] = true
end

-- Scheitert ein Teil, etwa nach einem Update von Polestar, sagt seine Zeile das, und die uebrigen bleiben brauchbar.
local function goalsPage()
	local rows = {}
	for _, part in ipairs(PARTS) do
		local ok, got = pcall(part[2])
		if not ok then
			report(part[1], got)
			got = { { title = part[1], sub = BROKEN } }
		end
		for _, row in ipairs(got) do rows[#rows + 1] = row end
	end
	return { title = "Meine Ziele", rows = rows,
		hint = "Ein Haken, und Polestar führt dich Schritt für Schritt. Von selbst startet nichts." }
end

local function repPage()
	local rows = {}
	for i, e in ipairs(counted.rep or {}) do rows[i] = repRow(e, "") end
	return { title = "Ruf", rows = rows, back = Find.goalsOpen, hint = "Quests ab Stufe 48, graue kommen danach.",
		empty = counted.rep and "Keine Quests mehr offen, die dir Ruf bringen." or counted.failed and BROKEN or WAIT }
end

local function show()
	local ok, page = pcall(build)
	if ok then Find.goalShow(page) else report("Das Fenster", page) end
end

-- Fuellt die offene Seite neu; auch von der Ausruestungsrechnung gerufen, wenn sie fertig ist (Find.ausrStep)
function Find.goalsRefresh()
	if build and Find.goalOpen() then show() end
end

---------------------------------------------------------------- Zaehlen und oeffnen

local counting = false

local function recount()
	local T, pause = Find.tools, Find.ausrTicker()
	counted.rep = Find.repScan(Polestar, pause)
	local zones = {}
	for _, z in ipairs(T.ranked(T.survey(pause), Polestar.Compat.GetUnitZone("player"))) do
		if not T.zoneHidden(z.map) then zones[#zones + 1] = z end
	end
	counted.zones = zones
end

local function count()
	if counting then return end
	local co = coroutine.create(recount)
	local function step()
		local ok, err = coroutine.resume(co)
		if ok and coroutine.status(co) ~= "dead" then return C_Timer.After(0, step) end -- naechstes Bild
		counting, counted.failed = false, not ok
		if not ok then report("Das Zählen", err) end
		Find.goalsRefresh()
	end
	counting, counted.failed = true, false
	C_Timer.After(0, step)
end

local function open(page)
	if not Find.ready() then return end
	if build == page and Find.goalOpen() then return Find.goalHide() end
	build, told = page, {}
	local st = Find.ausr
	if not (st.rows or st.running or st.timer) then Find.ausrRequest(0) end -- die letzte Rechnung ist gescheitert
	count()
	show()
end

function Find.goalsOpen() open(goalsPage) end
function Find.repOpen() open(repPage) end

---------------------------------------------------------------- Dungeon-Fenster

local parts = {} -- [Dungeon] = Zahl der besseren Teile, fuer die Zeilen des offenen Dungeon-Fensters

function Find.goalParts(key) return parts[key] and " - " .. better(parts[key]) or "" end

-- Die Eintraege, in denen etwas Besseres liegt, kommen nach oben. Eintrag: Polestars Dungeon oder { header = "..." }
local function partsFirst(list)
	local top, rest = {}, {}
	for _, d in ipairs(list) do
		local to = d.key and parts[d.key] and top or rest
		to[#to + 1] = d
	end
	if #top == 0 then return list end
	table.sort(top, function(a, b)
		if parts[a.key] ~= parts[b.key] then return parts[a.key] > parts[b.key] end
		return a.name < b.name
	end)
	table.insert(top, 1, { header = "Mit besseren Teilen für dich" })
	if rest[1] and not rest[1].header then top[#top + 1] = { header = "Weitere Dungeons für deine Stufe" } end
	for _, d in ipairs(rest) do top[#top + 1] = d end
	return top
end

-- Ordnet das Dungeon-Fenster auf der Hoechststufe. Passt nicht alles in rows Zeilen, nennt die letzte, wie viele
-- fehlen.
function Find.goalDungeons(list, rows)
	parts = {}
	if not Find.maxed() then return list end
	local _, places = Find.ausrPlaces(Find.ausr.rows or {})
	for _, e in ipairs(places) do
		if e.key then parts[e.key] = e.n end
	end
	local out = partsFirst(list)
	local over = #out - rows + 1
	if over < 2 then return out end
	for i = #out, rows, -1 do out[i] = nil end
	out[rows] = { header = "Dazu " .. over .. " noch niedrigere" }
	return out
end
