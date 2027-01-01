-- Dungeonbesuch.lua (ab 1.48.0): begleitet den Spieler durch einen Dungeon, vom Betreten bis zum Verlassen.
--
-- Hier laufen die Teile zusammen: Dungeonlauf.lua nennt den Ort, Dungeonziele.lua das Ziel, Dungeonpfeil.lua zeigt
-- beides.
-- Eingaben: Ereignisse des Spiels, das Questlog, Klicks auf den Pfeil, /way und der Schalter dungeonArrow.
-- Polestars /way sagt im Dungeon nur, dass es hier keinen Ort kennt. Solange ein Besuch laeuft, kommt die Zeile deshalb
-- zuerst hierher; nennt sie ein Gebiet draussen, bekommt Polestar sie unveraendert.
-- Grenze: Gezeigt wird die Luftlinie. Waende, Treppen und Hoehen kennt der Pfeil nicht.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
local Find, L, K, Z = priv.Find, priv.Dungeonlauf, priv.Dungeonkarte, priv.Dungeonziele
local C, P = priv.Dungeonwahl, priv.Dungeonpfeil

local TAG = "|cff4aa3ffSoftGuider|r: "
local LOOK, READ = 0.25, 1 -- Sekunden zwischen zwei Blicken auf Ziel und Texte und zwischen zwei Lesungen des Questlogs
local OLD = 15 -- Sekunden ohne Bestaetigung des Ortes; danach wird der Pfeil blass
local CLOSE = 5 -- Yards; naeher gilt das Ziel als erreicht
local FULL, PALE, WAITING = 1, 0.5, 0.35 -- Deckkraft des Zifferblatts

local visit -- der laufende Besuch: { instance, z, spot, stale, lookAt, readAt }
local last -- der vorige; wer tot hinauslaeuft und wiederkommt, findet Wahl und besiegte Bosse wieder
local view = {} -- was der Pfeil gerade zeigt, siehe Dungeonpfeil.lua
local driver, events = CreateFrame("Frame"), CreateFrame("Frame")
local warned = false
local broken = false -- nach einem Fehler bleibt der Pfeil aus, bis die Oberflaeche neu geladen wird

---------------------------------------------------------------- Questlog und Texte

local function questlog()
	local compat, log = Polestar.Compat, {}
	for _, id in ipairs(compat.GetLogQuests()) do
		log[id] = { title = compat.GetQuestTitle(id) or "Quest " .. id, complete = compat.IsQuestReadyForTurnIn(id),
			objectives = compat.GetQuestObjectives(id) or {} }
	end
	return log
end

-- "47, 61" wie auf der Karte des Spiels; nil, wenn das Stockwerk unbekannt ist oder keine Karte hat.
local function coords(place)
	local x, y
	if place.floor then x, y = K.percent(place.floor, place.north, place.west) end
	return x and ("%.0f, %.0f"):format(x, y)
end

-- "Du: 47, 61 - Ziel: 52, 70 (Stockwerk)"; was unbekannt ist oder sich von selbst versteht, fehlt.
local function places(at, spot)
	local own, goal = coords(at), coords(spot)
	local other = at.floor ~= spot.floor and K.name(spot.floor)
	if goal and other then goal = goal .. " (" .. other .. ")" end
	local parts = {}
	if own then parts[1] = "Du: " .. own end
	if goal or other then parts[#parts + 1] = "Ziel: " .. (goal or other) end
	return table.concat(parts, " - ")
end

---------------------------------------------------------------- Takt

-- Was der Pfeil zeigt, solange der Ort unbekannt ist.
local function search()
	visit.spot = nil
	view.head, view.label, view.here, view.strength = "Standort wird gesucht", "", "", WAITING
	if L.blind() then
		view.head, view.label = "Dreh die Kamera ein Stück", "In dieser Richtung gibt es nichts zum Anpeilen."
	elseif InCombatLockdown() and not L.shared() then
		view.label = "Nach dem Kampf geht es weiter."
	end
end

local function aim(at, age)
	local target, spot = Z.aim(visit.z, at)
	visit.spot = spot
	if target then
		view.label, view.here, view.strength = target.label, places(at, spot), age > OLD and PALE or FULL
	else -- ohne Ziel bleibt, wonach man im Dungeon am ehesten sucht: die eigenen Koordinaten
		view.head = coords(at) or at.floor and K.name(at.floor) or ""
		view.label, view.here, view.strength = "Rechtsklick: Ziel wählen", "", WAITING
	end
end

local function look(now)
	visit.lookAt, view.fresh = now + LOOK, true
	if visit.stale and now >= visit.readAt then
		visit.stale, visit.readAt = false, now + READ
		Z.refresh(visit.z, questlog(), Polestar.Compat.GetItemName)
	end
	local north, west, _, floor, age = L.where()
	if north then aim({ floor = floor, north = north, west = west }, age) else search() end
end

-- Richtung und Entfernung, in jedem Bild neu, damit der Pfeil der Kamera folgt.
local function point()
	local north, west, yaw, floor = L.where()
	local spot = visit.spot
	view.bearing, view.arrived = nil, false
	if not north or not spot then return end
	local ahead, aside = spot.north - north, spot.west - west
	view.bearing, view.yaw, view.dist = math.atan2(aside, ahead), yaw, math.sqrt(ahead ^ 2 + aside ^ 2)
	view.arrived = view.dist < CLOSE and (not floor or spot.floor == floor)
end

---------------------------------------------------------------- Klicks

local function changed()
	if visit then visit.lookAt = 0 end
end

local function hide()
	Find.Menu.setOn("dungeonArrow", false)
	print(TAG .. "Der Pfeil im Dungeon ist aus. Am Minimap-Knopf schaltest du ihn wieder ein.")
end

local handlers = {}

function handlers.click()
	Z.next(visit.z)
	changed()
end

function handlers.menu(owner)
	MenuUtil.CreateContextMenu(owner, function(_, root) C.menu(visit.z, root, changed, hide) end)
end

function handlers.tip(tip)
	local target = visit.z.target
	tip:AddLine("Pfeil im Dungeon")
	if target and target.note then tip:AddLine(target.note, 1, 1, 1, true) end
	tip:AddLine("Er zeigt die Luftlinie. Wände und Treppen kennt er nicht.", 1, 1, 1, true)
	tip:AddLine("Linksklick: nächstes Questziel", 0.12, 1, 0)
	tip:AddLine("Rechtsklick: Questziele, Bosse, ausschalten", 0.12, 1, 0)
	tip:AddLine("/way 48 62: zu diesen Koordinaten", 0.12, 1, 0)
	tip:AddLine("Ziehen verschiebt ihn, auch den Pfeil draußen.", 0.7, 0.7, 0.7, true)
end

---------------------------------------------------------------- Betreten und verlassen

local function leave()
	visit = nil
	driver:SetScript("OnUpdate", nil)
	P.show(false)
	L.leave()
end

-- Was das Spiel von selbst aufruft, laeuft hierueber. Ein Fehler kaeme sonst in jedem Bild wieder; so erscheint er
-- einmal, danach ist Schluss, und der Spieler bekommt zurueck, was er verfolgt hat.
local function guarded(action, ...)
	if broken then return end
	local ok, err = pcall(action, ...)
	if ok then return end
	broken = true
	print(TAG .. "Der Pfeil im Dungeon hat sich nach einem Fehler abgeschaltet. Nach /reload läuft er wieder.")
	leave()
	geterrorhandler()(err)
end

local function advance(elapsed)
	local shown = P.allowed()
	L.frame(elapsed, shown)
	local now = GetTime()
	if now >= visit.lookAt then look(now) end
	point()
	P.show(shown, handlers)
	if shown then P.draw(view, elapsed) end
end

local function onUpdate(_, elapsed) guarded(advance, elapsed) end

local function enter(instance)
	local map = L.enter(instance)
	if not map then return end
	visit = last and last.instance == instance and last or { instance = instance, z = Z.open(map) }
	visit.stale, visit.readAt, visit.lookAt, last = true, 0, 0, visit
	driver:SetScript("OnUpdate", onUpdate)
end

-- In welchem Dungeon oder Raid der Spieler gerade ist, oder nil.
local function inside()
	local _, kind, _, _, _, _, _, instance = GetInstanceInfo()
	return (kind == "party" or kind == "raid") and instance or nil
end

-- Zeichnen kann nur Polestar. Fehlt nach einem Update von Polestar etwas davon, sagt das eine Zeile.
local function drawable()
	if P.possible() then return true end
	if not warned then print(TAG .. "Den Pfeil im Dungeon gibt es gerade nicht, Polestar hat sich geändert.") end
	warned = true
	return false
end

-- restart: Nach einem Ladebildschirm steht der Spieler woanders, auch wenn es derselbe Dungeon ist.
local function check(restart)
	local instance = Find.tools.S().dungeonArrow and inside() or nil
	if instance and not drawable() then instance = nil end
	if visit and visit.instance == instance and not restart then return end
	leave()
	if instance then
		enter(instance)
	elseif not UnitIsDeadOrGhost("player") then
		last = nil
	end
end

-- Die Hauptdatei ruft das nach jeder Aenderung der Einstellungen.
function Find.dungeonRefresh() guarded(check, false) end

-- Haken im Menue am Minimap-Knopf.
function Find.Menu.showArrow() return Find.tools.S().dungeonArrow end
function Find.Menu.toggleArrow() Find.Menu.setOn("dungeonArrow", not Find.Menu.showArrow()) end

local function happened(event, _, name, _, _, success)
	if event == "QUEST_LOG_UPDATE" then
		if visit then visit.stale = true end
	elseif event == "ENCOUNTER_END" then
		if visit and success == 1 then Z.killed(visit.z, name) end
	elseif event == "PLAYER_LOGOUT" then -- auch bei /reload: Das Spiel verfolgte sonst den Flugpunkt von hier weiter
		leave()
	else
		check(event == "PLAYER_ENTERING_WORLD")
	end
end

events:SetScript("OnEvent", function(_, ...) guarded(happened, ...) end)
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "QUEST_LOG_UPDATE", "ENCOUNTER_END",
	"PLAYER_LOGOUT" }) do
	events:RegisterEvent(event)
end

---------------------------------------------------------------- /way

local journey = Polestar and Polestar.Nav and Polestar.Nav.journey
if journey and journey.Way then
	local outside = journey.Way
	-- Polestar belegt /way erst beim Einloggen und nimmt dann diese Funktion.
	function journey.Way(message)
		if visit then
			local _, _, _, here = L.where()
			local mine, text = C.way(visit.z, here, message or "")
			if mine then
				print(TAG .. text)
				return changed()
			end
		end
		return outside(message)
	end
end
