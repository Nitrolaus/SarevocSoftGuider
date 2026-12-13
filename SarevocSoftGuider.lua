-- Sarevoc's PoleStar SoftGuider - sanfte Fuehrung fuer Polestar.
-- 1. Schaltet das Polestar-Profil nach Lage: allein -> "Default", Gruppe mit Gildenmitglied -> "Gilde",
--    Gruppe ohne Gildenmitglied -> "Gruppe". Optional fest waehlbar (Solo oder Gruppe). Im Kampf wird erst danach umgeschaltet.
-- 2. Merkt sich je Charakter abgebrochene Quests (SarevocSoftGuiderCharDB.dropped) und abgegebene wiederholbare Quests
--    (SarevocSoftGuiderCharDB.repeatDone) und schlaegt sie nicht wieder vor, ebenso nicht bei "Gebiet pruefen".
--    Nimmt man eine solche Quest selbst wieder an, ist sie vergessen.
-- 3. Knopfleiste unter dem Polestar-Fenster: "Gebiet prüfen", "Nächstes Gebiet", "Solo spielen", "Gruppe", "Dungeon".
-- 4. Questie-Fokus fuehrt Polestar zu genau dieser Quest; einmalig aufgeraeumte Polestar-Ansicht je Profil.
-- 5. Gruppenspiel: Stufenband der Gruppe, der Gruppenleiter gibt das Gebiet vor (Addon-Nachricht), beim Gebietswechsel schliessen die anderen Reiter.
-- 6. Einstellungsseite in Interface - AddOns - Sarevoc's PoleStar SoftGuider: je Spalte Solo, Gruppe, Gildengruppe, dazu Allgemeines.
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

-- Einstellungen: im Konto-Speicher unter SarevocSoftGuiderDB.settings. Je Spalte (solo, group, guild) eigene Werte;
-- fehlende Schluessel fuellt S() aus DEFAULTS auf, auch bei bestehenden Nutzern. "-" der Seite = Schluessel fehlt.
local DEFAULTS = {
	modes = {
		solo = { soloQuests = true, groupQuests = false, dungeonQuests = false, above = 3, suggestBetter = true,
			worn = 75, minHere = 5, otherCont = true, autoCheck = false,
			profile = "Default", psGroup = "skip", psLost = "skip" },
		group = { soloQuests = true, groupQuests = true, dungeonQuests = false, memberFirst = true, bandAll = true,
			above = 4, suggestBetter = true, worn = 75, minHere = 5, otherCont = true, autoCheck = false,
			leadSend = true, leadAsk = true, leadAuto = false, psWait = true,
			profile = "Gruppe", psGroup = "ask", psLost = "skip" },
		guild = { soloQuests = true, groupQuests = true, dungeonQuests = false, memberFirst = true, bandAll = true,
			above = 4, suggestBetter = true, worn = 75, minHere = 5, otherCont = true, autoCheck = false,
			leadSend = true, leadAsk = true, leadAuto = false, psWait = true,
			profile = "Gilde", psGroup = "do", psLost = "skip" },
	},
	closeTabs = true, keepRoute = false, tidyLogin = true, rememberDropped = true, rememberRepeat = true,
	questieFocus = true, showBar = true, chat = "important",
}

local function acct()
	SarevocSoftGuiderDB = type(SarevocSoftGuiderDB) == "table" and SarevocSoftGuiderDB or {}
	return SarevocSoftGuiderDB
end

local function copyOf(t)
	if type(t) ~= "table" then return t end
	local out = {}
	for k, v in pairs(t) do out[k] = copyOf(v) end
	return out
end

local function fill(dst, src)
	for k, v in pairs(src) do
		if type(v) == "table" then
			if type(dst[k]) ~= "table" then dst[k] = {} end
			fill(dst[k], v)
		elseif dst[k] == nil then
			dst[k] = v
		end
	end
end

local filled -- die Einstellungstabelle, die schon aufgefuellt wurde (spart Arbeit bei vielen Aufrufen)
local function S()
	local acc = acct()
	local s = acc.settings
	if type(s) == "table" and s == filled then return s end
	if type(s) ~= "table" then s = {}; acc.settings = s end
	fill(s, DEFAULTS)
	filled = s
	return s
end

-- Chatmeldungen nach Stufe: "error" immer, "important" bei Wichtige und Alle, "all" nur bei Alle.
local function say(level, msg)
	local c = S().chat
	if level == "error" or c == "all" or (c == "important" and level == "important") then
		print(TAG .. msg)
	end
end

local frame = CreateFrame("Frame")
local lastState, pending, queued
local turnedIn = {}
local PREFIX = "SoftGuider"
local lastSentMap, lastCount, lastResend = nil, 0, -1000
local handleAddon, handleRoster, autoCheckZone -- unten gesetzt, sobald openZone steht
local settingsCategory -- die Einstellungsseite; setzt registerSettings, der Zahnrad-Knopf oeffnet sie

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

-- Die Einstellungen der Spalte, die gerade gilt.
local function col()
	return S().modes[currentState()]
end

-- Polestar-Ansicht wie beim Autor (transparent, Nacht, Sterne, aufgeraeumt), einmal je Profil gesetzt,
-- danach in Polestars Einstellungen frei umstellbar. Neue Fassung: LOOK_VERSION erhoehen.
local LOOK_VERSION = 4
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
-- Stand 2 (12.12.2026): Polestars Dungeon-Fenster ("Quests hier") ohne Hintergrund und Rand, Schrift mit Umriss.
local LOOK_2 = { ["trackers.dungeon.style"] = "transparent" }
-- Stand 3 (12.12.2026): Polestar laedt beim Einloggen keinen Guide mehr, wenn kein Reiter uebrig ist
-- (sonst oeffnet es den ersten Guide des Volkes, z. B. Dun Morogh). Die Reiter macht das Addon.
local LOOK_3 = { ["behavior.autoSelectGuide"] = false }
-- Stand 4 (13.12.2026): Polestars Entfernungen in m und km (Pfeil, Fenster, Spur).
local LOOK_4 = { ["nav.distanceUnit"] = "metres" }

local function applyLook()
	local ns, P = Polestar, Polestar and Polestar.Profiles
	if not (ns and ns.Set and ns.Get and P and P.Active and type(SarevocSoftGuiderDB) == "table") then return end
	local name = P.Active() or "?"
	local acc = SarevocSoftGuiderDB
	acc.look = type(acc.look) == "table" and acc.look or {}
	local have = acc.look[name] or 0
	if have < LOOK_VERSION then
		for _, stand in ipairs({ { 1, LOOK }, { 2, LOOK_2 }, { 3, LOOK_3 }, { 4, LOOK_4 } }) do
			if have < stand[1] then
				for k, v in pairs(stand[2]) do
					if ns.Get(k) ~= v then ns.Set(k, v) end
				end
			end
		end
		acc.look[name] = LOOK_VERSION
	end
end

-- Polestars eigene Einstellungen je Spalte (psGroup, psLost, psWait): einmal je Profil gesetzt, solange es aktiv ist;
-- die Einstellungsseite loescht das Merkzeichen, wenn ein Wert geaendert wird. Neue Fassung: SETUP_VERSION erhoehen.
local SETUP_VERSION = 2

local function applySetup()
	local ns, P = Polestar, Polestar and Polestar.Profiles
	if not (ns and ns.Set and ns.Get and P and P.Active) then return end
	local state, c, name = currentState(), col(), P.Active()
	if not name or name ~= (c.profile or PROFILE[state]) then return end
	local acc = acct()
	acc.setup = type(acc.setup) == "table" and acc.setup or {}
	if (tonumber(acc.setup[name]) or 0) >= SETUP_VERSION then return end
	local want = { ["behavior.groupQuests"] = c.psGroup, ["behavior.lostQuests"] = c.psLost }
	if state ~= "solo" and c.psWait ~= nil then want["party.waitForGroup"] = c.psWait and true or false end
	for k, v in pairs(want) do
		if ns.Get(k) ~= v then pcall(ns.Set, k, v) end
	end
	acc.setup[name] = SETUP_VERSION
end

local function apply()
	queued = false
	if originalActive() then return end -- die private Fassung schaltet selbst
	local P = Polestar and Polestar.Profiles
	if not (P and P.Switch and P.Active and P.Exists) then return end
	if InCombatLockdown() then pending = true; return end
	pending = false
	local state = currentState()
	local name = col().profile or PROFILE[state]
	if not P.Exists(name) then
		local created, why = false, nil
		if P.New then
			local ok, reason = P.New(name, "Default")
			if ok then
				created = true
				say("important", "Polestar-Profil \"" .. name .. "\" angelegt (Kopie von Default).")
			else
				why = reason
			end
		end
		if not created then
			if state ~= lastState then
				say("error", LABEL[state] .. " - Profil \"" .. name .. "\" fehlt, nichts umgeschaltet."
					.. (why and (" (" .. tostring(why) .. ")") or ""))
			end
			lastState = state
			applyLook()
			return
		end
	end
	if P.Active() ~= name then P.Switch(name) end
	applyLook()
	applySetup()
	if state ~= lastState then
		local fixed = (SarevocSoftGuiderCharDB and SarevocSoftGuiderCharDB.mode) and " (fest gewählt)" or ""
		say("all", LABEL[state] .. fixed)
		lastState = state
	end
end

-- Mehrere Ereignisse kurz hintereinander werden zu einem Umschalten zusammengefasst.
local function schedule(delay)
	if queued then return end
	queued = true
	C_Timer.After(delay or 1, apply)
end

-- Gruppenlage fuer die Texte: alles ausser Solo (Automatik in einer Gruppe oder fest "Gruppe").
local function grouped()
	return currentState() ~= "solo"
end

-- Die Einheiten der anderen Gruppenmitglieder (party1..n oder raid1..n).
local function memberUnits()
	local list = {}
	if not IsInGroup() then return list end
	local raid = IsInRaid()
	local n = raid and GetNumGroupMembers() or GetNumSubgroupMembers()
	for i = 1, n do list[#list + 1] = (raid and "raid" or "party") .. i end
	return list
end

-- Stufenband: niedrigste und hoechste Stufe von Spieler und (verbundenen) Gruppenmitgliedern, wenn bandAll der Spalte gilt.
local function levelBand(p)
	local lo, hi = p.level, p.level
	if col().bandAll and IsInGroup() then
		for _, u in ipairs(memberUnits()) do
			if UnitExists(u) and UnitIsConnected(u) and not UnitIsUnit(u, "player") then
				local l = UnitLevel(u)
				if l and l > 0 then
					lo = math.min(lo, l)
					hi = math.max(hi, l)
				end
			end
		end
	end
	return lo, hi
end

local function db()
	SarevocSoftGuiderCharDB = type(SarevocSoftGuiderCharDB) == "table" and SarevocSoftGuiderCharDB or {}
	local d = SarevocSoftGuiderCharDB
	d.dropped = type(d.dropped) == "table" and d.dropped or {}
	d.repeatDone = type(d.repeatDone) == "table" and d.repeatDone or {}
	d.zoneDone = type(d.zoneDone) == "table" and d.zoneDone or {}
	return d
end

-- Gebiet an die Gruppe senden (Protokoll "1Z|<Gebiets-ID>"). Nur der Gruppenleiter, nur bei neuem Gebiet.
local function broadcast(map)
	if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return end
	pcall(C_ChatInfo.SendAddonMessage, PREFIX, "1Z|" .. map, IsInRaid() and "RAID" or "PARTY")
end

local function sendZone(map)
	if col().leadSend and IsInGroup() and UnitIsGroupLeader("player") and map ~= lastSentMap then
		broadcast(map)
		lastSentMap = map
	end
end

-- Fuer "Gebiet prüfen" und "Nächstes Gebiet": diese Quest nicht vorschlagen.
local function hidden(id)
	local d, s = SarevocSoftGuiderCharDB, S()
	return d and ((s.rememberDropped and d.dropped and d.dropped[id]) or (s.rememberRepeat and d.repeatDone and d.repeatDone[id])) and true or false
end

local function isRepeatable(q)
	local C = Polestar and Polestar.Codex
	local r = C and C.Quest and C.Quest(q)
	return type(r) == "table" and r.repeatable and true or false
end

local function isCompleted(q)
	return C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(q) or false
end

frame:SetScript("OnEvent", function(_, event, a, b, c, d)
	if event == "ADDON_LOADED" then
		if a == "SarevocSoftGuider" then
			if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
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
	elseif event == "CHAT_MSG_ADDON" then
		if handleAddon then handleAddon(a, b, c, d) end
	elseif event == "GROUP_ROSTER_UPDATE" then
		if handleRoster then handleRoster() end
		schedule(1)
	elseif event == "ZONE_CHANGED_NEW_AREA" then
		if autoCheckZone and col().autoCheck then C_Timer.After(2, autoCheckZone) end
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
	"GUILD_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "CHAT_MSG_ADDON",
	"ZONE_CHANGED_NEW_AREA" }) do
	frame:RegisterEvent(e)
end

---------------------------------------------------------------------------
-- Gebiet pruefen: Quests im aktuellen Gebiet, die der Spieler allein schafft, als eigener Polestar-Guide
-- (Planer "sgzone"). Je Questgeber ein Schritt mit Annehmen-Zielen; Polestar fuehrt mit Pfeil und
-- Sternen hin, angenommen wird selbst. Nicht dabei: graue Quests, mehr als 3 Stufen
-- ueber dem Spieler, Gruppen-, Elite-, Dungeon- und Raidquests, abgebrochene Quests und Buchquests der
-- Sammelstellen, solange das Buch nicht in der Tasche liegt. Schon angenommene Quests dieses Gebiets stehen
-- als eigener Schritt darin (Ziele, dann Abgabe) und zaehlen bei der Gebietswahl mit.
---------------------------------------------------------------------------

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

-- Sammelstellen: Bibliothekare und Magierlehrer nehmen Buecher an, die in der Welt liegen. Ihre Buchquests
-- (Mindeststufe 1, einziges Ziel: das Buch) bieten sie erst an, wenn das Buch in den Taschen liegt; vorher
-- gehoeren sie nicht in den Gebiet-Reiter.
local COLLECTORS = { [211022] = true, [211033] = true, [5497] = true, [7825] = true }

-- Das Buch einer Buchquest (Item-ID) oder nil, wenn es keine ist.
local function bookItem(q)
	if q.minLevel ~= 1 or #(q.objectives or {}) ~= 1 then return nil end
	local o = q.objectives[1]
	if o.type ~= "item" or not o.id or (o.count or 1) ~= 1 then return nil end
	for _, id in ipairs(q.start and q.start.npc or {}) do
		if COLLECTORS[id] then return o.id end
	end
	return nil
end

local function waitsForBook(q, K)
	local item = bookItem(q)
	return item ~= nil and ((K.GetItemCount and K.GetItemCount(item)) or 0) < 1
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

-- Quest-Klasse nach den Einstellungen der Spalte: Raid nie; Dungeon, Gruppe (Elite) und Solo je nach Haken.
local function allowedClass(q, C, D, code, c)
	if q.kind == "raid" then return false end
	if inDungeon(q, D) then return c.dungeonQuests and true or false end
	if takesGroup(q, C, D, code) then return c.groupQuests and true or false end
	return c.soloQuests and true or false
end

-- Hat einer der verbundenen Mitspieler diese Quest schon im Questlog?
local function memberOnQuest(units, questId)
	local fn = C_QuestLog and C_QuestLog.IsUnitOnQuest
	if not fn then return false end
	for _, u in ipairs(units) do
		if UnitExists(u) and UnitIsConnected(u) and not UnitIsUnit(u, "player") then
			local ok, on = pcall(fn, u, questId)
			if ok and on == true then return true end
		end
	end
	return false
end

-- Haengt die Questgeber aus `list` jeweils nach dem naechsten vom Standpunkt aus an `route` (hoechstens MAX_STOPS).
local function takeNearest(list, route, cx, cy)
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
	return cx, cy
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

-- Der erste Questgeber irgendwo (fuer Quests, die das Questlog unter einem Gebiet fuehrt, deren Geber aber
-- in einem anderen steht, z. B. Alterac-Quests aus Southshore) oder nil.
local function giverAnywhere(q, C, Lk, p)
	for _, id in ipairs(q.start and q.start.npc or {}) do
		local npc = C.Npc(id)
		if npc and npc.spawns and Lk.SideOK(npc.faction, p) then
			for _, s in ipairs(npc.spawns) do
				if s.map and s.x and s.y then
					return { npc = id, name = npc.name, map = s.map, x = s.x, y = s.y, f = s.f == "e" and "e" or nil }
				end
			end
		end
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

-- Das Gebiet einer Quest: wo das Questlog sie fuehrt, sonst wo ihr Questgeber steht.
local function questMap(q, C, Lk, p)
	return q.logZone or firstSpawnMap(q, C, Lk, p)
end

---------------------------------------------------------------------------
-- Quests im Questlog: Sie zaehlen fuer ihr Gebiet mit und stehen im Gebiet-Reiter als Polestars eigener
-- Questschritt (Lookup.QuestStep: die Ziele mit Fundorten, dann die Abgabe).
---------------------------------------------------------------------------

-- Im Questlog und nicht gescheitert.
local function inLog(id, K)
	return K.IsOnQuest(id) and not (K.IsQuestFailed and K.IsQuestFailed(id))
end

-- Wohin der Schritt einer Quest im Log als Naechstes fuehrt, fuer die Reihenfolge im Reiter: das erste offene
-- Ziel mit Ort in `map`, bei fertiger Quest (oder ohne offenes Ziel hier) die Abgabe, wenn sie in `map` liegt.
-- nil, wenn nichts davon in `map` liegt.
local function logAnchor(step, id, map, K)
	local ready = K.IsQuestReadyForTurnIn and K.IsQuestReadyForTurnIn(id)
	local lines = (not ready) and K.GetQuestObjectives and K.GetQuestObjectives(id) or nil
	local turnin
	for _, g in ipairs(step.goals or {}) do
		local here = g.map == map and g.x and g.y
		if g.t == "turnin" then
			if here then turnin = g end
		elseif not ready and g.oi and here then
			local l = lines and lines[g.oi]
			if not (l and l.finished) then return g.x, g.y end
		end
	end
	if turnin then return turnin.x, turnin.y end
	return nil
end

-- Die Quests im Log, die zu `map` gehoeren und zur Spielweise passen, als Eintraege fuer den Weg:
-- { log = true, step, map, x, y, quests = {} }. Ohne Ort in `map` bleibt x nil (kommt ans Ende).
local function logEntries(map, C, Lk, K, p, c, from)
	local out = {}
	if not (K.GetLogQuests and Lk.QuestStep) then return out end
	for _, id in ipairs(K.GetLogQuests()) do
		local q = C.Quest(id)
		if type(q) == "table" and inLog(id, K) and questMap(q, C, Lk, p) == map
			and allowedClass(q, C, Polestar.Dungeons, p.code, c) then
			local ok, step = pcall(Lk.QuestStep, q, from)
			if ok and type(step) == "table" and type(step.goals) == "table" then
				local x, y = logAnchor(step, id, map, K)
				step.note = "Schon im Questlog." .. (step.note and (" " .. step.note) or "")
				out[#out + 1] = { log = true, step = step, map = map, x = x, y = y, quests = {} }
			end
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Bibliotheksbuecher in der Naehe: Ein Waechter meldet ein offenes Buch einmal im Chat, sobald es naeher als
-- NEAR liegt; spielt man dieses Gebiet, kommt es oben in den Gebiet-Reiter. Der Gebiet-Reiter nimmt Buecher
-- nur auf, solange sie naeher als NEAR_KEEP liegen, sonst nie.
---------------------------------------------------------------------------

local NEAR, NEAR_KEEP = 300, 450 -- Yards
local DIRS = { "nördlich", "nordöstlich", "östlich", "südöstlich", "südlich", "südwestlich", "westlich", "nordwestlich" }

-- Fundorte aller Buecher nach Gebiet: [map] = { { quest, item, object, objName, map, x, y, f } ... }.
-- Einmal gebaut beim ersten Bedarf (geht alle Quests durch).
local bookIdx
local function booksOn(map)
	if not bookIdx then
		local C = Polestar and Polestar.Codex
		if not (C and C.Each and C.Quest and C.Item) then return {} end
		if C.Load then C.Load() end
		bookIdx = {}
		local ids = {}
		C.Each("quest", function(id) ids[#ids + 1] = id end)
		for _, id in ipairs(ids) do
			local q = C.Quest(id)
			local item = type(q) == "table" and bookItem(q) or nil
			local it = item and C.Item(item)
			for _, src in ipairs(it and it.sources or {}) do
				local o = src.type == "object" and src.object and C.Object and C.Object(src.object) or nil
				for _, s in ipairs(o and o.spawns or {}) do
					if s.map and s.x and s.y then
						local l = bookIdx[s.map] or {}
						bookIdx[s.map] = l
						l[#l + 1] = { quest = id, item = item, object = src.object, objName = o.name, map = s.map,
							x = s.x, y = s.y, f = s.f == "e" and "e" or nil }
					end
				end
			end
		end
	end
	return bookIdx[map] or {}
end

-- Abstand vom Spieler zum Buch in Yards und die Richtung dorthin; nil, wenn das Spiel keine Lage nennt.
-- Weltkoordinaten: die erste zeigt nach Norden, die zweite nach Westen.
local function bookDistance(b, K)
	local c1, px, py = K.GetPlayerWorldPosition()
	local c2, bx, by = K.MapToWorld(b.map, b.x, b.y, b.f)
	if not (c1 and c2 and c1 == c2 and px and py and bx and by) then return nil end
	local north, east = bx - px, py - by
	local deg = math.deg(math.atan2(east, north)) % 360
	return math.sqrt(north * north + east * east), DIRS[math.floor((deg + 22.5) / 45) % 8 + 1]
end

-- Offenes Buch: nicht erledigt, nicht im Log, nicht abgebrochen, Buch nicht in der Tasche, Stufe und Questart
-- wie beim Gebiet-Reiter (grau zaehlt hier nicht: die Buecher zaehlen fuer die Belohnungen der Bibliothek).
local function bookOpen(id, q, C, Lk, K, p, c)
	if q.unseen or hidden(id) or K.IsOnQuest(id) or K.IsQuestCompleted(id) then return false end
	if Lk.QuestBlock(q, p) or not prereqsDone(q, K) then return false end
	local bandLo = levelBand(p)
	if not q.level or q.level > bandLo + c.above then return false end
	return allowedClass(q, C, Polestar.Dungeons, p.code, c) and waitsForBook(q, K)
end

local function zoneGuide(map)
	local ns = Polestar
	local C, Lk, K = ns and ns.Codex, ns and ns.Lookup, ns and ns.Compat
	if not (C and Lk and K and Lk.PlayerInfo and Lk.QuestBlock and Lk.SideOK) then return nil, "missing" end
	map = tonumber(map)
	if not map then return nil, "unknown" end
	local p = Lk.PlayerInfo()
	local bandLo, bandHi = levelBand(p)
	local QDB = ns.QuestDB
	local grey = QDB and QDB.GreyLevel and QDB.GreyLevel(bandHi) or 0
	local ids, givers, list = {}, {}, {}
	local c = col()
	local units = (c.memberFirst and IsInGroup()) and memberUnits() or nil
	C.Each("quest", function(id) ids[#ids + 1] = id end)
	for _, id in ipairs(ids) do
		local q = C.Quest(id)
		local fits = false
		if type(q) == "table" and q.level and not q.unseen and not hidden(id)
			and q.level > grey and q.level <= bandLo + c.above
			and not K.IsOnQuest(id) and not Lk.QuestBlock(q, p)
			and prereqsDone(q, K) and not waitsForBook(q, K) then
			fits = allowedClass(q, C, ns.Dungeons, p.code, c)
		end
		if fits then
			local g = giverIn(q, map, C, Lk, p)
			-- Das Questlog fuehrt die Quest hier, ihr Geber steht aber woanders: trotzdem aufnehmen, sonst zaehlt
			-- "Gebiet pruefen" sie und der Reiter bleibt leer.
			if not g and q.logZone == map then g = giverAnywhere(q, C, Lk, p) end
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
	-- Bibliotheksbuecher nur, wenn der Spieler gerade in diesem Gebiet nahe bei einem steht.
	local books = {}
	if K.GetUnitZone and K.GetUnitZone("player") == map and K.GetPlayerWorldPosition and K.MapToWorld then
		for _, b in ipairs(booksOn(map)) do
			local q = C.Quest(b.quest)
			if type(q) == "table" and bookOpen(b.quest, q, C, Lk, K, p, c) then
				local yd = bookDistance(b, K)
				if yd and yd <= NEAR_KEEP then
					local it = C.Item(b.item)
					books[#books + 1] = { book = b, name = it and it.name or q.title or "Buch",
						giver = giverAnywhere(q, C, Lk, p), map = b.map, x = b.x, y = b.y, quests = {} }
				end
			end
		end
	end
	-- Reihenfolge: vom Spieler aus jeweils zum naechsten Questgeber (Karte 0-100).
	-- Steht der Spieler in einem anderen Gebiet, beginnt der Weg beim Questgeber mit den meisten Quests.
	local cx, cy, from
	if K.GetUnitZone and K.GetUnitZone("player") == map then
		local _, px, py = K.GetPlayerMapPosition()
		cx, cy = px, py
		if px and py then from = { map = map, x = px, y = py } end
	end
	local logs = logEntries(map, C, Lk, K, p, c, from)
	if #list == 0 and #books == 0 and #logs == 0 then return nil, "noguide" end
	-- Geber in anderen Gebieten kommen zuerst (erst abholen), die mit den meisten Quests vorn; ihre
	-- Koordinaten gehoeren zu einer anderen Karte und zaehlen nicht beim Weg nach Naehe.
	-- Quests im Log reihen sich mit ihrem naechsten Ziel hier zwischen die Questgeber ein; liegt nichts davon
	-- in diesem Gebiet, kommen sie ans Ende.
	local away, inside, later = {}, {}, {}
	for _, e in ipairs(list) do
		if e.map == map then inside[#inside + 1] = e else away[#away + 1] = e end
	end
	for _, e in ipairs(logs) do
		if e.x then inside[#inside + 1] = e else later[#later + 1] = e end
	end
	table.sort(away, function(a, b) return #a.quests > #b.quests end)
	-- memberFirst: Questgeber mit Quests, die ein Mitspieler schon hat, kommen zuerst (unter sich nach Naehe).
	local prio, rest = {}, {}
	for _, e in ipairs(inside) do
		local mine = false
		if units then
			for _, q in ipairs(e.quests) do
				if memberOnQuest(units, q.id) then mine = true; break end
			end
		end
		if mine then prio[#prio + 1] = e else rest[#rest + 1] = e end
	end
	if not cx and #inside > 0 then
		local first = #prio > 0 and prio or rest
		table.sort(first, function(a, b) return #a.quests > #b.quests end)
		cx, cy = first[1].x, first[1].y
	end
	local route = {}
	for _, e in ipairs(books) do route[#route + 1] = e end -- liegt in der Naehe: zuerst
	for _, e in ipairs(away) do
		if #route < MAX_STOPS then route[#route + 1] = e end
	end
	if cx then
		cx, cy = takeNearest(prio, route, cx, cy)
		takeNearest(rest, route, cx, cy)
	end
	-- MAX_STOPS gilt nur fuer Questgeber: Quests im Log, die der Weg nicht mehr aufgenommen hat, kommen dazu.
	for _, l in ipairs({ prio, rest, later }) do
		for _, e in ipairs(l) do
			if e.log then route[#route + 1] = e end
		end
	end
	local steps = {}
	for _, e in ipairs(route) do
		local goals, levels = {}, {}
		if e.log then
			steps[#steps + 1] = e.step
		elseif e.book then
			local b = e.book
			local giver = e.giver and (" Abgeben bei " .. (e.giver.name or "?") .. " in "
				.. (K.MapName and K.MapName(e.giver.map) or "der Stadt") .. ".") or ""
			goals[1] = { t = "collect", item = b.item, itemName = e.name, count = 1, map = b.map, x = b.x, y = b.y,
				f = b.f, from = b.objName, fromKind = "object", fromId = b.object }
			steps[#steps + 1] = { title = "Buch: " .. e.name,
				note = "Bibliotheksbuch hier in der Nähe. Heb es auf." .. giver, goals = goals }
		else
			for _, q in ipairs(e.quests) do
				goals[#goals + 1] = { t = "accept", quest = q.id, title = q.title, npc = e.npc, npcName = e.name,
					map = e.map, x = e.x, y = e.y, f = e.f, minLevel = q.minLevel }
				levels[#levels + 1] = tostring(q.level)
			end
			local lead = grouped() and "Mit Gruppe machbar, Stufe " or "Allein machbar, Stufe "
			local where = e.map ~= map and ("Steht in " .. (K.MapName and K.MapName(e.map) or "einem anderen Gebiet") .. ". ") or ""
			steps[#steps + 1] = { title = e.name or "Questgeber",
				note = where .. lead .. table.concat(levels, ", ") .. ".",
				goals = goals }
		end
	end
	local name = K.MapName and K.MapName(map) or tostring(map)
	return { title = "Gebiet: " .. name, steps = steps }
end

-- Alle Gebiete des Kontinents im Vergleich: je Gebiet passende Allein-Quests (gruene halb) und erledigte.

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

local function survey()
	local ns = Polestar
	local C, Lk, K = ns.Codex, ns.Lookup, ns.Compat
	local p = Lk.PlayerInfo()
	local bandLo, bandHi = levelBand(p)
	local grey = ns.QuestDB and ns.QuestDB.GreyLevel and ns.QuestDB.GreyLevel(bandHi) or 0
	local zones = {}
	local c = col()
	C.Each("quest", function(id)
		local q = C.Quest(id)
		if type(q) ~= "table" or not q.level or q.unseen then return end
		-- Nur Quests, die ein Gebiet zum Leveln machen: keine Klassen-, Berufs-, Fest-, PvP- und wiederholbaren Quests.
		if q.kind and q.kind ~= "solo" and not GROUP_KINDS[q.kind] then return end
		local block = Lk.QuestBlock(q, p)
		-- Schon im Log (nicht gescheitert): zaehlt fuer sein Gebiet als offen, gleich welcher Stufe, und voll.
		local logged = inLog(id, K)
		local open = logged or (not block and not hidden(id) and q.level > grey and q.level <= bandLo + c.above
			and not K.IsOnQuest(id) and prereqsDone(q, K) and not waitsForBook(q, K))
		if not open and block ~= "done" then return end
		-- Das Gebiet, unter dem das Questlog die Quest fuehrt; sonst wo der Questgeber steht.
		local map = questMap(q, C, Lk, p)
		if not map then return end
		local z = zones[map]
		if not z then z = { map = map, n = 0, w = 0, g = 0, done = 0, log = 0 }; zones[map] = z end
		if not open then
			z.done = z.done + 1
		elseif not allowedClass(q, C, ns.Dungeons, p.code, c) then
			z.g = z.g + 1
		else
			z.n = z.n + 1
			z.w = z.w + ((logged or q.level >= bandHi - 2) and 1 or 0.5)
			if logged then z.log = z.log + 1 end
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
-- Polestar (keine Hauptstaedte), nicht unter der Stufe, mindestens minHere Quests, weniger als worn Prozent erledigt.
local function ranked(zones, here)
	local cont = continentOf(here)
	local bandLo, bandHi = levelBand(Polestar.Lookup.PlayerInfo())
	local withLevels = Polestar.Maps and Polestar.Maps.GetZoneLevels
	local cc = col()
	local list = {}
	for m, z in pairs(zones) do
		local lo, hi = levelsOf(m)
		-- Nie ein Gebiet unter der Stufe: hoechste Gebietsstufe mehr als 2 unter dem Charakter.
		if m ~= here and z.n >= cc.minHere and z.share < cc.worn / 100 and (lo or not withLevels) and not (hi and hi < bandHi - 2) then
			local c = continentOf(m)
			z.other = (cont and c and c ~= cont) and true or false
			if cc.otherCont or not z.other then
				local f = 1
				if lo and bandLo < lo - 2 then f = f * 0.5 end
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
	if not S().tidyLogin then return end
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
	if #closed > 0 then say("all", "doppelte Gebiet-Reiter geschlossen: " .. table.concat(closed, ", ") .. ".") end
end

local focus = {} -- Questie-Fokus (siehe unten), hier oben, weil openZone den Fokus-Reiter schont

-- Beim Gebietswechsel: alle Reiter ausser dem Gebiets-Reiter (und dem Questie-Fokus-Reiter) schliessen;
-- nicht leise, damit sie unter Polestars "Zuletzt geschlossen" wieder zu holen sind.
-- all = true (Dungeon-Fuehrung): auch Polestar-Routen und der Questie-Fokus-Reiter gehen zu.
local function closeOtherTabs(keepGid, all)
	if not S().closeTabs then return end
	local E = Polestar and Polestar.Engine
	if not (keepGid and E and E.GetTabs and E.CloseTab and E.SelectTab) then return end
	local tabs = E.GetTabs()
	local found = false
	for _, t in ipairs(tabs) do if t.guideId == keepGid then found = true end end
	if not found then return end
	local n = 0
	local keepRoute = S().keepRoute and not all
	for i = #tabs, 1, -1 do
		local gid = tabs[i].guideId
		local route = keepRoute and type(gid) == "string" and gid:sub(1, 7) ~= "lookup/"
		if gid ~= keepGid and not (not all and focus.gid and gid == focus.gid) and not route then
			E.CloseTab(i, false)
			n = n + 1
		end
	end
	if n == 0 then return end
	for i, t in ipairs(E.GetTabs()) do
		if t.guideId == keepGid then E.SelectTab(i); break end
	end
	say("all", n .. " andere Reiter geschlossen (Polestar: Zuletzt geschlossen).")
end

-- Dungeon-Modus: gilt, solange ein Dungeon angehakt ist und nichts anderes gewaehlt wurde.
-- Der gruene Haken der Knopfleiste steht dann auf "Dungeon" und die anderen Reiter sind zu. Solo spielen, Gruppe
-- und jedes Gebiet beenden ihn; die Auswahl selbst bleibt (Polestars Abgeben nach dem Lauf braucht sie).
local DUNGEON_PLANNER = "sgdungeon"
local modeRefresh -- gesetzt, sobald die Modusknoepfe stehen (refreshModeButtons)

local function chosenDungeons()
	local DS = Polestar and Polestar.UI and Polestar.UI.DungeonsSection
	local ok, list = pcall(function() return DS.Choice.list() end)
	return (ok and type(list) == "table") and list or {}
end

local function dungeonOn()
	return (db().dungeon and #chosenDungeons() > 0) and true or false
end

local function setDungeonOn(on)
	db().dungeon = on and true or nil
	if modeRefresh then modeRefresh() end
end

-- Ein Dungeon ohne Quests zum Einsammeln: ein Reiter mit dem Weg zum Eingang (Planer, wie der des Gebiets).
local function dungeonGuide(key)
	local ns = Polestar
	local Dg = ns and ns.Dungeons
	if not (Dg and Dg.Load and Dg.Get and Dg.Load()) then return nil, "missing" end
	local d = Dg.Get(key)
	local e = d and d.entrance
	if not (e and e.map and e.x and e.y) then return nil, "unknown" end
	local enemy = Dg.EnemyEntrance and Dg.EnemyEntrance(key)
	return {
		title = "Dungeon: " .. d.name,
		steps = { {
			title = d.name,
			note = enemy or "Keine Quests zum Einsammeln. Polestar führt dich zum Eingang.",
			goals = { { t = "goto", text = d.name, map = e.map, x = e.x, y = e.y, f = e.f == "e" and "e" or nil, entrance = true, run = key } },
		} },
	}
end

local function noneMessage()
	if grouped() then
		return "Hier gibt es keine passenden Quests mehr, die ihr als Gruppe schafft."
	end
	return "Hier gibt es keine passenden Quests mehr, die du allein schaffst."
end

local function openZone(map)
	-- Ein Gebiet zu spielen beendet den Dungeon-Modus.
	if dungeonOn() then setDungeonOn(false) end
	-- Hat Polestar fuer dieses Gebiet schon eine Route offen, gilt die (die Route bleibt erhalten).
	local E = Polestar.Engine
	local r = E and E.GetTabs and routeTab(map)
	if r then
		local rt = E.GetTabs()[r]
		local keepGid = rt and rt.guideId
		E.SelectTab(r)
		tidyTabs(nil)
		db().playing = map
		say("all", zoneName(map) .. ": Polestar hat dafür schon eine Route offen, die gilt.")
		sendZone(map)
		closeOtherTabs(keepGid)
		return true
	end
	local ok, err = Polestar.Lookup.Guide("sgzone", map)
	if not ok and err == "tabs" and #tidyTabs(map) > 0 then
		ok, err = Polestar.Lookup.Guide("sgzone", map)
	end
	if ok then
		tidyTabs(map)
		db().playing = map
		sendZone(map)
		closeOtherTabs("lookup/sgzone/" .. map)
		return true
	end
	if err == "noguide" then
		say("important", noneMessage())
	elseif err == "tabs" then
		say("error", "Alle sechs Polestar-Reiter sind belegt - schließ einen und versuch es noch einmal.")
	else
		say("error", "Gebiet prüfen ging nicht (" .. tostring(err) .. ").")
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
			say("important", noneMessage())
		end
	end,
	timeout = 0, whileDead = true, hideOnEscape = true, noCancelOnEscape = true, preferredIndex = 3,
}

StaticPopupDialogs.SAREVOCSOFTGUIDER_LEAD = {
	text = "%s gibt das Gebiet vor: %s.\n\nMitmachen?",
	button1 = "Mitmachen",
	button2 = "Nein",
	OnAccept = function(_, data) if data then openZone(data.map) end end,
	timeout = 60, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

-- Der Gruppenleiter gibt ein Gebiet vor: fragen, ob man mitmacht.
handleAddon = function(prefix, text, _, sender)
	if prefix ~= PREFIX or type(text) ~= "string" then return end
	local map = tonumber(text:match("^1Z|(%d+)$"))
	if not map then return end
	local K = Polestar and Polestar.Compat
	if not (K and K.SenderIsUnit) then return end
	if K.SenderIsUnit(sender, "player") then return end
	local d = db()
	if d.mode == "solo" or map == d.playing then return end
	for _, u in ipairs(memberUnits()) do
		if K.SenderIsUnit(sender, u) then
			if not UnitIsGroupLeader(u) then return end
			local full, first
			if K.UnitFullName then full, first = K.UnitFullName(u) end
			local who = first or UnitName(u) or "?"
			local c = col()
			if c.leadAuto then
				if openZone(map) then
					say("important", who .. " gibt das Gebiet vor: " .. zoneName(map) .. " - übernommen.")
				end
			elseif c.leadAsk then
				StaticPopup_Show("SAREVOCSOFTGUIDER_LEAD", who, zoneName(map), { map = map })
			end
			return
		end
	end
end

-- Gruppenaenderung: ohne Gruppe alles zuruecksetzen; waechst die Gruppe, der Leiter schickt das Gebiet nach 3 s noch einmal.
handleRoster = function()
	if not IsInGroup() then
		lastSentMap, lastCount = nil, 0
		return
	end
	local n = GetNumGroupMembers()
	local grew = n > lastCount
	lastCount = n
	local map = db().playing
	if not (grew and map and UnitIsGroupLeader("player") and col().leadSend) then return end
	local now = GetTime()
	if now - lastResend < 10 then return end
	lastResend = now
	C_Timer.After(3, function()
		if IsInGroup() and UnitIsGroupLeader("player") then
			broadcast(map)
			lastSentMap = map
		end
	end)
end

local function checkZone()
	local ns = Polestar
	if not (ns and ns.Lookup and ns.Lookup.Guide and ns.Compat and ns.Codex) then say("error", "Polestar ist noch nicht bereit."); return end
	local map = ns.Compat.GetUnitZone and ns.Compat.GetUnitZone("player")
	if not map then say("error", "Gebiet nicht erkannt (in einer Instanz?)."); return end
	if ns.Codex.Load then ns.Codex.Load() end
	local zones = survey()
	local here = zones[map] or { n = 0, w = 0, share = 0 }
	local best
	for _, z in ipairs(ranked(zones, map)) do
		if not zoneHidden(z.map) then best = z; break end
	end
	local _, hiHere = levelsOf(map)
	local bandLo, bandHi = levelBand(ns.Lookup.PlayerInfo())
	local bandTxt = bandLo ~= bandHi and (" (Stufen " .. bandLo .. "-" .. bandHi .. ")") or ""
	local low = hiHere and hiHere < bandHi - 2
	local cc = col()
	local thin = here.n < cc.minHere or here.share >= cc.worn / 100 or zoneHidden(map) or low
	if thin and best and cc.suggestBetter then
		local K = ns.Compat
		local name = function(m) return K.MapName and K.MapName(m) or tostring(m) end
		local who = grouped() and ("deine Gruppe" .. bandTxt) or "dich allein"
		local text = ("%s: %d passende Quests für " .. who .. ", %d %% der Quests dort hast du schon erledigt.\n\n" ..
			"Besser passt %s: %d Quests, %d %% erledigt.\n\nDorthin führen?"):format(
			name(map), here.n, math.floor(here.share * 100 + 0.5), name(best.map), best.n, math.floor(best.share * 100 + 0.5))
		StaticPopup_Show("SAREVOCSOFTGUIDER_ZONE", text, nil, { best = best.map, here = map, hereN = here.n })
		return
	end
	-- Jeder Klick meldet das Ergebnis, auch wenn das Gebiet schon gespielt wird (sonst sieht man nicht,
	-- dass neu geprueft und der Reiter neu gebaut wurde).
	if here.n > 0 then
		local who = grouped() and ("eure Gruppe" .. bandTxt) or "dich allein"
		say("important", ("%s neu geprüft: %d passende Quests für %s, %d %% der Quests dort hast du schon erledigt."):format(
			zoneName(map), here.n, who, math.floor(here.share * 100 + 0.5)))
	end
	openZone(map)
end

-- Waechter fuer Bibliotheksbuecher: alle 4 s, nicht im Kampf, auf dem Flug oder tot. Jedes Buch einmal je Sitzung.
local announced = {}

local function offerBook(b, q, yd, dir)
	local ns = Polestar
	local C, Lk = ns.Codex, ns.Lookup
	local it = C.Item(b.item)
	local name = it and it.name or q.title or "Buch"
	local g = giverAnywhere(q, C, Lk, Lk.PlayerInfo())
	local inTab = false
	local E = ns.Engine
	local gid = "lookup/sgzone/" .. b.map
	if db().playing == b.map and E and E.GetTabs then
		for _, t in ipairs(E.GetTabs()) do
			if t.guideId == gid then inTab = true end
		end
	end
	if inTab then
		local okCall, ok = pcall(ns.Lookup.Guide, "sgzone", b.map)
		inTab = okCall and ok and true or false
	end
	local dist = ns.FormatDistance and ns.FormatDistance(yd) or (math.floor(yd * 0.9144 + 0.5) .. " m")
	say("important", ("Bibliotheksbuch in der Nähe: %s, etwa %s %s.%s%s"):format(name, dist, dir or "von hier",
		inTab and " Steht jetzt oben im Gebiet-Reiter." or "",
		g and (" Abgeben bei " .. (g.name or "?") .. " in " .. zoneName(g.map) .. ".") or ""))
end

local function watchBooks()
	local ns = Polestar
	local K, C, Lk = ns and ns.Compat, ns and ns.Codex, ns and ns.Lookup
	if not (K and C and Lk and C.Quest and K.GetUnitZone and K.GetPlayerWorldPosition and K.MapToWorld
		and Lk.PlayerInfo and Lk.QuestBlock) then return end
	if InCombatLockdown() or UnitOnTaxi("player") or UnitIsDeadOrGhost("player") then return end
	local map = K.GetUnitZone("player")
	if not map then return end
	local list = booksOn(map)
	if #list == 0 then return end
	local p, c
	for _, b in ipairs(list) do
		if not announced[b.quest] then
			local q = C.Quest(b.quest)
			p = p or Lk.PlayerInfo()
			c = c or col()
			if type(q) == "table" and bookOpen(b.quest, q, C, Lk, K, p, c) then
				local yd, dir = bookDistance(b, K)
				if yd and yd <= NEAR then
					announced[b.quest] = true
					offerBook(b, q, yd, dir)
				end
			end
		end
	end
end

local function startBookWatch()
	local reported = false
	C_Timer.NewTicker(4, function()
		local ok, err = pcall(watchBooks)
		if not ok and not reported then
			reported = true -- nur einmal melden, nicht alle 4 s
			say("error", "Bücherwächter: " .. tostring(err))
		end
	end)
end

-- Neues Gebiet selbst pruefen (autoCheck): meldet beim Betreten die Zahl der passenden Quests im Chat und aendert
-- keine Reiter. Nicht in Instanzen (keine Karte), je Gebiet hoechstens einmal in 60 s.
local lastAuto = {}
autoCheckZone = function()
	if not col().autoCheck then return end
	if IsInInstance and IsInInstance() then return end
	local ns = Polestar
	if not (ns and ns.Lookup and ns.Lookup.PlayerInfo and ns.Compat and ns.Codex) then return end
	local map = ns.Compat.GetUnitZone and ns.Compat.GetUnitZone("player")
	if not map then return end
	local now = GetTime()
	if lastAuto[map] and now - lastAuto[map] < 60 then return end
	lastAuto[map] = now
	if ns.Codex.Load then ns.Codex.Load() end
	local ok, zones = pcall(survey)
	if not (ok and type(zones) == "table") then return end
	local here = zones[map] or { n = 0 }
	local bandLo, bandHi = levelBand(ns.Lookup.PlayerInfo())
	local bandTxt = bandLo ~= bandHi and (" (Stufen " .. bandLo .. "-" .. bandHi .. ")") or ""
	local who = grouped() and ("eure Gruppe" .. bandTxt) or "dich allein"
	say("important", ("%s: %d passende Quests für %s (Gebiet prüfen öffnet die Route)."):format(zoneName(map), here.n, who))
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
			local grp = grouped()
			local txt = zoneName(z.map) .. (z.other and (" (" .. z.contName .. ")") or "") .. ": " .. z.n
				.. (grp and " Quests mit Gruppe" or " Quests allein")
			if (z.log or 0) > 0 then txt = txt .. " (" .. z.log .. " im Questlog)" end
			if z.g > 0 then txt = txt .. ", +" .. z.g .. (col().groupQuests and " Dungeon" or " Gruppe") end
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
	if not (ns and ns.Lookup and ns.Lookup.Guide and ns.Compat and ns.Codex) then say("error", "Polestar ist noch nicht bereit."); return end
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

-- Laeuft ein Gebiet, bleiben nur sein Reiter und der Questie-Fokus offen - auch nach Einloggen und Neuladen.
local function closeForPlayed()
	local m = playedZone()
	if not m then return end
	local gid
	for _, t in ipairs(Polestar.Engine.GetTabs()) do
		local z, own = zoneOfGuide(t.guideId)
		if z == m and (own or not gid) then gid = t.guideId end
	end
	closeOtherTabs(gid)
end

local bar, soloBtn, groupBtn, dgBtn

local function refreshModeButtons()
	if not (bar and soloBtn and groupBtn) then return end
	local m = SarevocSoftGuiderCharDB and SarevocSoftGuiderCharDB.mode
	local dg = dungeonOn()
	soloBtn:SetText((m == "solo" and not dg and READY or "") .. "Solo spielen")
	groupBtn:SetText((m == "group" and not dg and READY or "") .. "Gruppe")
	if dgBtn then dgBtn:SetText((dg and READY or "") .. "Dungeon") end
end

modeRefresh = refreshModeButtons

-- Knopfleiste nach S().showBar zeigen oder verbergen (ganz, samt Neu-laden-Knopf); Modusknoepfe auffrischen.
local function refreshBar()
	if bar then bar:SetShown(S().showBar and true or false) end
	refreshModeButtons()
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

local DROWS = 18 -- passende Dungeons, Zwischenzeile, Dungeons ueber der Stufe
-- Eigene Mindeststufen statt Polestars Wert (Polestars Daten bleiben unveraendert). Versunkener Tempel: Polestar
-- 50-60 (Untergrenze 52,2); hier ab 45, damit er frueher in der Liste steht.
local DUNGEON_MIN = { ["sunken-temple"] = 45 }
local function dungeonLow(d) return DUNGEON_MIN[d.key] or d.minLevel end
local function dungeonFloor(d) return DUNGEON_MIN[d.key] or d.floor or d.minLevel end
local dungeonFrame

local function makeDungeonFrame()
	if dungeonFrame then return dungeonFrame end
	local f = CreateFrame("Frame", "SarevocSoftGuiderDungeons", UIParent, "BasicFrameTemplateWithInset")
	f:SetSize(480, 100 + DROWS * 28)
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
	f.pick:SetText("Zum Dungeon")
	f.stop = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	f.stop:SetSize(120, 22)
	f.stop:SetPoint("BOTTOMLEFT", 10, 10)
	f.stop:SetText("Dungeon beenden")
	f.stop:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Dungeon beenden")
		GameTooltip:AddLine("Beendet nur den Dungeon-Modus: der grüne Haken springt zurück. Deine Auswahl bleibt, damit Abgeben nach dem Lauf noch weiß, welche Dungeons es sind.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	f.stop:SetScript("OnLeave", GameTooltip_Hide)
	f.note = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.note:SetPoint("BOTTOMLEFT", 12, 40)
	f.note:SetText("Die Auswahl gilt auch in Polestars Dungeon-Übersicht.")
	dungeonFrame = f
	return f
end

-- Zum Dungeon: Polestars Führung zu den Questgebern und zum Eingang. Hat keiner der gewählten Dungeons eine Quest
-- zum Einsammeln, bekommt der erste einen eigenen Reiter mit dem Weg zum Eingang. Danach sind alle anderen Reiter
-- zu und der grüne Haken steht auf "Dungeon". Gibt den Reiter zurueck, sonst nil.
local function goDungeon()
	local ns = Polestar
	local Dg = ns and ns.Dungeons
	local DS = ns and ns.UI and ns.UI.DungeonsSection
	if not (Dg and Dg.PickUpAll and DS and DS.Picked and ns.Lookup and ns.Lookup.Guide) then
		say("error", "Polestars Dungeon-Teil fehlt.")
		return nil
	end
	local keys = DS.Picked()
	if #keys == 0 then return nil end
	setDungeonOn(true)
	-- Sind alle sechs Reiter belegt, geht der letzte zu, damit Platz ist (unter Zuletzt geschlossen zu holen).
	local function open(fn)
		local gid, why = fn()
		if not gid and why == "tabs" and S().closeTabs then
			local E = ns.Engine
			if E and E.GetTabs and E.CloseTab then E.CloseTab(#E.GetTabs(), false) end
			gid, why = fn()
		end
		return gid, why
	end
	local gid, why = open(function() return Dg.PickUpAll(keys) end)
	if not gid and why == "nothing" then
		gid, why = open(function() return ns.Lookup.Guide(DUNGEON_PLANNER, keys[1]) end)
		if gid == true then gid = "lookup/" .. DUNGEON_PLANNER .. "/" .. keys[1] end
		if gid then
			local d = Dg.Get and Dg.Get(keys[1])
			say("important", (d and d.name or "Der Dungeon") .. ": keine Quests zum Einsammeln. Polestar führt dich zum Eingang.")
		end
	end
	if not gid then
		say("error", "Zum Dungeon ging nicht (" .. tostring(why) .. ").")
		return nil
	end
	if ns.Set then pcall(ns.Set, "ui.shown", true) end
	closeOtherTabs(gid, true)
	return gid
end

local function openDungeons()
	local ns = Polestar
	local Dg = ns and ns.Dungeons
	local DS = ns and ns.UI and ns.UI.DungeonsSection
	if not (Dg and Dg.Load and Dg.List and DS and DS.Pick and DS.Picked and DS.Choice and DS.PickUpAll and DS.HandInAll) then
		say("error", "Polestars Dungeon-Teil fehlt.")
		return
	end
	local ok, why = Dg.Load()
	if not ok then
		if why == "off" then
			say("error", "Dungeons sind in Polestar ausgeschaltet.")
		else
			say("error", "Dungeons gerade nicht ladbar (" .. tostring(why) .. ").")
		end
		return
	end
	local p = ns.Lookup.PlayerInfo()
	local lvl, side = p.level, p.code
	local list, higher, bestOf = {}, {}, {}
	for _, d in ipairs(Dg.List() or {}) do
		local usable = d.kind ~= "raid" and d.minLevel and not (Dg.EnemyCapital and Dg.EnemyCapital(d.key, side))
		local fits = usable and lvl >= dungeonFloor(d) and lvl <= (d.maxLevel or d.minLevel)
		-- Ueber der eigenen Stufe (wer von Staerkeren mitgenommen wird): eigene Gruppe unten.
		local above = usable and not fits and lvl < dungeonFloor(d)
		if fits or above or DS.Choice.has(d.key) then
			-- Eigene Tabelle: Polestars Dungeon-Eintraege bleiben unveraendert.
			bestOf[d.key] = (Dg.BestAt and Dg.BestAt(d.key)) or d.minLevel
			if above then higher[#higher + 1] = d else list[#list + 1] = d end
		end
	end
	table.sort(list, function(a, b)
		local da, db2 = math.abs((bestOf[a.key] or lvl) - lvl), math.abs((bestOf[b.key] or lvl) - lvl)
		if da ~= db2 then return da < db2 end
		return tostring(a.name) < tostring(b.name)
	end)
	local none = #list == 0 and #higher == 0
	if #higher > 0 then
		table.sort(higher, function(a, b)
			if dungeonLow(a) ~= dungeonLow(b) then return dungeonLow(a) < dungeonLow(b) end
			return tostring(a.name) < tostring(b.name)
		end)
		list[#list + 1] = { header = "Mit Stärkeren (über deiner Stufe)" }
		for _, d in ipairs(higher) do list[#list + 1] = d end
	end
	local f = makeDungeonFrame()
	local function updateButtons()
		local any = #DS.Picked() > 0
		f.pick:SetEnabled(any)
		f.hand:SetEnabled(any)
		f.stop:SetEnabled(dungeonOn())
	end
	f.pick:SetScript("OnClick", function()
		if goDungeon() then f:Hide() end
	end)
	f.hand:SetScript("OnClick", function()
		local gid = DS.HandInAll()
		if gid then setDungeonOn(true); closeOtherTabs(gid, true); f:Hide() end
	end)
	f.stop:SetScript("OnClick", function()
		setDungeonOn(false)
		say("important", "Dungeon-Modus beendet. Deine Auswahl bleibt für Abgeben.")
		f:Hide()
	end)
	for i, r in ipairs(f.rows) do
		local d = list[i]
		if d and d.header then
			r.text:SetText("|cffffd100" .. d.header .. "|r")
			r.check:Hide()
			r:Show()
		elseif d then
			r.check:Show()
			local q = d.quests or {}
			local best = bestOf[d.key]
			r.text:SetText(d.name .. " - Stufe " .. dungeonLow(d) .. "-" .. (d.maxLevel or d.minLevel) .. " - "
				.. (q[side] or 0) .. " Quests"
				.. ((best and best ~= dungeonLow(d)) and (" - am besten ab " .. best) or ""))
			r.check:SetChecked(DS.Choice.has(d.key) and true or false)
			r.check:SetScript("OnClick", function(self)
				DS.Pick(d.key, self:GetChecked() and true or false)
				if #chosenDungeons() > 0 then goDungeon() else setDungeonOn(false) end
				updateButtons()
			end)
			r:Show()
		else
			r:Hide()
		end
	end
	f.empty:SetShown(none)
	updateButtons()
	f:Show()
end

-- Zahnrad-Knopf: oeffnet die eigene Einstellungsseite (Optionen - AddOns); im Kampf sperrt das Spiel das Fenster.
local function openSettings()
	if not (settingsCategory and Settings and Settings.OpenToCategory) then
		say("error", "Die Einstellungsseite gibt es hier nicht (Spielmenü - Optionen - AddOns).")
		return
	end
	if InCombatLockdown() then say("error", "Im Kampf lassen sich die Einstellungen nicht öffnen."); return end
	local id = settingsCategory.GetID and settingsCategory:GetID() or settingsCategory.ID
	if not pcall(Settings.OpenToCategory, id) then say("error", "Die Einstellungsseite ließ sich nicht öffnen.") end
end

local function makeBar()
	local gf = _G.PolestarGuideFrame
	if bar or not gf then return bar ~= nil end
	bar = CreateFrame("Frame", "SarevocSoftGuiderBar", gf)
	bar:SetSize(318, 48)
	bar:SetPoint("TOPLEFT", gf, "BOTTOMLEFT", 0, -2)
	-- Oberflaeche neu laden (wie /reload), links vor dem Gebiet-Knopf.
	local rl = CreateFrame("Button", nil, bar)
	rl:SetSize(22, 22)
	rl:SetPoint("TOPLEFT", 0, -1)
	-- Zwei Pfeile im Kreis, selbst gezeichnet (hell- und dunkelgruen), 16 px in der Mitte des Knopfs: Striche aus
	-- kleinen Farbquadraten mit dunklem Rand, damit sie auch vor hellem oder gruenem Grund zu sehen sind.
	do
		local LIGHT, DARK, EDGE = { 0.12, 1, 0 }, { 0.06, 0.6, 0.12 }, { 0, 0, 0 }
		local W = 2.4
		local pts = {}
		local function put(c, x, y) pts[#pts + 1] = { c, x, y } end
		local function stroke(c, x1, y1, x2, y2)
			local n = math.max(1, math.ceil(math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) / 0.6))
			for i = 0, n do put(c, x1 + (x2 - x1) * i / n, y1 + (y2 - y1) * i / n) end
		end
		-- Bogen um (8, 8) mit Radius 5.3, Winkel in Grad, y waechst nach unten.
		local function arc(c, from, to)
			for i = 0, 20 do
				local a = math.rad(from + (to - from) * i / 20)
				put(c, 8 + 5.3 * math.cos(a), 8 + 5.3 * math.sin(a))
			end
		end
		arc(LIGHT, -10.9, -134.2)
		stroke(LIGHT, 4, 1.8, 4, 4.6)
		stroke(LIGHT, 4, 4.6, 6.8, 4.6)
		arc(DARK, 169.1, 45.8)
		stroke(DARK, 12, 14.2, 12, 11.4)
		stroke(DARK, 12, 11.4, 9.2, 11.4)
		local function dot(c, x, y, size, layer)
			local t = rl:CreateTexture(nil, layer)
			t:SetColorTexture(c[1], c[2], c[3], 1)
			t:SetSize(size, size)
			t:SetPoint("CENTER", rl, "TOPLEFT", 3 + x, -(3 + y))
		end
		for _, p in ipairs(pts) do dot(EDGE, p[2], p[3], W + 1.4, "BORDER") end
		for _, p in ipairs(pts) do dot(p[1], p[2], p[3], W, "ARTWORK") end
	end
	rl:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	-- Merkt sich den Wunsch; nach dem Neuladen prueft waitForWindow das Gebiet neu.
	rl:SetScript("OnClick", function()
		db().recheck = true
		ReloadUI()
	end)
	rl:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Neu laden und Gebiet prüfen")
		GameTooltip:AddLine("Lädt die Oberfläche neu wie /reload und prüft danach das Gebiet neu.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	rl:SetScript("OnLeave", GameTooltip_Hide)
	-- Zahnrad unter den Pfeilen (Spielbild, golden wie die Knopfschrift, dunkler Rand): oeffnet die Einstellungen.
	local gear = CreateFrame("Button", nil, bar)
	gear:SetSize(22, 22)
	gear:SetPoint("TOPLEFT", 0, -25)
	local function cog(layer, size, r, g, b, a)
		local t = gear:CreateTexture(nil, layer)
		t:SetTexture("Interface\\WorldMap\\Gear_64.png")
		t:SetTexCoord(0, 0.5, 0, 0.5)
		t:SetVertexColor(r, g, b, a)
		t:SetSize(size, size)
		t:SetPoint("CENTER")
	end
	cog("BORDER", 19, 0, 0, 0, 0.9)
	cog("ARTWORK", 16, 1, 0.82, 0, 1)
	gear:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	gear:SetScript("OnClick", openSettings)
	gear:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Einstellungen")
		GameTooltip:AddLine("Öffnet die Einstellungsseite: wie der SoftGuider allein, in der Gruppe und in der Gildengruppe sucht und führt.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	gear:SetScript("OnLeave", GameTooltip_Hide)
	local n = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
	n:SetSize(132, 22)
	n:SetPoint("TOPLEFT", 186, -1)
	n:SetText("Nächstes Gebiet")
	n:SetScript("OnClick", nextZone)
	n:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Nächstes Gebiet")
		local who = grouped() and "mit Gruppe" or "allein"
		GameTooltip:AddLine("Zeigt die Gebiete, die für diesen Charakter " .. who .. " am besten passen. Hak eines an, dann geht es dort weiter.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	n:SetScript("OnLeave", GameTooltip_Hide)
	local b = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
	b:SetSize(160, 22)
	b:SetPoint("TOPLEFT", 24, -1)
	b:SetText("Gebiet prüfen")
	b:SetScript("OnClick", checkZone)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if bar.playing then
			GameTooltip:AddLine("Gebiet wird gespielt: " .. zoneName(bar.playing))
			GameTooltip:AddLine("Polestar führt dich dort zu den Questgebern. Ein Klick prüft das Gebiet noch einmal.", 1, 1, 1, true)
		else
			GameTooltip:AddLine("Gebiet prüfen")
			local who = grouped() and "die ihr als Gruppe schafft" or "die du allein schaffst"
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
	soloBtn = modeButton("Solo spielen", 104, 24)
	soloBtn:SetScript("OnClick", function()
		if dungeonOn() then setDungeonOn(false); setMode("solo")
		elseif db().mode == "solo" then setMode(nil) else setMode("solo") end
	end)
	soloBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Solo spielen")
		GameTooltip:AddLine("Fest auf Solo: Polestar-Profil für allein, die Gebietssuche zählt nur Quests, die du allein schaffst - auch in einer Gruppe.", 1, 1, 1, true)
		modeLines("solo", "group", "fest Gruppe")
		GameTooltip:Show()
	end)
	groupBtn = modeButton("Gruppe", 90, 130)
	groupBtn:SetScript("OnClick", function()
		if dungeonOn() then setDungeonOn(false); setMode("group")
		elseif db().mode == "group" then setMode(nil) else setMode("group") end
	end)
	groupBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Gruppe")
		GameTooltip:AddLine("Fest auf Gruppe: Profil Gilde oder Gruppe je nach Mitspielern, Gruppenquests zählen bei der Gebietssuche mit (Dungeonquests nicht), auch ohne Gruppe. In der Automatik zählen sie nur in einer Gruppe.", 1, 1, 1, true)
		modeLines("group", "solo", "fest Solo")
		GameTooltip:Show()
	end)
	dgBtn = modeButton("Dungeon", 96, 222)
	local dg = dgBtn
	dg:SetScript("OnClick", openDungeons)
	dg:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Dungeon")
		GameTooltip:AddLine("Dungeons für deine Stufe zum Anhaken. Ist einer angehakt, springt der grüne Haken hierher, alle anderen Reiter gehen zu, und Polestar führt zu den Questgebern und zum Eingang - hat der Dungeon keine Quests für dich, nur zum Eingang. Nach dem Lauf führt Abgeben zu den Abgaben. Im Fenster beendet der Knopf Dungeon beenden den Modus, ebenso Solo spielen, Gruppe oder ein Gebiet.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	bar:SetShown(S().showBar and true or false)
	refreshModeButtons()
	return true
end

-- Das Fenster entsteht erst, wenn Polestar es braucht: bis dahin alle 2 Sekunden nachsehen.
local function waitForWindow()
	if not makeBar() then C_Timer.After(2, waitForWindow); return end
	-- Polestar holt die Reiter des Addons (lookup/...) erst einige Sekunden nach dem Einloggen zurueck; vorher
	-- gibt es nichts aufzuraeumen (1.1.11). Darum warten, bis ein Gebiet-Reiter da ist, hoechstens etwa 30 s.
	local tries = 0
	local function tidy()
		tries = tries + 1
		local d = db()
		if not d.recheck and not dungeonOn() and not playedZone() and tries < 15 then
			C_Timer.After(2, tidy)
			return
		end
		tidyAtLogin()
		-- Neu-laden-Knopf: nach dem Neuladen das Gebiet neu pruefen.
		if dungeonOn() then
			d.recheck = nil
		elseif d.recheck then
			d.recheck = nil
			C_Timer.After(1, checkZone)
		else
			closeForPlayed()
		end
	end
	C_Timer.After(3, tidy)
end

---------------------------------------------------------------------------
-- Questie-Fokus: Fokussiert der Spieler im Questie-Tracker eine Quest, oeffnet Polestar einen Reiter fuer genau
-- diese Quest und fuehrt hin (fertige Quest: zum Abgeben). Nach dem Abgeben oder Entfokussieren wird der
-- Reiter geschlossen und der vorige Guide wieder gewaehlt.
---------------------------------------------------------------------------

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
	if not S().questieFocus then return end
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
		say("error", "Alle sechs Polestar-Reiter sind belegt - schließ einen, dann führt Polestar zur Questie-Quest.")
	else
		say("error", "Zu dieser Quest kann Polestar nicht führen (" .. tostring(err) .. ").")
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

---------------------------------------------------------------------------
-- Einstellungsseite (Interface - AddOns): Spalten Solo | Gruppe | Gildengruppe aus den Bausteinen des Spiels.
-- Jede Aenderung wird sofort in S() geschrieben; settingsChanged() wendet sie an.
---------------------------------------------------------------------------

local SET_NAME = "Sarevoc's PoleStar SoftGuider"
local STATES = { "solo", "group", "guild" }
local STATE_TITLE = { solo = "Solo", group = "Gruppe", guild = "Gildengruppe" }
local COLX = { 278, 418, 558 } -- linke Kante der drei Spaltenzellen
local CELL = 56                -- Mitte einer Zelle von ihrer linken Kante
local ROWH = 28
local PS_KEYS = { psGroup = true, psLost = true, psWait = true }

local PS_ITEMS = { { value = "skip", text = "Weglassen" }, { value = "ask", text = "Fragen" }, { value = "do", text = "Machen" } }
-- behavior.lostQuests kennt kein "do", sondern "back" (die Route geht zurueck).
local PS_LOST_ITEMS = { { value = "skip", text = "Weglassen" }, { value = "ask", text = "Fragen" }, { value = "back", text = "Zurückholen" } }
local CHAT_ITEMS = { { value = "important", text = "Wichtige" }, { value = "all", text = "Alle" }, { value = "none", text = "Keine" } }

-- Profile zur Auswahl: die drei Standardnamen plus alle, die Polestar kennt.
local function profileItems()
	local list, seen = {}, {}
	local function add(n)
		if type(n) == "string" and not seen[n] then
			seen[n] = true
			list[#list + 1] = { value = n, text = n }
		end
	end
	add("Default"); add("Gruppe"); add("Gilde")
	local P = Polestar and Polestar.Profiles
	if P and P.List then
		local ok, names = pcall(P.List)
		if ok and type(names) == "table" then
			for _, n in ipairs(names) do add(n) end
		end
	end
	return list
end

local function settingsChanged()
	lastState = nil
	apply()
	refreshBar()
end

-- Ein Polestar-Wert einer Spalte wurde geaendert: Merkzeichen ihres Profils loeschen, bei aktivem Profil gleich setzen.
local function setupChanged(state)
	local c = S().modes[state]
	local name = c and (c.profile or PROFILE[state])
	local acc = acct()
	if name and type(acc.setup) == "table" then acc.setup[name] = nil end
	applySetup()
end

-- cols: je Spalte "1" (gibt es) oder "0" ("-"); kind: check, num, drop.
local ROWS = {
	{ section = "Quests suchen", heads = true },
	{ key = "soloQuests", kind = "check", cols = "111", label = "Allein machbare Quests",
		tip = "Normale Quests ohne Elite-Gegner. Der Grundstock jeder Suche.", rec = "überall an" },
	{ key = "groupQuests", kind = "check", cols = "111", label = "Elite- und Gruppenquests",
		tip = "Quests mit Elite-Gegnern oder empfohlener Gruppengröße. Allein meist zu schwer.",
		rec = "nur in Gruppe und Gildengruppe" },
	{ key = "dungeonQuests", kind = "check", cols = "111", label = "Dungeonquests",
		tip = "Quests, die in einen Dungeon führen. Die sammelt der Knopf \"Dungeon\" gezielt für einen Lauf.",
		rec = "aus" },
	{ key = "memberFirst", kind = "check", cols = "011", label = "Was Mitspieler schon haben, zuerst",
		tip = "Quests, die ein Mitspieler schon im Questlog hat, stehen vorn in der Route.", rec = "an" },
	{ key = "bandAll", kind = "check", cols = "011", label = "Stufe passt für alle Mitspieler",
		tip = "Eine Quest zählt nur, wenn sie für keinen grau ist und für keinen zu hoch.", rec = "an" },
	{ key = "above", kind = "num", cols = "111", lo = 0, hi = 10, step = 1, label = "Höchstens Stufen über mir",
		tip = "Bis zu so vielen Stufen über dir, in der Gruppe über dem Niedrigsten. In der Gruppe ist eine Stufe mehr voreingestellt, weil ihr zusammen schneller seid.",
		rec = "Solo 3, Gruppe 4" },
	{ section = "Gebiet", heads = true },
	{ key = "suggestBetter", kind = "check", cols = "111", label = "Besseres Gebiet vorschlagen",
		tip = "Ist das Gebiet abgespielt oder zu dünn, fragt \"Gebiet prüfen\", ob es woanders weitergehen soll.",
		rec = "an" },
	{ key = "worn", kind = "num", cols = "111", lo = 50, hi = 95, step = 5, suffix = " %", label = "Abgespielt ab % erledigt",
		tip = "Ab diesem Anteil erledigter Quests gilt ein Gebiet als abgespielt.", rec = "75" },
	{ key = "minHere", kind = "num", cols = "111", lo = 1, hi = 15, step = 1, label = "Mindestens passende Quests",
		tip = "Gibt es in einem Gebiet weniger passende Quests, gilt es als zu dünn.", rec = "5" },
	{ key = "otherCont", kind = "check", cols = "111", label = "Auch andere Kontinente",
		tip = "Bei der Gebietswahl auch Gebiete auf anderen Kontinenten anbieten, mit kleinem Abschlag.", rec = "an" },
	{ key = "autoCheck", kind = "check", cols = "111", label = "Neues Gebiet selbst prüfen",
		tip = "Prüft beim Betreten eines Gebiets ohne Klick, meldet im Chat und ändert keine Reiter.", rec = "aus" },
	{ section = "Gruppe", heads = true },
	{ key = "leadSend", kind = "check", cols = "011", label = "Als Gruppenführer Gebiet vorgeben",
		tip = "Mitspieler mit SoftGuider bekommen eine Frage.", rec = "an" },
	{ key = "leadAsk", kind = "check", cols = "011", label = "Vorgabe des Führers: Mitmachen?",
		tip = "Fragt dich, ob du bei der Vorgabe des Gruppenführers mitmachst.", rec = "an" },
	{ key = "leadAuto", kind = "check", cols = "011", label = "Vorgabe ohne Frage übernehmen",
		tip = "Die Vorgabe des Führers gilt sofort, ohne Frage. Nur für feste Gruppen.", rec = "aus" },
	{ key = "psWait", kind = "check", cols = "011", label = "Polestar wartet auf Mitspieler",
		tip = "Schaltet Polestars Einstellung party.waitForGroup. Wirkt nur mit Polestar bei den Mitspielern.", rec = "an" },
	{ section = "Polestar", heads = true },
	{ key = "profile", kind = "drop", cols = "111", items = profileItems, label = "Profil",
		tip = "Das Polestar-Profil, das in dieser Spielweise gilt.", rec = "Default / Gruppe / Gilde" },
	{ key = "psGroup", kind = "drop", cols = "111", items = PS_ITEMS, label = "Gruppenquests in Polestar",
		tip = "Setzt Polestars Einstellung behavior.groupQuests: Weglassen (skip), Fragen (ask) oder Machen (do).",
		rec = "Solo Weglassen, Gruppe Fragen, Gildengruppe Machen" },
	{ key = "psLost", kind = "drop", cols = "111", items = PS_LOST_ITEMS, label = "Abgebrochene Quests in Polestar",
		tip = "Was Polestars Route mit einer abgebrochenen Quest tut: Weglassen übergeht sie, Fragen lässt das Fenster fragen, Zurückholen geht zurück zu ihr.",
		rec = "Weglassen" },
}

-- Allgemein: eine Einstellung fuer alle Spalten.
local GENERAL = {
	{ key = "closeTabs", label = "Beim Gebietswechsel Reiter schließen",
		tip = "Beim Wechsel in ein neues Gebiet schließt SoftGuider die anderen Polestar-Reiter (unter Zuletzt geschlossen wieder zu holen). Dasselbe, wenn du einen Dungeon wählst.",
		rec = "an" },
	{ key = "keepRoute", label = "Levelroute dabei behalten",
		tip = "Beim Schließen der Reiter bleibt die Levelroute offen.", rec = "aus" },
	{ key = "tidyLogin", label = "Doppelte Reiter beim Einloggen schließen",
		tip = "Schließt beim Einloggen doppelte Gebiet-Reiter.", rec = "an" },
	{ key = "rememberDropped", label = "Abgebrochene Quests merken",
		tip = "Abgebrochene Quests werden nicht wieder vorgeschlagen.", rec = "an" },
	{ key = "rememberRepeat", label = "Erledigte Wiederholbare merken",
		tip = "Abgegebene wiederholbare Quests werden nicht wieder vorgeschlagen.", rec = "an" },
	{ key = "questieFocus", label = "Questie-Fokus führt Polestar",
		tip = "Fokussierst du eine Quest in Questie, führt Polestar zu genau dieser Quest.", rec = "an" },
	{ key = "showBar", label = "Knopfleiste anzeigen",
		tip = "Zeigt die Knopfleiste unter dem Polestar-Fenster (samt Neu-laden-Knopf).", rec = "an" },
}
local CHAT_TIP = { title = "Chatmeldungen",
	text = "Welche Meldungen SoftGuider im Chat zeigt: Wichtige (Ergebnisse und Fehler), Alle oder Keine (dann nur Fehler).",
	rec = "Wichtige" }

local function showTip(self)
	local t = self.tipData
	if not t then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:AddLine(t.title, 1, 1, 1)
	GameTooltip:AddLine(t.text, nil, nil, nil, true)
	if t.rec then GameTooltip:AddLine("Empfohlen: " .. t.rec, 0.12, 1, 0, true) end
	GameTooltip:Show()
end

local function hideTip() GameTooltip:Hide() end

local function tipOn(f, t)
	f.tipData = t
	f:HookScript("OnEnter", showTip)
	f:HookScript("OnLeave", hideTip)
end

local function buildSettings()
	local canvas = CreateFrame("Frame")
	local scroll = CreateFrame("ScrollFrame", nil, canvas, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 4, -4)
	scroll:SetPoint("BOTTOMRIGHT", -26, 4)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetSize(700, 900)
	scroll:SetScrollChild(content)
	local refreshers = {}
	local function refreshAll()
		for _, f in ipairs(refreshers) do f() end
	end

	local function label(text, x, y, width, font)
		local fs = content:CreateFontString(nil, "ARTWORK", font or "GameFontHighlight")
		fs:SetPoint("TOPLEFT", content, "TOPLEFT", x, y)
		fs:SetWidth(width)
		fs:SetJustifyH("LEFT")
		if fs.SetWordWrap then fs:SetWordWrap(false) end
		fs:SetText(text)
		return fs
	end

	local function centered(text, x, y, font)
		local fs = content:CreateFontString(nil, "ARTWORK", font)
		fs:SetPoint("TOP", content, "TOPLEFT", x, y)
		fs:SetText(text)
		return fs
	end

	-- parent: die Tooltip-Flaeche der Zeile. Als Kind liegt der Haken sicher ueber ihr; als Geschwister auf
	-- derselben Ebene fing die Flaeche den Klick ab, und der Haken liess sich nicht setzen.
	local function makeCheck(parent, x, y, get, set, tip)
		local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
		cb:SetScale(0.8)
		cb:SetPoint("TOPLEFT", content, "TOPLEFT", x / 0.8, y / 0.8)
		cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
		tipOn(cb, tip)
		refreshers[#refreshers + 1] = function() cb:SetChecked(get() and true or false) end
	end

	local function makeStepper(x, y, get, set, r, tip)
		local f = CreateFrame("Frame", nil, content)
		f:SetSize(84, 22)
		f:SetPoint("TOPLEFT", content, "TOPLEFT", x, y)
		f:EnableMouse(true)
		tipOn(f, tip)
		local txt = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		txt:SetPoint("CENTER")
		local function show() txt:SetText((tonumber(get()) or r.lo) .. (r.suffix or "")) end
		local function button(tex, side, delta)
			local b = CreateFrame("Button", nil, f)
			b:SetSize(22, 22)
			b:SetPoint(side)
			b:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. tex .. "-Up")
			b:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. tex .. "-Down")
			b:SetScript("OnClick", function()
				local v = (tonumber(get()) or r.lo) + delta * r.step
				set(math.max(r.lo, math.min(r.hi, v)))
				show()
			end)
			tipOn(b, tip)
		end
		button("PrevPage", "LEFT", -1)
		button("NextPage", "RIGHT", 1)
		refreshers[#refreshers + 1] = show
	end

	local ddCount = 0
	local function makeDrop(x, y, items, get, set, tip)
		ddCount = ddCount + 1
		local name = "SarevocSoftGuiderSettingsDD" .. ddCount
		local dd = CreateFrame("Frame", name, content, "UIDropDownMenuTemplate")
		dd:SetPoint("TOPLEFT", content, "TOPLEFT", x - 16, y + 4)
		UIDropDownMenu_SetWidth(dd, 96)
		local function list() return type(items) == "function" and items() or items end
		local function textOf(v)
			for _, it in ipairs(list()) do
				if it.value == v then return it.text end
			end
			return tostring(v)
		end
		UIDropDownMenu_Initialize(dd, function()
			for _, it in ipairs(list()) do
				local info = UIDropDownMenu_CreateInfo and UIDropDownMenu_CreateInfo() or {}
				info.text = it.text
				info.value = it.value
				info.checked = get() == it.value
				info.func = function()
					set(it.value)
					UIDropDownMenu_SetText(dd, it.text)
				end
				UIDropDownMenu_AddButton(info)
			end
		end)
		tipOn(dd, tip)
		local btn = _G[name .. "Button"] or dd.Button
		if btn then tipOn(btn, tip) end
		refreshers[#refreshers + 1] = function() UIDropDownMenu_SetText(dd, textOf(get())) end
	end

	local function hitFrame(x, y, w, tip)
		local f = CreateFrame("Frame", nil, content)
		f:SetSize(w, ROWH)
		f:SetPoint("TOPLEFT", content, "TOPLEFT", x, y)
		f:EnableMouse(true)
		tipOn(f, tip)
		return f
	end

	local y = -8
	label(SET_NAME, 8, y, 500, "GameFontNormalLarge")
	y = y - 36
	for _, r in ipairs(ROWS) do
		if r.section then
			y = y - 8
			label(r.section, 8, y, 260, "GameFontNormal")
			if r.heads then
				for i, st in ipairs(STATES) do centered(STATE_TITLE[st], COLX[i] + CELL, y, "GameFontNormal") end
			end
			y = y - 24
		else
			local tip = { title = r.label, text = r.tip, rec = r.rec }
			local hit = hitFrame(0, y, 690, tip)
			label(r.label, 8, y - 8, 260)
			for i, st in ipairs(STATES) do
				local x = COLX[i]
				if r.cols:sub(i, i) == "1" then
					local function get() return S().modes[st][r.key] end
					local function set(v)
						S().modes[st][r.key] = v
						if PS_KEYS[r.key] then setupChanged(st) end
						settingsChanged()
					end
					if r.kind == "check" then
						makeCheck(hit, x + CELL - 13, y - 1, get, set, tip)
					elseif r.kind == "num" then
						makeStepper(x + CELL - 42, y - 3, get, set, r, tip)
					else
						makeDrop(x, y, r.items, get, set, tip)
					end
				else
					centered("-", x + CELL, y - 8, "GameFontDisable")
				end
			end
			y = y - ROWH
		end
	end

	y = y - 8
	label("Allgemein", 8, y, 260, "GameFontNormal")
	y = y - 24
	for i, g in ipairs(GENERAL) do
		local right = i > 4
		local x = right and 350 or 8
		local gy = y - ((right and i - 5 or i - 1) * ROWH)
		local tip = { title = g.label, text = g.tip, rec = g.rec }
		local hit = hitFrame(x, gy, 330, tip)
		label(g.label, x + 28, gy - 8, 295)
		makeCheck(hit, x, gy - 1, function() return S()[g.key] end, function(v)
			S()[g.key] = v
			settingsChanged()
		end, tip)
	end
	y = y - 4 * ROWH
	local chatTip = CHAT_TIP
	hitFrame(0, y, 690, chatTip)
	label("Chatmeldungen", 8, y - 8, 260)
	makeDrop(COLX[1], y, CHAT_ITEMS, function() return S().chat end, function(v)
		S().chat = v
		settingsChanged()
	end, chatTip)
	y = y - ROWH - 12

	local reset = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
	reset:SetSize(190, 24)
	reset:SetPoint("TOPLEFT", content, "TOPLEFT", 8, y)
	reset:SetText("Empfohlene Einstellungen")
	reset:SetScript("OnClick", function()
		local acc = acct()
		acc.settings = copyOf(DEFAULTS)
		acc.setup = {}
		S()
		refreshAll()
		settingsChanged()
	end)
	tipOn(reset, { title = "Empfohlene Einstellungen",
		text = "Setzt alle Einstellungen dieser Seite auf die empfohlenen Werte zurück." })
	y = y - 40
	content:SetHeight(-y + 10)

	-- Passt die Seite nicht in die Breite des Einstellungsfensters, wird sie verkleinert statt abgeschnitten.
	local function fit()
		local w = scroll:GetWidth()
		if w and w > 0 then content:SetScale(math.min(1, w / 700)) end
	end
	canvas:SetScript("OnShow", function()
		fit()
		refreshAll()
	end)
	canvas:SetScript("OnSizeChanged", fit)
	return canvas
end

-- Seite bei Blizzards Einstellungen anmelden (Canvas wie bei Polestar); fehlt die Schnittstelle, gibt es keine Seite.
local function registerSettings()
	if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
	local ok, canvas = pcall(buildSettings)
	if not (ok and canvas) then
		say("error", "Einstellungsseite konnte nicht gebaut werden (" .. tostring(canvas) .. ").")
		return
	end
	local ok2, category = pcall(Settings.RegisterCanvasLayoutCategory, canvas, SET_NAME)
	if ok2 and category then
		pcall(Settings.RegisterAddOnCategory, category)
		settingsCategory = category
	end
end

-- Nach Annehmen, Abgeben oder Abbrechen den Gebiet-Reiter des gespielten Gebiets neu bauen: Angenommene Quests
-- kommen als eigener Schritt dazu, Folgequests ihres Gebers erscheinen, abgebrochene verschwinden. Nur wenn
-- dieser Reiter offen ist. Engine.ReloadTab statt Lookup.Guide: Der Reiter wird ersetzt, ohne nach vorn zu
-- springen (Polestar macht es mit seinen eigenen Pickup-Reitern genauso). 2 s warten, damit das Abbrechen
-- erkannt ist (QUEST_REMOVED, 1 s); mehrere Ereignisse kurz hintereinander bauen nur einmal.
local refreshDue = false
local function refreshZoneTab()
	if refreshDue then return end
	refreshDue = true
	local function run()
		if InCombatLockdown and InCombatLockdown() then C_Timer.After(2, run); return end
		refreshDue = false
		local ok, err = pcall(function()
			local ns = Polestar
			local map = db().playing
			local E, Lk = ns and ns.Engine, ns and ns.Lookup
			if not (map and E and E.GetTabs and E.ReloadTab and Lk and Lk.BuildGuide and ns.RegisterGuide) then return end
			local gid = "lookup/sgzone/" .. map
			local open = false
			for _, t in ipairs(E.GetTabs()) do
				if t.guideId == gid then open = true; break end
			end
			if not open then return end
			local def = Lk.BuildGuide("sgzone", map)
			if type(def) == "table" and def.id == gid and ns.RegisterGuide(def) then E.ReloadTab(gid) end
		end)
		if not ok then say("error", "Gebiet-Reiter nicht neu gebaut: " .. tostring(err)) end
	end
	C_Timer.After(2, run)
end

-- Entfernungen in Metern auch ausserhalb von Polestar: TomToms Pfeil in km und m, und OpenMaps Schalter fuer die
-- Entfernung unter dem Wegpunktpfeil des Spiels. Gesetzt werden nur deren eigene Einstellungen, einmal je
-- Charakter; danach darf man sie dort wieder umstellen.
local function applyMetric()
	local d = db()
	local m = type(d.metric) == "table" and d.metric or {}
	d.metric = m
	local tt = _G.TomTom
	local arrow = type(tt) == "table" and type(tt.db) == "table" and type(tt.db.profile) == "table" and tt.db.profile.arrow
	if not m.tomtom and type(arrow) == "table" then
		arrow.distanceUnits = "humanmeters"
		m.tomtom = true
	end
	local om = _G.OpenMap
	local mod = not m.openmap and type(om) == "table" and type(om.GetModule) == "function" and om:GetModule("worldmap")
	if type(mod) == "table" and type(mod.db) == "table" then
		mod.db.waypointMeters = true
		if mod.SetupWaypointMeters then pcall(mod.SetupWaypointMeters) end
		m.openmap = true
	end
end

local setup = CreateFrame("Frame")
setup:RegisterEvent("ADDON_LOADED")
setup:RegisterEvent("PLAYER_LOGIN")
setup:RegisterEvent("QUEST_TURNED_IN")
setup:RegisterEvent("QUEST_ACCEPTED")
setup:RegisterEvent("QUEST_REMOVED")
setup:SetScript("OnEvent", function(_, event, name)
	if event == "QUEST_ACCEPTED" or event == "QUEST_TURNED_IN" or event == "QUEST_REMOVED" then refreshZoneTab() end
	if event == "ADDON_LOADED" and name == "SarevocSoftGuider" then
		if Polestar and Polestar.Lookup and Polestar.Lookup.RegisterPlanner then
			Polestar.Lookup.RegisterPlanner("sgzone", zoneGuide)
			Polestar.Lookup.RegisterPlanner(DUNGEON_PLANNER, dungeonGuide)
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
		registerSettings()
		C_Timer.After(15, startBookWatch)
		C_Timer.After(5, function()
			local ok, err = pcall(applyMetric)
			if not ok then say("error", "Meter für TomTom und OpenMap nicht gesetzt: " .. tostring(err)) end
		end)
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
