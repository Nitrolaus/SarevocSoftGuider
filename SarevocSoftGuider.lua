-- Sarevoc's PoleStar SoftGuider - sanfte Fuehrung fuer Polestar.
-- 1. Schaltet das Polestar-Profil nach Lage: allein -> "Default", Gruppe mit Gildenmitglied -> "Gilde",
--    Gruppe ohne Gildenmitglied -> "Gruppe". Optional fest waehlbar (Solo oder Gruppe). Im Kampf wird erst danach umgeschaltet.
-- 2. Merkt sich je Charakter abgebrochene Quests (SarevocSoftGuiderCharDB.dropped) und abgegebene wiederholbare Quests
--    (SarevocSoftGuiderCharDB.repeatDone) und schlaegt sie nicht wieder vor, ebenso nicht bei "Gebiet pruefen".
--    Nimmt man eine solche Quest selbst wieder an, ist sie vergessen.
-- 3. Knopfleiste unter dem Polestar-Fenster: "Gebiet prüfen", "Nächstes Gebiet", "Solo spielen", "Gruppe", "Dungeon".
-- 4. Questie-Fokus fuehrt Polestar zu genau dieser Quest; einmalig aufgeraeumte Polestar-Ansicht je Profil.
-- /softguider zeigt die Lage, /softguider gebiet prueft das Gebiet, /softguider gebiete zeigt die Gebietswahl,
-- /softguider leeren vergisst alle gemerkten Quests.
-- Lizenz: GPLv3, siehe LICENSE.

local function originalActive()
	local f = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
	return f and f("JuPolestar") and true or false
end

local PROFILE = { solo = "Default", guild = "Gilde", group = "Gruppe" }
local LABEL = { solo = "Allein", guild = "Gildengruppe", group = "Fremde Gruppe" }
local TAG = "|cff4aa3ffSoftGuider|r: "

local frame = CreateFrame("Frame")
local lastState, pending, queued
local turnedIn = {}

local function guildInGroup()
	if not IsInGuild() then return false end
	local raid = IsInRaid()
	for i = 1, GetNumGroupMembers() do
		local unit = raid and ("raid" .. i) or ("party" .. i)
		if UnitExists(unit) and not UnitIsUnit(unit, "player") and UnitIsInMyGuild(unit) then return true end
	end
	return false
end

-- Fester Modus (SarevocSoftGuiderCharDB.mode): "solo", "group" oder nil = Automatik nach Gruppe.
local function currentState()
	local m = SarevocSoftGuiderCharDB and SarevocSoftGuiderCharDB.mode
	if m == "solo" then return "solo" end
	if m ~= "group" and not IsInGroup() then return "solo" end
	return guildInGroup() and "guild" or "group"
end

-- Polestar-Ansicht wie beim Autor (transparent, Nacht, Sterne, aufgeraeumt), einmal je Profil gesetzt,
-- danach in Polestars Einstellungen frei umstellbar. Neue Fassung: LOOK_VERSION erhoehen.
local LOOK_VERSION = 1
local LOOK = {
	["ui.outlevelNotice"] = false,      -- Banner "fuer diesen Guide ueberlevelt"
	["guideWindow.foldDone"] = true,    -- erledigte Ziele zu einer Zeile buendeln
	["guideWindow.xpLine"] = false,     -- Plan-Zeile (Stufe, Ruhebonus, Schlafsack)
	["guideWindow.pace"] = false,
	["guideWindow.stillToDo"] = false,  -- "Noch offen"
	["ui.style"] = "transparent",
	["ui.scheme"] = "night",
	["ui.scale"] = 0.85,
	["ui.width"] = 346,
	["nav.lineStyle"] = "sparkle",
	["nav.worldTrail"] = true,
}

-- Einmal je Profil nach dem LOOK: solo ueberspringt Gruppenquests, Gilde macht sie, fremde Gruppe fragt;
-- abgebrochene Quests holt Polestar nicht zurueck (passt zur Merkliste).
local SETUP_VERSION = 1
local SETUP = {
	Default = { ["behavior.groupQuests"] = "skip", ["behavior.lostQuests"] = "skip" },
	Gilde = { ["behavior.groupQuests"] = "do", ["behavior.lostQuests"] = "skip", ["behavior.dungeons"] = "ask" },
	Gruppe = { ["behavior.groupQuests"] = "ask", ["behavior.lostQuests"] = "skip" },
}

local function applyLook()
	local ns, P = Polestar, Polestar and Polestar.Profiles
	if not (ns and ns.Set and ns.Get and P and P.Active and type(SarevocSoftGuiderDB) == "table") then return end
	local name = P.Active() or "?"
	local acc = SarevocSoftGuiderDB
	acc.look = type(acc.look) == "table" and acc.look or {}
	if (acc.look[name] or 0) < LOOK_VERSION then
		for k, v in pairs(LOOK) do
			if ns.Get(k) ~= v then ns.Set(k, v) end
		end
		acc.look[name] = LOOK_VERSION
	end
	acc.setup = type(acc.setup) == "table" and acc.setup or {}
	local S = SETUP[name]
	if S and (acc.setup[name] or 0) < SETUP_VERSION then
		for k, v in pairs(S) do
			if ns.Get(k) ~= v then ns.Set(k, v) end
		end
		acc.setup[name] = SETUP_VERSION
	end
end

local function apply()
	queued = false
	if originalActive() then return end -- die private Fassung schaltet selbst
	local P = Polestar and Polestar.Profiles
	if not (P and P.Switch and P.Active and P.Exists) then return end
	if InCombatLockdown() then pending = true; return end
	pending = false
	local state = currentState()
	local name = PROFILE[state]
	if not P.Exists(name) then
		local created, why = false, nil
		if P.New then
			local ok, reason = P.New(name, "Default")
			if ok then
				created = true
				print(TAG .. "Polestar-Profil \"" .. name .. "\" angelegt (Kopie von Default).")
			else
				why = reason
			end
		end
		if not created then
			if state ~= lastState then
				print(TAG .. LABEL[state] .. " - Profil \"" .. name .. "\" fehlt, nichts umgeschaltet."
					.. (why and (" (" .. tostring(why) .. ")") or ""))
			end
			lastState = state
			applyLook()
			return
		end
	end
	if P.Active() ~= name then P.Switch(name) end
	applyLook()
	if state ~= lastState then
		local fixed = (SarevocSoftGuiderCharDB and SarevocSoftGuiderCharDB.mode) and " (fest gewählt)" or ""
		print(TAG .. LABEL[state] .. fixed)
		lastState = state
	end
end

-- Mehrere Ereignisse kurz hintereinander werden zu einem Umschalten zusammengefasst.
local function schedule(delay)
	if queued then return end
	queued = true
	C_Timer.After(delay or 1, apply)
end

-- Gruppensuche: nur bei fest gewaehltem Modus "Gruppe".
local function groupSearch()
	return SarevocSoftGuiderCharDB ~= nil and SarevocSoftGuiderCharDB.mode == "group"
end

local function db()
	SarevocSoftGuiderCharDB = type(SarevocSoftGuiderCharDB) == "table" and SarevocSoftGuiderCharDB or {}
	local d = SarevocSoftGuiderCharDB
	d.dropped = type(d.dropped) == "table" and d.dropped or {}
	d.repeatDone = type(d.repeatDone) == "table" and d.repeatDone or {}
	d.zoneDone = type(d.zoneDone) == "table" and d.zoneDone or {}
	return d
end

-- Fuer "Gebiet prüfen" und "Nächstes Gebiet": diese Quest nicht vorschlagen.
local function hidden(id)
	local d = SarevocSoftGuiderCharDB
	return d and ((d.dropped and d.dropped[id]) or (d.repeatDone and d.repeatDone[id])) and true or false
end

local function isRepeatable(q)
	local C = Polestar and Polestar.Codex
	local r = C and C.Quest and C.Quest(q)
	return type(r) == "table" and r.repeatable and true or false
end

local function isCompleted(q)
	return C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(q) or false
end

frame:SetScript("OnEvent", function(_, event, a, b)
	if event == "ADDON_LOADED" then
		if a == "SarevocSoftGuider" then
			db()
			SarevocSoftGuiderDB = type(SarevocSoftGuiderDB) == "table" and SarevocSoftGuiderDB or {}
			local acc = SarevocSoftGuiderDB
			acc.dislike = type(acc.dislike) == "table" and acc.dislike or {}
		end
	elseif event == "PLAYER_LOGIN" then
		if originalActive() then return end
		schedule(3)
	elseif event == "PLAYER_REGEN_ENABLED" then
		if pending then schedule(0.5) end
	elseif event == "QUEST_ACCEPTED" then
		local q = b or a
		if type(q) == "number" then
			local d = db()
			d.dropped[q], d.repeatDone[q] = nil, nil
		end
	elseif event == "QUEST_TURNED_IN" then
		if type(a) == "number" then
			turnedIn[a] = true
			if isRepeatable(a) then db().repeatDone[a] = true end
		end
	elseif event == "QUEST_REMOVED" then
		local q = a
		if type(q) ~= "number" then return end
		-- Kurz warten: beim Abgeben kommt QUEST_TURNED_IN, und die Quest gilt dann als erledigt.
		C_Timer.After(1, function()
			if not turnedIn[q] and not isCompleted(q) then db().dropped[q] = true end
		end)
	else
		schedule(1)
	end
end)

for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "GROUP_ROSTER_UPDATE", "PLAYER_GUILD_UPDATE",
	"GUILD_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED" }) do
	frame:RegisterEvent(e)
end

---------------------------------------------------------------------------
-- Gebiet pruefen: Quests im aktuellen Gebiet, die der Spieler allein schafft, als eigener Polestar-Guide
-- (Planer "sgzone"). Je Questgeber ein Schritt mit Annehmen-Zielen; Polestar fuehrt mit Pfeil und
-- Sternen hin, angenommen wird selbst. Nicht dabei: graue Quests, mehr als 3 Stufen
-- ueber dem Spieler, Gruppen-, Elite-, Dungeon- und Raidquests, abgebrochene Quests, schon angenommene.
---------------------------------------------------------------------------

local ABOVE = 3      -- Stufen ueber dem Spieler, die noch vorgeschlagen werden
local MAX_STOPS = 10 -- Questgeber je Durchgang
local GROUP_KINDS = { dungeon = true, raid = true, ["group-elite"] = true }

local function prereqsDone(q, K)
	for _, id in ipairs(q.pre or {}) do
		if not K.IsQuestCompleted(id) then return false end
	end
	local any = q.preAny or {}
	if #any == 0 then return true end
	for _, id in ipairs(any) do
		if K.IsQuestCompleted(id) then return true end
	end
	return false
end

-- Wie Polestar_FreeMode (groupKind/takesGroup): Gruppenquest nach Art, Dungeon-Markierung oder Elite-Ziel.
local function takesGroup(q, C, D, code)
	if GROUP_KINDS[q.kind] then return true end
	local mark = D and D.QuestMark and D.QuestMark(q.id)
	if mark and not mark.quest and not mark.breadcrumb then return true end
	for _, o in ipairs(q.objectives or {}) do
		local npc = o.type == "kill" and C.Npc(o.id) or nil
		if npc and (npc.elite or npc.boss or npc.instance) and not npc.faction then return true end
		local m = o.elites and code and o.elites[code]
		if m and m.rank then return true end
	end
	return false
end

-- Dungeon- oder Raidquest: nach Art oder Dungeon-Markierung (wie die ersten Zeilen von takesGroup).
local function inDungeon(q, D)
	if q.kind == "dungeon" or q.kind == "raid" then return true end
	local mark = D and D.QuestMark and D.QuestMark(q.id)
	return (mark and not mark.quest and not mark.breadcrumb) and true or false
end

-- Der Questgeber im Gebiet `map` (nur NPCs, die der Spieler ansprechen darf) oder nil.
local function giverIn(q, map, C, Lk, p)
	for _, id in ipairs(q.start and q.start.npc or {}) do
		local npc = C.Npc(id)
		if npc and npc.spawns and Lk.SideOK(npc.faction, p) then
			for _, s in ipairs(npc.spawns) do
				if s.map == map and s.x and s.y then
					return { npc = id, name = npc.name, map = s.map, x = s.x, y = s.y, f = s.f == "e" and "e" or nil }
				end
			end
		end
	end
	return nil
end

local function zoneGuide(map)
	local ns = Polestar
	local C, Lk, K = ns and ns.Codex, ns and ns.Lookup, ns and ns.Compat
	if not (C and Lk and K and Lk.PlayerInfo and Lk.QuestBlock and Lk.SideOK) then return nil, "missing" end
	map = tonumber(map)
	if not map then return nil, "unknown" end
	local p = Lk.PlayerInfo()
	local QDB = ns.QuestDB
	local grey = QDB and QDB.GreyLevel and QDB.GreyLevel(p.level) or 0
	local ids, givers, list = {}, {}, {}
	local grp = groupSearch()
	C.Each("quest", function(id) ids[#ids + 1] = id end)
	for _, id in ipairs(ids) do
		local q = C.Quest(id)
		local fits = false
		if type(q) == "table" and q.level and not q.unseen and not hidden(id)
			and q.level > grey and q.level <= p.level + ABOVE
			and not K.IsOnQuest(id) and not Lk.QuestBlock(q, p)
			and prereqsDone(q, K) then
			if grp then
				fits = not inDungeon(q, ns.Dungeons)
			else
				fits = not takesGroup(q, C, ns.Dungeons, p.code)
			end
		end
		if fits then
			local g = giverIn(q, map, C, Lk, p)
			if g then
				local e = givers[g.npc]
				if not e then
					e = g
					e.quests = {}
					givers[g.npc] = e
					list[#list + 1] = e
				end
				e.quests[#e.quests + 1] = q
			end
		end
	end
	if #list == 0 then return nil, "noguide" end
	-- Reihenfolge: vom Spieler aus jeweils zum naechsten Questgeber (Karte 0-100).
	-- Steht der Spieler in einem anderen Gebiet, beginnt der Weg beim Questgeber mit den meisten Quests.
	local cx, cy
	if K.GetUnitZone and K.GetUnitZone("player") == map then
		local _, px, py = K.GetPlayerMapPosition()
		cx, cy = px, py
	end
	if not cx then
		table.sort(list, function(a, b) return #a.quests > #b.quests end)
		cx, cy = list[1].x, list[1].y
	end
	local route = {}
	while #list > 0 and #route < MAX_STOPS do
		local best, bestD
		for i, e in ipairs(list) do
			local d = (e.x - cx) ^ 2 + (e.y - cy) ^ 2
			if not bestD or d < bestD then best, bestD = i, d end
		end
		local e = table.remove(list, best)
		route[#route + 1] = e
		cx, cy = e.x, e.y
	end
	local steps = {}
	for _, e in ipairs(route) do
		local goals, levels = {}, {}
		for _, q in ipairs(e.quests) do
			goals[#goals + 1] = { t = "accept", quest = q.id, title = q.title, npc = e.npc, npcName = e.name,
				map = e.map, x = e.x, y = e.y, f = e.f, minLevel = q.minLevel }
			levels[#levels + 1] = tostring(q.level)
		end
		local lead = grp and "Mit Gruppe machbar, Stufe " or "Allein machbar, Stufe "
		steps[#steps + 1] = { title = e.name or "Questgeber",
			note = lead .. table.concat(levels, ", ") .. ".",
			goals = goals }
	end
	local name = K.MapName and K.MapName(map) or tostring(map)
	return { title = "Gebiet: " .. name, steps = steps }
end

-- Alle Gebiete des Kontinents im Vergleich: je Gebiet passende Allein-Quests (gruene halb) und erledigte.
local MIN_HERE = 5    -- weniger passende Quests: ein besseres Gebiet anbieten
local WORN = 0.75     -- ab diesem Anteil erledigter Quests gilt ein Gebiet als abgespielt

local function continentOf(map)
	if not map then return nil end
	for _ = 1, 12 do
		local info = C_Map.GetMapInfo(map)
		if not info then return nil end
		if info.mapType == 2 then return map end
		if not info.parentMapID or info.parentMapID == 0 then return nil end
		map = info.parentMapID
	end
	return nil
end

local function firstSpawnMap(q, C, Lk, p)
	for _, id in ipairs(q.start and q.start.npc or {}) do
		local npc = C.Npc(id)
		if npc and npc.spawns and npc.spawns[1] and Lk.SideOK(npc.faction, p) then
			for _, s in ipairs(npc.spawns) do
				if s.map == q.zone then return s.map end
			end
			return npc.spawns[1].map
		end
	end
	return nil
end

local function survey()
	local ns = Polestar
	local C, Lk, K = ns.Codex, ns.Lookup, ns.Compat
	local p = Lk.PlayerInfo()
	local grey = ns.QuestDB and ns.QuestDB.GreyLevel and ns.QuestDB.GreyLevel(p.level) or 0
	local zones = {}
	local grp = groupSearch()
	C.Each("quest", function(id)
		local q = C.Quest(id)
		if type(q) ~= "table" or not q.level or q.unseen then return end
		-- Nur Quests, die ein Gebiet zum Leveln machen: keine Klassen-, Berufs-, Fest-, PvP- und wiederholbaren Quests.
		if q.kind and q.kind ~= "solo" and not GROUP_KINDS[q.kind] then return end
		local block = Lk.QuestBlock(q, p)
		local open = not block and not hidden(id) and q.level > grey and q.level <= p.level + ABOVE
			and not K.IsOnQuest(id) and prereqsDone(q, K)
		if not open and block ~= "done" then return end
		-- Das Gebiet, unter dem das Questlog die Quest fuehrt; sonst wo der Questgeber steht.
		local map = q.logZone or firstSpawnMap(q, C, Lk, p)
		if not map then return end
		local z = zones[map]
		if not z then z = { map = map, n = 0, w = 0, g = 0, done = 0 }; zones[map] = z end
		if not open then
			z.done = z.done + 1
		elseif takesGroup(q, C, ns.Dungeons, p.code) and (not grp or inDungeon(q, ns.Dungeons)) then
			z.g = z.g + 1
		else
			z.n = z.n + 1
			z.w = z.w + ((q.level >= p.level - 2) and 1 or 0.5)
		end
	end)
	for _, z in pairs(zones) do z.share = z.done / math.max(1, z.done + z.n + z.g) end
	return zones
end

-- Ausgeblendet: "Fertig" gilt fuer diesen Charakter, "Mag ich nicht" fuer alle.
local function zoneHidden(map)
	local c, a = SarevocSoftGuiderCharDB, SarevocSoftGuiderDB
	return (c and c.zoneDone and c.zoneDone[map]) or (a and a.dislike and a.dislike[map]) or false
end

local function levelsOf(map)
	local M = Polestar.Maps
	if not (M and M.GetZoneLevels) then return nil end
	local lo, hi = M.GetZoneLevels(map)
	return lo, hi
end

-- Gebiete ausser `here` nach Eignung fuer den Spieler allein: passende Quests (gruene halb) mal Anteil noch offen;
-- Gebiet weit ueber der Stufe halb, anderer Kontinent etwas weniger. Nur Gebiete mit Stufenangabe in
-- Polestar (keine Hauptstaedte), nicht unter der Stufe, mindestens MIN_HERE Quests, weniger als WORN erledigt.
local function ranked(zones, here)
	local cont = continentOf(here)
	local p = Polestar.Lookup.PlayerInfo()
	local withLevels = Polestar.Maps and Polestar.Maps.GetZoneLevels
	local list = {}
	for m, z in pairs(zones) do
		local lo, hi = levelsOf(m)
		-- Nie ein Gebiet unter der Stufe: hoechste Gebietsstufe mehr als 2 unter dem Charakter.
		if m ~= here and z.n >= MIN_HERE and z.share < WORN and (lo or not withLevels) and not (hi and hi < p.level - 2) then
			local f = 1
			if lo and p.level < lo - 2 then f = f * 0.5 end
			local c = continentOf(m)
			z.other = (cont and c and c ~= cont) and true or false
			if z.other then
				f = f * 0.85
				local info = C_Map.GetMapInfo(c)
				z.contName = info and info.name or "?"
			end
			z.lo, z.hi = lo, hi
			z.score = z.w * (1 - z.share) * f
			list[#list + 1] = z
		end
	end
	table.sort(list, function(a, b) return a.score > b.score end)
	return list
end

local function zoneName(m)
	local K = Polestar.Compat
	return K.MapName and K.MapName(m) or tostring(m)
end

-- Gebiet eines Reiters: Gebiet-Reiter dieses Addons (zweiter Wert true) oder Polestar-Route mit `zone`.
local function zoneOfGuide(gid)
	if type(gid) ~= "string" then return nil end
	local m = gid:match("^lookup/sgzone/(%d+)$")
	if m then return tonumber(m), true end
	local G = Polestar.Guides
	local g = G and G.Get and G.Get(gid)
	return g and tonumber(g.zone) or nil, false
end

-- Je Gebiet nur ein Reiter und hoechstens ein Gebiet-Reiter: schliesst Gebiet-Reiter, deren Gebiet schon
-- eine Polestar-Route offen hat, und alle ausser dem fuer `keep`. Gibt die geschlossenen Gebiete zurueck.
local function tidyTabs(keep)
	local E = Polestar.Engine
	if not (E and E.GetTabs and E.CloseTab) then return {} end
	local tabs = E.GetTabs()
	local route = {}
	for _, t in ipairs(tabs) do
		local z, own = zoneOfGuide(t.guideId)
		if z and not own then route[z] = true end
	end
	local closed = {}
	for i = #tabs, 1, -1 do
		local z, own = zoneOfGuide(tabs[i].guideId)
		if own and (route[z] or z ~= keep) then
			E.CloseTab(i, true)
			table.insert(closed, 1, zoneName(z))
		end
	end
	return closed
end

local function routeTab(map)
	for i, t in ipairs(Polestar.Engine.GetTabs()) do
		local z, own = zoneOfGuide(t.guideId)
		if z == map and not own then return i end
	end
	return nil
end

-- Beim Einloggen einmal aufraeumen. Behalten wird der Gebiet-Reiter des zuletzt gewaehlten Gebiets, sonst
-- der aktive, sonst der letzte - Gebiete, die "Fertig" oder "Mag ich nicht" sind, nie.
local function tidyAtLogin()
	local E = Polestar and Polestar.Engine
	if not (E and E.GetTabs) then return end
	local tabs, active = E.GetTabs()
	local want, byWant, byActive, last = db().playing, nil, nil, nil
	for i, t in ipairs(tabs) do
		local z, own = zoneOfGuide(t.guideId)
		if own and not zoneHidden(z) then
			last = z
			if z == want then byWant = z end
			if i == active then byActive = z end
		end
	end
	local closed = tidyTabs(byWant or byActive or last)
	if #closed > 0 then print(TAG .. "doppelte Gebiet-Reiter geschlossen: " .. table.concat(closed, ", ") .. ".") end
end

local function noneMessage()
	if groupSearch() then
		return TAG .. "Hier gibt es keine passenden Quests mehr, die ihr als Gruppe schafft."
	end
	return TAG .. "Hier gibt es keine passenden Quests mehr, die du allein schaffst."
end

local function openZone(map)
	-- Hat Polestar fuer dieses Gebiet schon eine Route offen, gilt die (die Route bleibt erhalten).
	local E = Polestar.Engine
	local r = E and E.GetTabs and routeTab(map)
	if r then
		E.SelectTab(r)
		tidyTabs(nil)
		db().playing = map
		print(TAG .. zoneName(map) .. ": Polestar hat dafür schon eine Route offen, die gilt.")
		return true
	end
	local ok, err = Polestar.Lookup.Guide("sgzone", map)
	if not ok and err == "tabs" and #tidyTabs(map) > 0 then
		ok, err = Polestar.Lookup.Guide("sgzone", map)
	end
	if ok then
		tidyTabs(map)
		db().playing = map
		return true
	end
	if err == "noguide" then
		print(noneMessage())
	elseif err == "tabs" then
		print(TAG .. "Alle sechs Polestar-Reiter sind belegt - schließ einen und versuch es noch einmal.")
	else
		print(TAG .. "Gebiet prüfen ging nicht (" .. tostring(err) .. ").")
	end
	return false
end

StaticPopupDialogs.SAREVOCSOFTGUIDER_ZONE = {
	text = "%s",
	button1 = "Dorthin",
	button2 = "Hier bleiben",
	OnAccept = function(_, data) if data then openZone(data.best) end end,
	OnCancel = function(_, data, reason)
		if not (data and reason == "clicked") then return end
		if data.hereN > 0 then
			openZone(data.here)
		else
			print(noneMessage())
		end
	end,
	timeout = 0, whileDead = true, hideOnEscape = true, noCancelOnEscape = true, preferredIndex = 3,
}

local function checkZone()
	local ns = Polestar
	if not (ns and ns.Lookup and ns.Lookup.Guide and ns.Compat and ns.Codex) then print(TAG .. "Polestar ist noch nicht bereit."); return end
	local map = ns.Compat.GetUnitZone and ns.Compat.GetUnitZone("player")
	if not map then print(TAG .. "Gebiet nicht erkannt (in einer Instanz?)."); return end
	if ns.Codex.Load then ns.Codex.Load() end
	local zones = survey()
	local here = zones[map] or { n = 0, w = 0, share = 0 }
	local best
	for _, z in ipairs(ranked(zones, map)) do
		if not zoneHidden(z.map) then best = z; break end
	end
	local _, hiHere = levelsOf(map)
	local low = hiHere and hiHere < ns.Lookup.PlayerInfo().level - 2
	local thin = here.n < MIN_HERE or here.share >= WORN or zoneHidden(map) or low
	if thin and best then
		local K = ns.Compat
		local name = function(m) return K.MapName and K.MapName(m) or tostring(m) end
		local who = groupSearch() and "deine Gruppe" or "dich allein"
		local text = ("%s: %d passende Quests für " .. who .. ", %d %% der Quests dort hast du schon erledigt.\n\n" ..
			"Besser passt %s: %d Quests, %d %% erledigt.\n\nDorthin führen?"):format(
			name(map), here.n, math.floor(here.share * 100 + 0.5), name(best.map), best.n, math.floor(best.share * 100 + 0.5))
		StaticPopup_Show("SAREVOCSOFTGUIDER_ZONE", text, nil, { best = best.map, here = map, hereN = here.n })
		return
	end
	-- Jeder Klick meldet das Ergebnis, auch wenn das Gebiet schon gespielt wird (sonst sieht man nicht,
	-- dass neu geprueft und der Reiter neu gebaut wurde).
	if here.n > 0 then
		local who = groupSearch() and "eure Gruppe" or "dich allein"
		print(TAG .. ("%s neu geprüft: %d passende Quests für %s, %d %% der Quests dort hast du schon erledigt."):format(
			zoneName(map), here.n, who, math.floor(here.share * 100 + 0.5)))
	end
	openZone(map)
end

---------------------------------------------------------------------------
-- Naechstes Gebiet: die besten Gebiete fuer diesen Charakter allein zur Auswahl. Anhaken fuehrt hin
-- (Guide wie bei "Gebiet prüfen"), "Fertig" blendet ein Gebiet fuer diesen Charakter aus,
-- "Mag ich nicht" fuer alle Charaktere.
---------------------------------------------------------------------------

local ROWS = 6
local picker, showHidden = nil, false

local function accountDB()
	SarevocSoftGuiderDB = type(SarevocSoftGuiderDB) == "table" and SarevocSoftGuiderDB or {}
	local a = SarevocSoftGuiderDB
	a.dislike = type(a.dislike) == "table" and a.dislike or {}
	return a
end

local function refreshPicker()
	local f = picker
	local shown = {}
	for _, z in ipairs(f.ranked or {}) do
		z.hidden = zoneHidden(z.map) and true or false
		if showHidden or not z.hidden then shown[#shown + 1] = z end
		if #shown >= ROWS then break end
	end
	for i, r in ipairs(f.rows) do
		local z = shown[i]
		if z then
			local grp = groupSearch()
			local txt = zoneName(z.map) .. (z.other and (" (" .. z.contName .. ")") or "") .. ": " .. z.n
				.. (grp and " Quests mit Gruppe" or " Quests allein")
			if z.g > 0 then txt = txt .. ", +" .. z.g .. (grp and " Dungeon" or " Gruppe") end
			if z.lo then txt = txt .. " - Stufe " .. z.lo .. "-" .. z.hi end
			txt = txt .. " - " .. math.floor(z.share * 100 + 0.5) .. " % erledigt"
			r.text:SetText(txt)
			if z.hidden then r.text:SetTextColor(0.5, 0.5, 0.5) else r.text:SetTextColor(1, 1, 1) end
			r.check:SetChecked(false)
			r.check:SetScript("OnClick", function()
				f:Hide()
				openZone(z.map)
			end)
			if z.hidden then
				r.done:SetText("Wieder zeigen")
				r.done:SetWidth(100)
				r.done:SetScript("OnClick", function()
					db().zoneDone[z.map] = nil
					accountDB().dislike[z.map] = nil
					refreshPicker()
				end)
				r.dislike:Hide()
			else
				r.done:SetText("Fertig")
				r.done:SetWidth(70)
				r.done:SetScript("OnClick", function()
					db().zoneDone[z.map] = true
					refreshPicker()
				end)
				r.dislike:SetScript("OnClick", function()
					accountDB().dislike[z.map] = true
					refreshPicker()
				end)
				r.dislike:Show()
			end
			r:Show()
		else
			r:Hide()
		end
	end
	f.empty:SetShown(#shown == 0)
end

local function makePicker()
	if picker then return picker end
	local f = CreateFrame("Frame", "SarevocSoftGuiderZones", UIParent, "BasicFrameTemplateWithInset")
	f:SetSize(580, 76 + ROWS * 32)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	tinsert(UISpecialFrames, "SarevocSoftGuiderZones") -- Esc schliesst
	local title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	title:SetPoint("TOP", 0, -5)
	title:SetText("Nächstes Gebiet - hak eines an")
	f.rows = {}
	for i = 1, ROWS do
		local r = CreateFrame("Frame", nil, f)
		r:SetSize(550, 30)
		r:SetPoint("TOPLEFT", 14, -32 - (i - 1) * 32)
		r.check = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate")
		r.check:SetSize(26, 26)
		r.check:SetPoint("LEFT")
		r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		r.text:SetPoint("LEFT", r.check, "RIGHT", 4, 0)
		r.text:SetSize(340, 30)
		r.text:SetJustifyH("LEFT")
		r.dislike = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
		r.dislike:SetSize(100, 22)
		r.dislike:SetPoint("RIGHT")
		r.dislike:SetText("Mag ich nicht")
		r.done = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
		r.done:SetSize(70, 22)
		r.done:SetPoint("RIGHT", r.dislike, "LEFT", -4, 0)
		f.rows[i] = r
	end
	f.empty = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	f.empty:SetPoint("CENTER", 0, 10)
	f.empty:SetText("Kein passendes Gebiet gefunden.")
	local toggle = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
	toggle:SetSize(22, 22)
	toggle:SetPoint("BOTTOMLEFT", 12, 8)
	toggle:SetScript("OnClick", function(self)
		showHidden = self:GetChecked() and true or false
		refreshPicker()
	end)
	local tt = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	tt:SetPoint("LEFT", toggle, "RIGHT", 2, 0)
	tt:SetText("Ausgeblendete Gebiete mit anzeigen")
	picker = f
	return f
end

local function nextZone()
	local ns = Polestar
	if not (ns and ns.Lookup and ns.Lookup.Guide and ns.Compat and ns.Codex) then print(TAG .. "Polestar ist noch nicht bereit."); return end
	if ns.Codex.Load then ns.Codex.Load() end
	local map = ns.Compat.GetUnitZone and ns.Compat.GetUnitZone("player")
	local f = makePicker()
	f.ranked = ranked(survey(), map)
	f:Show()
	refreshPicker()
end

---------------------------------------------------------------------------
-- Knopfleiste unter dem Polestar-Fenster (PolestarGuideFrame); sie zeigt und versteckt sich mit ihm.
---------------------------------------------------------------------------

-- Gebiet, das gerade ueber "Gebiet prüfen" oder "Nächstes Gebiet" gefuehrt wird: der offene Gebiet-Reiter,
-- sonst die Polestar-Route des dort gewaehlten Gebiets; nil, wenn keins.
local READY = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14:14|t "
local function playedZone()
	local E = Polestar and Polestar.Engine
	if not (E and E.GetTabs) then return nil end
	local tabs = E.GetTabs()
	local want = SarevocSoftGuiderCharDB and SarevocSoftGuiderCharDB.playing
	local route
	for _, t in ipairs(tabs) do
		local z, own = zoneOfGuide(t.guideId)
		if own then return z end
		if want and z == want then route = z end
	end
	return route
end

local bar, soloBtn, groupBtn

local function refreshModeButtons()
	if not (bar and soloBtn and groupBtn) then return end
	local m = SarevocSoftGuiderCharDB and SarevocSoftGuiderCharDB.mode
	soloBtn:SetText((m == "solo" and READY or "") .. "Solo spielen")
	groupBtn:SetText((m == "group" and READY or "") .. "Gruppe")
end

-- Fester Modus: nil = Automatik. apply() kuemmert sich selbst um die Kampfsperre.
local function setMode(m)
	db().mode = m
	lastState = nil
	apply()
	refreshModeButtons()
end

---------------------------------------------------------------------------
-- Dungeon-Auswahl: nutzt Polestars eigene Dungeon-Wahl je Charakter (DungeonsSection), damit sie mit
-- Polestars Dungeon-Uebersicht uebereinstimmt.
---------------------------------------------------------------------------

local DROWS = 8
local dungeonFrame

local function makeDungeonFrame()
	if dungeonFrame then return dungeonFrame end
	local f = CreateFrame("Frame", "SarevocSoftGuiderDungeons", UIParent, "BasicFrameTemplateWithInset")
	f:SetSize(480, 80 + DROWS * 28)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	tinsert(UISpecialFrames, "SarevocSoftGuiderDungeons") -- Esc schliesst
	local title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	title:SetPoint("TOP", 0, -5)
	title:SetText("Dungeons für deine Stufe - hak an")
	f.rows = {}
	for i = 1, DROWS do
		local r = CreateFrame("Frame", nil, f)
		r:SetSize(450, 26)
		r:SetPoint("TOPLEFT", 14, -30 - (i - 1) * 28)
		r.check = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate")
		r.check:SetSize(26, 26)
		r.check:SetPoint("LEFT")
		r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		r.text:SetPoint("LEFT", r.check, "RIGHT", 4, 0)
		r.text:SetWidth(410)
		r.text:SetJustifyH("LEFT")
		f.rows[i] = r
	end
	f.empty = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	f.empty:SetPoint("CENTER", 0, 10)
	f.empty:SetText("Kein Dungeon für deine Stufe.")
	f.hand = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	f.hand:SetSize(100, 22)
	f.hand:SetPoint("BOTTOMRIGHT", -10, 10)
	f.hand:SetText("Abgeben")
	f.pick = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	f.pick:SetSize(140, 22)
	f.pick:SetPoint("RIGHT", f.hand, "LEFT", -4, 0)
	f.pick:SetText("Quests einsammeln")
	f.note = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.note:SetPoint("BOTTOMLEFT", 12, 14)
	f.note:SetText("Die Auswahl gilt auch in Polestars Dungeon-Übersicht.")
	dungeonFrame = f
	return f
end

local function openDungeons()
	local ns = Polestar
	local Dg = ns and ns.Dungeons
	local DS = ns and ns.UI and ns.UI.DungeonsSection
	if not (Dg and Dg.Load and Dg.List and DS and DS.Pick and DS.Picked and DS.Choice and DS.PickUpAll and DS.HandInAll) then
		print(TAG .. "Polestars Dungeon-Teil fehlt.")
		return
	end
	local ok, why = Dg.Load()
	if not ok then
		if why == "off" then
			print(TAG .. "Dungeons sind in Polestar ausgeschaltet.")
		else
			print(TAG .. "Dungeons gerade nicht ladbar (" .. tostring(why) .. ").")
		end
		return
	end
	local p = ns.Lookup.PlayerInfo()
	local lvl, side = p.level, p.code
	local list, bestOf = {}, {}
	for _, d in ipairs(Dg.List() or {}) do
		local q = d.quests or {}
		local keep = DS.Choice.has(d.key)
		if not keep and d.kind ~= "raid" and d.minLevel
			and lvl >= (d.floor or d.minLevel) and lvl <= (d.maxLevel or d.minLevel)
			and not (Dg.EnemyCapital and Dg.EnemyCapital(d.key, side))
			and ((q[side] or 0) > 0 or ((q.A or 0) == 0 and (q.H or 0) == 0)) then
			keep = true
		end
		if keep then
			-- Eigene Tabelle: Polestars Dungeon-Eintraege bleiben unveraendert.
			bestOf[d.key] = (Dg.BestAt and Dg.BestAt(d.key)) or d.minLevel
			list[#list + 1] = d
		end
	end
	table.sort(list, function(a, b)
		local da, db2 = math.abs((bestOf[a.key] or lvl) - lvl), math.abs((bestOf[b.key] or lvl) - lvl)
		if da ~= db2 then return da < db2 end
		return tostring(a.name) < tostring(b.name)
	end)
	local f = makeDungeonFrame()
	local function updateButtons()
		local any = #DS.Picked() > 0
		f.pick:SetEnabled(any)
		f.hand:SetEnabled(any)
	end
	f.pick:SetScript("OnClick", function()
		local gid = DS.PickUpAll()
		if gid then f:Hide() end
	end)
	f.hand:SetScript("OnClick", function()
		local gid = DS.HandInAll()
		if gid then f:Hide() end
	end)
	for i, r in ipairs(f.rows) do
		local d = list[i]
		if d then
			local q = d.quests or {}
			local best = bestOf[d.key]
			r.text:SetText(d.name .. " - Stufe " .. d.minLevel .. "-" .. (d.maxLevel or d.minLevel) .. " - "
				.. (q[side] or 0) .. " Quests"
				.. ((best and best ~= d.minLevel) and (" - am besten ab " .. best) or ""))
			r.check:SetChecked(DS.Choice.has(d.key) and true or false)
			r.check:SetScript("OnClick", function(self)
				DS.Pick(d.key, self:GetChecked() and true or false)
				updateButtons()
			end)
			r:Show()
		else
			r:Hide()
		end
	end
	f.empty:SetShown(#list == 0)
	updateButtons()
	f:Show()
end

local function makeBar()
	local gf = _G.PolestarGuideFrame
	if bar or not gf then return bar ~= nil end
	bar = CreateFrame("Frame", "SarevocSoftGuiderBar", gf)
	bar:SetSize(294, 48)
	bar:SetPoint("TOPLEFT", gf, "BOTTOMLEFT", 0, -2)
	local n = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
	n:SetSize(130, 22)
	n:SetPoint("TOPLEFT", 164, -1)
	n:SetText("Nächstes Gebiet")
	n:SetScript("OnClick", nextZone)
	n:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Nächstes Gebiet")
		local who = groupSearch() and "mit Gruppe" or "allein"
		GameTooltip:AddLine("Zeigt die Gebiete, die für diesen Charakter " .. who .. " am besten passen. Hak eines an, dann geht es dort weiter.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	n:SetScript("OnLeave", GameTooltip_Hide)
	local b = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
	b:SetSize(160, 22)
	b:SetPoint("TOPLEFT", 0, -1)
	b:SetText("Gebiet prüfen")
	b:SetScript("OnClick", checkZone)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if bar.playing then
			GameTooltip:AddLine("Gebiet wird gespielt: " .. zoneName(bar.playing))
			GameTooltip:AddLine("Polestar führt dich dort zu den Questgebern. Ein Klick prüft das Gebiet noch einmal.", 1, 1, 1, true)
		else
			GameTooltip:AddLine("Gebiet prüfen")
			local who = groupSearch() and "die ihr als Gruppe schafft" or "die du allein schaffst"
			GameTooltip:AddLine("Sucht hier Quests, " .. who .. ", und führt dich zu den Questgebern.", 1, 1, 1, true)
		end
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	-- Gruener Haken, solange ein Gebiet gefuehrt wird; einmal je Sekunde nachsehen, nur bei sichtbarem Fenster.
	local wait = 0
	bar:SetScript("OnUpdate", function(_, elapsed)
		wait = wait + elapsed
		if wait < 1 then return end
		wait = 0
		local m = playedZone()
		if m == bar.playing then return end
		bar.playing = m
		b:SetText(m and (READY .. "Gebiet wird gespielt") or "Gebiet prüfen")
	end)
	-- Zweite Reihe: fester Modus und Dungeon-Auswahl.
	local function modeButton(label, width, x)
		local btn = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
		btn:SetSize(width, 22)
		btn:SetPoint("TOPLEFT", x, -25)
		btn:SetText(label)
		btn:SetScript("OnLeave", GameTooltip_Hide)
		return btn
	end
	local function modeLines(own, other, otherText)
		local m = SarevocSoftGuiderCharDB and SarevocSoftGuiderCharDB.mode
		if m == own then
			GameTooltip:AddLine("Noch ein Klick schaltet zurück auf Automatik.", 1, 1, 1, true)
		else
			GameTooltip:AddLine("Jetzt: " .. (m == other and otherText or "Automatik nach Gruppe"), 1, 1, 1, true)
		end
	end
	soloBtn = modeButton("Solo spielen", 100, 0)
	soloBtn:SetScript("OnClick", function()
		if db().mode == "solo" then setMode(nil) else setMode("solo") end
	end)
	soloBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Solo spielen")
		GameTooltip:AddLine("Fest auf Solo: Polestar-Profil für allein, die Gebietssuche zählt nur Quests, die du allein schaffst - auch in einer Gruppe.", 1, 1, 1, true)
		modeLines("solo", "group", "fest Gruppe")
		GameTooltip:Show()
	end)
	groupBtn = modeButton("Gruppe", 90, 102)
	groupBtn:SetScript("OnClick", function()
		if db().mode == "group" then setMode(nil) else setMode("group") end
	end)
	groupBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Gruppe")
		GameTooltip:AddLine("Fest auf Gruppe: Profil Gilde oder Gruppe je nach Mitspielern, Gruppenquests zählen bei der Gebietssuche mit (Dungeonquests nicht).", 1, 1, 1, true)
		modeLines("group", "solo", "fest Solo")
		GameTooltip:Show()
	end)
	local dg = modeButton("Dungeon", 100, 194)
	dg:SetScript("OnClick", openDungeons)
	dg:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Dungeon")
		GameTooltip:AddLine("Dungeons für deine Stufe zum Anhaken. Polestar führt zu ihren Questgebern und zum Eingang, nach dem Lauf zum Abgeben.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	refreshModeButtons()
	return true
end

-- Das Fenster entsteht erst, wenn Polestar es braucht: bis dahin alle 2 Sekunden nachsehen.
local function waitForWindow()
	if makeBar() then C_Timer.After(3, tidyAtLogin) else C_Timer.After(2, waitForWindow) end
end

---------------------------------------------------------------------------
-- Questie-Fokus: Fokussiert der Spieler im Questie-Tracker eine Quest, oeffnet Polestar einen Reiter fuer genau
-- diese Quest und fuehrt hin (fertige Quest: zum Abgeben). Nach dem Abgeben oder Entfokussieren wird der
-- Reiter geschlossen und der vorige Guide wieder gewaehlt.
---------------------------------------------------------------------------

local focus = {}

local function tabIndexOf(gid)
	local E = Polestar.Engine
	for i, t in ipairs(E.GetTabs()) do
		if t.guideId == gid then return i end
	end
	return nil
end

local function endFocus()
	local E = Polestar and Polestar.Engine
	if not (focus.gid and E and E.GetTabs) then focus.gid, focus.quest, focus.back = nil, nil, nil; return end
	local i = focus.own and tabIndexOf(focus.gid)
	if i then E.CloseTab(i, true) end
	local b = focus.back and tabIndexOf(focus.back)
	if b then E.SelectTab(b) end
	focus.gid, focus.quest, focus.back = nil, nil, nil
end

local function focusQuest(questId)
	local ns = Polestar
	if type(questId) ~= "number" or not (ns and ns.Lookup and ns.Lookup.Guide and ns.Engine and ns.Engine.GetTabs) then return end
	if questId == focus.quest then return end
	local tabs, active = ns.Engine.GetTabs()
	local cur = tabs[active] and tabs[active].guideId
	if cur and cur ~= focus.gid then focus.back = cur end
	if focus.gid then
		local i = focus.own and tabIndexOf(focus.gid)
		if i then ns.Engine.CloseTab(i, true) end
		focus.gid, focus.quest = nil, nil
	end
	-- Ein Reiter, der schon offen war, bleibt nach dem Fokus offen.
	local had = {}
	for _, t in ipairs(ns.Engine.GetTabs()) do had[t.guideId] = true end
	local gid, err = ns.Lookup.Guide("quest", questId)
	if gid then
		focus.gid, focus.quest, focus.own = gid, questId, not had[gid]
	elseif err == "tabs" then
		print(TAG .. "Alle sechs Polestar-Reiter sind belegt - schließ einen, dann führt Polestar zur Questie-Quest.")
	else
		print(TAG .. "Zu dieser Quest kann Polestar nicht führen (" .. tostring(err) .. ").")
	end
end

local function hookQuestie()
	if not (QuestieLoader and QuestieLoader.ImportModule) then return end
	local ok, TU = pcall(QuestieLoader.ImportModule, QuestieLoader, "TrackerUtils")
	if not (ok and type(TU) == "table" and TU.FocusQuest and TU.UnFocus) then return end
	hooksecurefunc(TU, "FocusQuest", function(_, questId)
		-- Nur wenn Questie den Fokus wirklich gesetzt hat.
		local db = Questie and Questie.db and Questie.db.char
		if db and db.TrackerFocus ~= nil and tonumber(db.TrackerFocus) ~= questId then return end
		focusQuest(questId)
	end)
	hooksecurefunc(TU, "UnFocus", endFocus)
end

local setup = CreateFrame("Frame")
setup:RegisterEvent("ADDON_LOADED")
setup:RegisterEvent("PLAYER_LOGIN")
setup:RegisterEvent("QUEST_TURNED_IN")
setup:SetScript("OnEvent", function(_, event, name)
	if event == "ADDON_LOADED" and name == "SarevocSoftGuider" then
		if Polestar and Polestar.Lookup and Polestar.Lookup.RegisterPlanner then
			Polestar.Lookup.RegisterPlanner("sgzone", zoneGuide)
		end
	elseif event == "PLAYER_LOGIN" then
		if originalActive() then
			print(TAG .. "JuPolestar ist aktiv, der SoftGuider bleibt aus.")
			frame:UnregisterAllEvents()
			setup:UnregisterAllEvents()
			return
		end
		C_Timer.After(2, waitForWindow)
		hookQuestie()
	elseif event == "QUEST_TURNED_IN" and focus.quest and name == focus.quest then
		C_Timer.After(1, endFocus)
	end
end)

SLASH_SOFTGUIDER1 = "/softguider"
SlashCmdList.SOFTGUIDER = function(msg)
	if originalActive() then
		print(TAG .. "JuPolestar ist aktiv, der SoftGuider bleibt aus.")
		return
	end
	msg = (msg or ""):lower():match("^%s*(.-)%s*$")
	if msg == "gebiet" then checkZone(); return end
	if msg == "gebiete" then nextZone(); return end
	if msg == "leeren" then
		local d = db()
		d.dropped, d.repeatDone = {}, {}
		print(TAG .. "gemerkte abgebrochene und wiederholbare Quests vergessen.")
		return
	end
	local d, n, r = db(), 0, 0
	for _ in pairs(d.dropped) do n = n + 1 end
	for _ in pairs(d.repeatDone) do r = r + 1 end
	local P = Polestar and Polestar.Profiles
	print(TAG .. LABEL[currentState()] .. ", Profil " .. ((P and P.Active and P.Active()) or "?") .. ", " .. n
		.. " abgebrochene und " .. r .. " erledigte wiederholbare Quests gemerkt.")
end
