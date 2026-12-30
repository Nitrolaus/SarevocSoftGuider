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
-- 7. Dungeon-Vorquests: Knopf "Vorquests" im Dungeon-Fenster (Planer "sgprequest") und, wenn eingestellt, im Gebiet-Reiter;
--    je Dungeon als erledigt markierbar (SarevocSoftGuiderCharDB.dungeonDone).
-- 8. Suchfeld: vierte Reihe der Knopfleiste (vorher die dritte). Ein Wort und Enter: flug, gasthaus, gear, leder, gold; alles andere geht
--    an Polestars Suche (Lookup). Leder und Gold brauchen die Mobdaten; Gold oeffnet die Liste "Beste Beute" (Gold.lua).
-- 9. Knopfzeile: bis zu 10 Symbolknoepfe je Reihe (was nicht passt, steht in einer zweiten Reihe darunter) unter den Modusknoepfen, links daneben gross die Figur fuer die Ausruestung (Leveln, Flugmeister, Gasthaus,
--    Klassenquest, Leder, Kraeuter, Erz, Fischschwaerme, Stoff, Gold), je Charakter automatisch nach Klasse und Berufen
--    oder von Hand gewaehlt (Einstellungsseite, SarevocSoftGuiderCharDB.iconBar). Das Suchfeld kennt dazu leveln, klasse, kraeuter,
--    erz, fisch und stoff. Der Knopf Flugmeister oeffnet ein Menue: der naechste Flugmeister im Gebiet und alle
--    Flugpunkte, die dem Charakter fehlen (nach Reisezeit, je Kontinent), ein Klick fuehrt hin. Der Knopf Stoff oeffnet ein
--    zweistufiges Menue: oben die Stoff-Mobs im Gebiet, darunter die Berufe des Charakters; ein Klick auf einen Beruf oeffnet
--    rechts sein Untermenue: Lehrer fuer den naechsten Rang (nach Fertigkeit, auch im Dungeon, dann bis zum Eingang), Lehrer
--    fuer Rezepte, Verkaeufer fuer den Bedarf, Handwerkswaren (nach Reisezeit, nur die eigene Seite) und darunter Leder,
--    Kraeuter, Erz, Fischschwaerme oder Stoff im Gebiet und im besten Gebiet.
-- 10. Bestand und Gruppe: bei jedem Bankabruf wird gemerkt, was lagert (SarevocSoftGuiderDB.stock, gilt bis zum naechsten
--    Abruf); Leder, Kraeuter, Erz, Stoff, Freitext und Ausruestung nennen den Bestand. Knopf "Gruppe": zu einem Gruppenmitglied reisen.
-- 11. Jaeger: Knoepfe Munition (beste Munition zur Waffe und Stufe), Tierfutter (zu Diaet und Stufe des Tiers) und
--    Zaehmen (Ziel ansehen: Familie, Faehigkeiten, Einschaetzung); nur bei Jaegern, Suchwoerter munition, futter, zaehmen.
-- 12. Fester Weg (1.10.0): Was ein Knopf als Ziel gewaehlt hat, bleibt, bis der Spieler dort ist oder einen anderen Knopf des
--    SoftGuiders drueckt; weder der SoftGuider noch Polestar ersetzen oder verstecken den Reiter von selbst
--    (SarevocSoftGuiderCharDB.lock, Find.lockSet/lockClear/locked, Haken auf Polestars Engine.SelectTab).
-- /softguider zeigt die Lage, /softguider gebiet prueft das Gebiet, /softguider gebiete zeigt die Gebietswahl,
-- /softguider leeren vergisst alle gemerkten Quests, /softguider minimap schaltet den Minimap-Knopf (SarevocSoftGuider_Minimap.lua).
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
	questieFocus = true, questChat = true, showBar = true, markBar = true, chanBar = true, textBar = true, ahRead = true, ahTip = true, ahNet = true, lootNote = true, farmNote = true, chat = "important", prequestZone = true, specAuto = true,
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
local LOOK_VERSION = 7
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
-- Stand 5 (18.12.2026): Fenster waechst nach oben, Knopfzeile unten ueber unserer Leiste; Knoepfe bleiben stehen.
-- Stand 6 (18.12.2026): mehr Luft ueber dem Schritttitel (16 statt 10), Platz fuer die Ueberschrift AUFGABE.
-- Stand 7 (18.12.2026): Polestars Leiste (Fortschritt, Schrittanzeige, Reiter) wieder oben am Fenster; das
-- Fenster waechst weiter nach oben, unsere Knoepfe bleiben stehen. Sichtbarkeit der Leiste: Bloecke.leiste.
-- (LOOK_5 bis LOOK_7 stehen als Tabellen in applyLook: die Datei ist an der Grenze von 200 lokalen Namen.)

local function applyLook()
	local ns, P = Polestar, Polestar and Polestar.Profiles
	if not (ns and ns.Set and ns.Get and P and P.Active and type(SarevocSoftGuiderDB) == "table") then return end
	local name = P.Active() or "?"
	local acc = SarevocSoftGuiderDB
	acc.look = type(acc.look) == "table" and acc.look or {}
	local have = acc.look[name] or 0
	if have < LOOK_VERSION then
		-- Stand 5 setzt das Fenster einmal um: war growUp aus, hielt ui.pos links/oben; danach haelt es links/unten.
		-- Die neue Unterkante liegt um die hoechste Fensterhoehe unter der alten Oberkante, damit der Bereich bleibt.
		local LOOK_5 = { ["ui.growUp"] = true, ["ui.barsBottom"] = true }
		local LOOK_6 = { ["guideWindow.stepSpace"] = 16 }
		local LOOK_7 = { ["ui.barsBottom"] = false }
		local function stand5()
			local old = ns.Get("ui.growUp")
			local pos = ns.Get("ui.pos")
			for k, v in pairs(LOOK_5) do
				if ns.Get(k) ~= v then ns.Set(k, v) end
			end
			if old or type(pos) ~= "table" or type(pos[1]) ~= "number" or type(pos[2]) ~= "number" then return end
			local cap
			local GFr = ns.UI and ns.UI.GuideFrame
			if GFr and type(GFr.CapHeight) == "function" then
				local ok, c = pcall(GFr.CapHeight)
				if ok and type(c) == "number" then cap = c end
			end
			if not cap then
				local sc = tonumber(ns.Get("ui.scale")) or 1
				if sc <= 0 then sc = 1 end
				cap = UIParent:GetHeight() * (tonumber(ns.Get("ui.maxHeight")) or 0.5) / sc
			end
			ns.Set("ui.pos", { pos[1], math.max(130, pos[2] - cap) })
		end
		for _, stand in ipairs({ { 1, LOOK }, { 2, LOOK_2 }, { 3, LOOK_3 }, { 4, LOOK_4 }, { 5, stand5 }, { 6, LOOK_6 }, { 7, LOOK_7 } }) do
			if have < stand[1] then
				if type(stand[2]) == "function" then
					pcall(stand[2])
				else
					for k, v in pairs(stand[2]) do
						if ns.Get(k) ~= v then pcall(ns.Set, k, v) end
					end
				end
			end
		end
		acc.look[name] = LOOK_VERSION
	end
end

-- Zwei Rahmen im Polestar-Fenster (1.13.0): AUFGABE um die Schrittkarte, WEG um die folgenden Teile.
-- Polestar bleibt unveraendert; wir haengen uns hinter sein GF.Layout und zeichnen die Rahmen an seine Teile.
-- Alles an einer Tabelle (Datei an der Grenze von 200 lokalen Namen). K = Mase und Farben.
local Bloecke = {
	K = {
		fill = { 0.31, 0.38, 0.47, 0.13 },   -- Flaeche hinter den Teilen
		line = { 0.29, 0.33, 0.41, 0.9 },    -- Linien
		plate = { 0.12, 0.13, 0.16, 0.85 },  -- Plaettchen hinter der Ueberschrift
		title = { 1, 0.82, 0 },              -- Schriftfarbe der Ueberschrift
		titleSize = 9,
		lineWidth = 1,                       -- Pixel
		levelAbove = 20,                     -- Linien liegen ueber den Teilen
		titleX = 10,                         -- Abstand der Ueberschrift vom linken Rand
		plateSide = 3,                       -- Plaettchen je Seite breiter als der Text
		plateRise = 1,                       -- Plaettchen oben und unten hoeher
		air = 4,                             -- Luft zwischen Linie und Plaettchen
		taskTL = { 2, -5 }, taskBR = { -2, 1 },
		wayTL = { 2, -2 }, wayBR = { -2, 1 },
	},
	PARTS = { "journey", "here", "after", "along", "upnext" },
	boxes = {},
}

-- Polestars Leiste (Fortschritt, Schrittanzeige, Reiter) im durchsichtigen Stil (1.14.0, Jus Wunsch):
-- ausserhalb von Instanzen immer zeigen (ui.barShown an), in Dungeon und Schlachtzug wie Polestar sie
-- sonst zeigt, nur unter der Maus (ui.barShown aus). Laeuft beim Betreten jedes Gebiets und nach jedem
-- Profilwechsel; mit JuPolestar (Original) nicht.
function Bloecke.leiste()
	local ns = Polestar
	if not (ns and ns.Get and ns.Set) or originalActive() then return end
	local _, typ = IsInInstance()
	local want = not (typ == "party" or typ == "raid")
	if ns.Get("ui.barShown") ~= want then pcall(ns.Set, "ui.barShown", want) end
end

function Bloecke.px(t, w, h)
	if PixelUtil then
		-- mindestens ein Bildpunkt, sonst verschwindet die Linie bei kleiner Skalierung
		if w and PixelUtil.SetWidth then PixelUtil.SetWidth(t, w, 1) end
		if h and PixelUtil.SetHeight then PixelUtil.SetHeight(t, h, 1) end
	else
		if w then t:SetWidth(w) end
		if h then t:SetHeight(h) end
	end
end

-- Baut einen Rahmen (Flaeche + Linien + Ueberschrift) als Kinder von body.
function Bloecke.make(body, text)
	local K = Bloecke.K
	local box = { body = body }
	box.fill = CreateFrame("Frame", nil, body)
	box.fill:SetFrameLevel(body:GetFrameLevel())
	local bg = box.fill:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(box.fill)
	bg:SetColorTexture(K.fill[1], K.fill[2], K.fill[3], K.fill[4])
	local L = CreateFrame("Frame", nil, body)
	box.lines = L
	L:SetFrameLevel(body:GetFrameLevel() + K.levelAbove)
	L:SetAllPoints(box.fill)
	local function line()
		local t = L:CreateTexture(nil, "ARTWORK")
		t:SetColorTexture(K.line[1], K.line[2], K.line[3], K.line[4])
		return t
	end
	local lw = K.lineWidth
	local left, right, bottom, topL, topR = line(), line(), line(), line(), line()
	left:SetPoint("TOPLEFT", L, "TOPLEFT", 0, 0); left:SetPoint("BOTTOMLEFT", L, "BOTTOMLEFT", 0, 0); Bloecke.px(left, lw)
	right:SetPoint("TOPRIGHT", L, "TOPRIGHT", 0, 0); right:SetPoint("BOTTOMRIGHT", L, "BOTTOMRIGHT", 0, 0); Bloecke.px(right, lw)
	bottom:SetPoint("BOTTOMLEFT", L, "BOTTOMLEFT", 0, 0); bottom:SetPoint("BOTTOMRIGHT", L, "BOTTOMRIGHT", 0, 0); Bloecke.px(bottom, nil, lw)
	local fs = L:CreateFontString(nil, "OVERLAY")
	fs:SetFont(STANDARD_TEXT_FONT, K.titleSize, "") -- Flags immer mitgeben, wie Polestar (UI\GameMenu.lua:263); neuere Clients verlangen sie
	fs:SetTextColor(K.title[1], K.title[2], K.title[3])
	fs:SetText(text)
	fs:SetPoint("LEFT", L, "TOPLEFT", K.titleX, 0)
	local w = fs:GetStringWidth() or 0
	local h = (fs.GetStringHeight and fs:GetStringHeight()) or K.titleSize
	if not h or h <= 0 then h = K.titleSize end
	local plate = L:CreateTexture(nil, "ARTWORK", nil, 1)
	plate:SetColorTexture(K.plate[1], K.plate[2], K.plate[3], K.plate[4])
	plate:SetPoint("CENTER", fs, "CENTER", 0, 0)
	plate:SetSize(w + 2 * K.plateSide, h + 2 * K.plateRise)
	-- Oben in zwei Stuecken, Luecke fuer das Plaettchen samt Luft
	local gapL = K.titleX - K.plateSide - K.air
	local gapR = K.titleX + w + K.plateSide + K.air
	topL:SetPoint("TOPLEFT", L, "TOPLEFT", 0, 0); topL:SetPoint("TOPRIGHT", L, "TOPLEFT", math.max(0, gapL), 0); Bloecke.px(topL, nil, lw)
	topR:SetPoint("TOPLEFT", L, "TOPLEFT", gapR, 0); topR:SetPoint("TOPRIGHT", L, "TOPRIGHT", 0, 0); Bloecke.px(topR, nil, lw)
	return box
end

function Bloecke.hide(box)
	if box then box.fill:Hide(); box.lines:Hide() end
end

function Bloecke.hideAll()
	for _, b in pairs(Bloecke.boxes) do Bloecke.hide(b) end
end

-- Haengt den Rahmen von first/TOPLEFT bis last/BOTTOMRIGHT auf.
function Bloecke.place(box, first, tl, last, br)
	box.fill:ClearAllPoints()
	box.fill:SetPoint("TOPLEFT", first, "TOPLEFT", tl[1], tl[2])
	box.fill:SetPoint("BOTTOMRIGHT", last, "BOTTOMRIGHT", br[1], br[2])
	box.fill:Show(); box.lines:Show()
end

function Bloecke.onBody(f, body)
	if not (f and f.IsShown and f:IsShown() and f.GetPoint) then return false end
	local _, rel = f:GetPoint(1)
	return rel == body
end

function Bloecke.run()
	local K, ns = Bloecke.K, Polestar
	local GF = ns and ns.UI and ns.UI.GuideFrame
	local parts = GF and GF.parts
	local body = parts and parts.body
	if not body then return end
	for key, text in pairs({ task = "AUFGABE", way = "WEG" }) do
		local b = Bloecke.boxes[key]
		if not b or b.body ~= body then
			Bloecke.hide(b)
			Bloecke.boxes[key] = Bloecke.make(body, text)
		end
	end
	local task, way = Bloecke.boxes.task, Bloecke.boxes.way
	if (ns.Get and (ns.Get("ui.compact") or ns.Get("ui.minimal"))) or not Bloecke.onBody(parts.card, body) then
		Bloecke.hideAll()
		return
	end
	Bloecke.place(task, parts.card, K.taskTL, parts.card, K.taskBR)
	local first, last
	for _, name in ipairs(Bloecke.PARTS) do
		local f = parts[name]
		if Bloecke.onBody(f, body) then first = first or f; last = f end
	end
	if first then Bloecke.place(way, first, K.wayTL, last, K.wayBR) else Bloecke.hide(way) end
end

function Bloecke.refresh()
	pcall(Bloecke.run)
end

-- Haken auf Polestars GF.Layout; wird die Funktion ersetzt, neu haken.
function Bloecke.install()
	pcall(function()
		local GF = Polestar and Polestar.UI and Polestar.UI.GuideFrame
		if not (GF and hooksecurefunc and type(GF.Layout) == "function") then return end
		if Bloecke.hooked ~= GF.Layout then
			hooksecurefunc(GF, "Layout", Bloecke.refresh)
			Bloecke.hooked = GF.Layout
		end
	end)
	Bloecke.refresh()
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

-- Spezialisierung automatisch (Einstellung specAuto): Polestar bewertet Ausruestung und waehlt Talente nach dem Baum mit den
-- meisten Punkten, wenn gear.spec.<KLASSE> und die Talentwahl auf "auto" stehen. Der SoftGuider stellt beides einmal auf
-- "auto" (Merker je Profil und Klasse im Konto, je Charakter fuer die Talente), zeigt die erkannte Spezialisierung im Chat
-- und fasst danach nichts mehr an. Ausgeschaltet aendert er nichts und nimmt nichts zurueck.
local Spec = {}

function Spec.char()
	SarevocSoftGuiderCharDB = type(SarevocSoftGuiderCharDB) == "table" and SarevocSoftGuiderCharDB or {}
	return SarevocSoftGuiderCharDB
end

function Spec.class()
	local _, file = UnitClass("player")
	return file
end

-- Spezialisierung aus den Talentreitern: der mit den meisten Punkten. Alte und neue Rueckgabeform von GetTalentTabInfo.
function Spec.tabs()
	if not (GetNumTalentTabs and GetTalentTabInfo) then return nil end
	local bestName, bestPoints
	for i = 1, GetNumTalentTabs() or 0 do
		local r1, r2, r3, r4, r5 = GetTalentTabInfo(i)
		local name, points
		if type(r1) == "number" then name, points = r2, r5 else name, points = r1, r3 end
		if type(name) == "string" and (tonumber(points) or 0) > (bestPoints or 0) then bestName, bestPoints = name, tonumber(points) end
	end
	return bestName
end

-- -> Schluessel, Name der Spezialisierung (oder nil, solange keine Punkte vergeben sind).
function Spec.detect()
	local G = Polestar and Polestar.Gear
	if G and G.GetSpec then
		local ok, key, label, source = pcall(G.GetSpec)
		if ok and key and source ~= "default" then
			local L = Polestar.L
			local name = label
			if L and type(label) == "string" then
				local okL, t = pcall(function() return L[label] end)
				if okL and type(t) == "string" then name = t end
			end
			return tostring(key), name or tostring(key)
		end
	end
	local tab = Spec.tabs()
	if tab then return "tab:" .. tab, tab end
	return nil
end

function Spec.apply()
	if not S().specAuto then return end
	local ns, P = Polestar, Polestar and Polestar.Profiles
	if not (ns and ns.Set and ns.Get and P and P.Active) then return end
	local class, name = Spec.class(), P.Active()
	if class and name then
		local acc = acct()
		acc.specAuto = type(acc.specAuto) == "table" and acc.specAuto or {}
		local mark = name .. ":" .. class
		if not acc.specAuto[mark] then
			local k = "gear.spec." .. class
			if ns.Get(k) ~= "auto" then pcall(ns.Set, k, "auto") end
			acc.specAuto[mark] = true
		end
	end
	local d = Spec.char()
	local T = ns.Talents
	if not d.talentAuto and T and T.Choice and T.Choose then
		local ok, choice = pcall(T.Choice)
		if ok then
			if choice ~= "auto" then pcall(T.Choose, "auto") end
			d.talentAuto = true
		end
	end
end

-- Meldet die erkannte Spezialisierung einmal, wenn sie sich geaendert hat.
local specQueued
function Spec.notice()
	specQueued = false
	if originalActive() or not S().specAuto then return end
	local key, name = Spec.detect()
	if not key then return end
	local d = Spec.char()
	if d.lastSpec == key then return end
	d.lastSpec = key
	local class = UnitClass("player") or "?"
	say("important", "Erkannt: " .. class .. ", " .. name .. " - Polestar richtet Ausrüstung und Talente danach.")
end

function Spec.later(delay)
	if specQueued then return end
	specQueued = true
	C_Timer.After(delay or 1.5, Spec.notice)
end

local specEvents = CreateFrame("Frame")
for _, ev in ipairs({ "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED" }) do
	pcall(specEvents.RegisterEvent, specEvents, ev)
end
specEvents:SetScript("OnEvent", function() Spec.later(1.5) end)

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
			Bloecke.leiste()
			return
		end
	end
	if P.Active() ~= name then P.Switch(name) end
	applyLook()
	Bloecke.leiste()
	applySetup()
	Spec.apply()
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
	d.dungeonDone = type(d.dungeonDone) == "table" and d.dungeonDone or {}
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
-- Fuer andere Addons: ist diese Quest abgebrochen oder als wiederholbar erledigt gemerkt? Der zweite Name bleibt fuer
-- Erweiterungen, die noch unter dem Namen der frueheren privaten Fassung fragen; er wird nur gesetzt, wenn er frei ist.
SarevocSoftGuider_Hidden = hidden
if JuPolestar_Hidden == nil then JuPolestar_Hidden = hidden end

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
		Bloecke.leiste()
		if autoCheckZone and col().autoCheck then C_Timer.After(2, autoCheckZone) end
	elseif event == "PLAYER_ENTERING_WORLD" then
		-- auch nach jedem Ladebildschirm (in und aus Dungeons); kein schedule, das macht PLAYER_LOGIN
		Bloecke.leiste()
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
	"ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD" }) do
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

-- Der Polestar-Schritt einer Quest im Log (Ziele, dann Abgabe), `lead` steht vor seiner Notiz; nil, wenn er sich nicht bauen laesst.
local function questLogStep(q, Lk, from, lead)
	if not Lk.QuestStep then return nil end
	local ok, step = pcall(Lk.QuestStep, q, from)
	if ok and type(step) == "table" and type(step.goals) == "table" then
		step.note = lead .. (step.note and (" " .. step.note) or "")
		return step
	end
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
			local step = questLogStep(q, Lk, from, "Schon im Questlog.")
			if step then
				local x, y = logAnchor(step, id, map, K)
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

---------------------------------------------------------------------------
-- Dungeon-Vorquests: Quests vor der Questkette einer Dungeon-Quest, die Polestars "Zum Dungeon" auslaesst, weil
-- sie echte Ziele haben. Polestars Dungeon-Seiten nennen je Dungeon-Quest die Kette (chain); hier wird geprueft,
-- welches Glied der Kette als Naechstes dran ist. Je Charakter kann ein Dungeon als erledigt gelten
-- (SarevocSoftGuiderCharDB.dungeonDone), dann zaehlt er nicht mehr.
---------------------------------------------------------------------------

-- Eigene Mindeststufen statt Polestars Wert (Polestars Daten bleiben unveraendert). Versunkener Tempel: Polestar
-- 50-60 (Untergrenze 52,2); hier ab 45, damit er frueher in der Liste steht.
local DUNGEON_MIN = { ["sunken-temple"] = 45 }
local function dungeonLow(d) return DUNGEON_MIN[d.key] or d.minLevel end
local function dungeonFloor(d) return DUNGEON_MIN[d.key] or d.floor or d.minLevel end

-- Die Dungeons, die das Dungeon-Fenster zeigt (und die der Gebiet-Reiter fuer Vorquests ansieht): brauchbare,
-- die zur Stufe passen oder darueber liegen, dazu die gewaehlten; ohne Raids und Hauptstaedte des Feindes.
-- Gibt zurueck: passende, ueber der Stufe (beide ungeordnet) und je Schluessel die beste Stufe.
local function dungeonCandidates(p)
	local ns = Polestar
	local Dg = ns and ns.Dungeons
	local DS = ns and ns.UI and ns.UI.DungeonsSection
	local list, higher, bestOf, lower = {}, {}, {}, {}
	if not (Dg and Dg.List and DS and DS.Choice and DS.Choice.has) then return list, higher, bestOf, lower end
	local lvl, side = p.level, p.code
	for _, d in ipairs(Dg.List() or {}) do
		local usable = d.kind ~= "raid" and d.minLevel and not (Dg.EnemyCapital and Dg.EnemyCapital(d.key, side))
		local fits = usable and lvl >= dungeonFloor(d) and lvl <= (d.maxLevel or d.minLevel)
		-- Ueber der Stufe (wer von Staerkeren mitgenommen wird): eigene Gruppe unten.
		local above = usable and not fits and lvl < dungeonFloor(d)
		-- Unter der Stufe: letzte Gruppe, nur wer nicht ohnehin gewaehlt ist (der steht oben bei den passenden).
		local below = usable and not fits and not above and not DS.Choice.has(d.key)
		if fits or above or below or DS.Choice.has(d.key) then
			-- Eigene Tabelle: Polestars Dungeon-Eintraege bleiben unveraendert.
			bestOf[d.key] = (Dg.BestAt and Dg.BestAt(d.key)) or d.minLevel
			if above then higher[#higher + 1] = d
			elseif below then lower[#lower + 1] = d
			else list[#list + 1] = d end
		end
	end
	return list, higher, bestOf, lower
end

-- Find steht ab 1.10.0 hier oben (frueher vor der Suche), weil der feste Weg (Find.lock*) auch von den frueheren Teilen
-- der Datei aus geloescht und abgefragt wird (openZone, setMode, checkZone, goDungeon ...).
local Find = { mem = {}, version = "1.1.16", A = (select(2, ...) or {}).Ausruestung, B = (select(2, ...) or {}).Beute,
	-- V fehlt, wenn das echte Forever Leveling BiS rechnet, und nach einem Update bis zum Neustart (S nicht geladen)
	V = (select(2, ...) or {}).Skillung and (select(2, ...) or {}).Bewertung, S = (select(2, ...) or {}).Skillung,
	P = (select(2, ...) or {}).Preise, G = (select(2, ...) or {}).Gold }
local focus = {} -- Questie-Fokus und Hilfen der Vorquest-Reiter; hier oben, weil prequestGuide sie braucht
local Hand = {} -- Abgaberunde (Planer sghandin); der Code steht vor Find.BTN, hier oben, weil openZone und activeTask sie brauchen

-- Je Dungeon die Quests mit Kette, fuer die Sitzung gemerkt (Polestar entschluesselt nur eine Seite auf einmal).
-- { { id, title, faction, chain = { ids } } ... }; leer, solange Polestars Dungeon-Teil nicht geladen ist.
-- Feld .innen der Liste: { [id] = true } fuer Seitenquests, die IM Dungeon beginnen (start.inside; ein Gegenstand, der
-- im Dungeon faellt, fuehrt inside=false, ist aber draussen nie zu bekommen: start.kind "item" zaehlt auch).
local prequestCache = {}
focus.prequestMarks = {} -- Kettenglied-id -> { key, quest }: fuer das Dungeon-Zeichen (Bloecke.vorquestZeichen)
focus.prequestLevel = {} -- Kettenglied-id -> Mindeststufe des Dungeons, dessen Eintrag in prequestMarks steht
local function prequestData(key)
	local cached = prequestCache[key]
	if cached then return cached end
	local Dg = Polestar and Polestar.Dungeons
	if not (Dg and Dg.Load and Dg.Quests and Dg.Load()) then return {} end
	local out = { innen = {} }
	local ok, quests = pcall(Dg.Quests, key)
	if not ok then return {} end
	local okd, dd = pcall(Dg.Get or function() end, key)
	local lvl = okd and type(dd) == "table" and tonumber(dd.minLevel) or 999
	for _, pq in ipairs(type(quests) == "table" and quests or {}) do
		local st = pq.start
		if type(st) == "table" and (st.inside == true or st.kind == "item") then out.innen[pq.id] = true end
		if type(pq.chain) == "table" and #pq.chain > 0 then
			local chain = {}
			for i, id in ipairs(pq.chain) do
				chain[i] = id
				-- Dungeon-Zeichen (1.15.0): jedes Kettenglied merkt sich seinen Dungeon (bei mehreren den mit der
				-- niedrigeren Mindeststufe, wie Polestars Regel).
				if type(id) == "number" and (not focus.prequestMarks[id] or lvl < (focus.prequestLevel[id] or 999)) then
					focus.prequestMarks[id] = { key = key, quest = pq.id }
					focus.prequestLevel[id] = lvl
				end
			end
			out[#out + 1] = { id = pq.id, title = pq.title, faction = pq.faction, chain = chain }
		end
	end
	prequestCache[key] = out
	pcall(Bloecke.vorquestZeichen) -- falls Polestars Dungeon-Teil beim Einloggen noch nicht da war
	return out
end

-- Dungeon-Zeichen (1.15.0): Jede Quest einer Vorquest-Kette zeigt wie die Dungeon-Quests das Dungeon-Portal des Spiels
-- (Atlas "Dungeon") hinter dem Namen, Polestars Tooltipzeile sagt wofuer. Polestars eigenes Zeichen (der Bogen) wird
-- ebenfalls zum Portal, damit es nur ein Zeichen gibt. Haengt sich in Polestars Dungeons.QuestMark/MarkAfter/MarkTooltip
-- (Dungeons/Mark.lua); die Zeilen der Planer-Reiter fragen MarkAfter ueber UI.GoalLine selbst. Einmalig, mit JuPolestar nicht.
-- Unser Teil laeuft unter pcall: bei jedem Fehler gilt Polestars Ergebnis.
-- Groesse 22 seit 1.15.1: mit 14 ging das Portal neben der Schrift unter (Ju hat es im Spiel nicht gesehen).
Bloecke.PORTAL = "|A:Dungeon:22:22|a"
function Bloecke.portalDa()
	local ok, info = pcall(function() return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("Dungeon") end)
	return ok and info and true or false
end
function Bloecke.vorquestZeichen()
	if Bloecke.zeichenAn or originalActive() then return end
	local Dg = Polestar and Polestar.Dungeons
	if not (Dg and type(Dg.QuestMark) == "function" and type(Dg.MarkAfter) == "function" and type(Dg.MarkTooltip) == "function") then return end
	Bloecke.zeichenAn = true
	local origMark, origAfter, origTip = Dg.QuestMark, Dg.MarkAfter, Dg.MarkTooltip
	function Dg.QuestMark(id)
		local m = origMark(id)
		if m then return m end
		local ok, mine = pcall(function() return focus.prequestMarks[id] end)
		return ok and mine or nil
	end
	function Dg.MarkAfter(id)
		local r = origAfter(id)
		local ok, res = pcall(function()
			if type(r) == "string" and r ~= "" and Bloecke.portalDa() then return " " .. Bloecke.PORTAL end
			return r
		end)
		if ok then return res end
		return r
	end
	function Dg.MarkTooltip(id)
		local r = origTip(id)
		local ok, res = pcall(function()
			if type(r) == "string" and Bloecke.portalDa() then
				local rest = r:gsub("^|T.-|t", "", 1)
				if rest ~= r then return Bloecke.PORTAL .. rest end
			end
			return r
		end)
		if ok then return res end
		return r
	end
end

-- Die offenen Vorquests fuer die Dungeons `keys` (erledigt markierte zaehlen nicht). Je Dungeon-Quest mit Kette
-- das erste Glied, das noch zu tun ist: im Log ("log"), annehmbar ("take") oder erst ab hoeherer Stufe ("later").
-- Gleiche Glieder mehrerer Dungeons stehen einmal da. Gibt zurueck: Liste { id, quest, state, targets = { { title,
-- dungeonKey, dungeonName } } } und je Dungeon-Schluessel die Zahl der Eintraege.
local NOT_YOURS = { faction = true, race = true, class = true, profession = true }
local function dungeonPrequests(keys, p)
	local ns = Polestar
	local C, Lk, K, Dg = ns and ns.Codex, ns and ns.Lookup, ns and ns.Compat, ns and ns.Dungeons
	local out, counts, byId = {}, {}, {}
	if not (C and Lk and K and Dg and Lk.QuestBlock and K.IsQuestCompleted and K.IsOnQuest) then return out, counts end
	local done = db().dungeonDone
	for _, key in ipairs(keys) do
		if not done[key] then
			local d = Dg.Get and Dg.Get(key)
			local dname = d and d.name or key
			local pdata = prequestData(key)
			local innen = pdata.innen or {}
			for _, pq in ipairs(pdata) do
				local target = C.Quest(pq.id)
				-- Wie Polestars Abholplan (Pickup.lua NOT_YOURS): nur Fraktion, Volk, Klasse und Beruf sperren. Eine
				-- Dungeon-Quest ueber der eigenen Stufe zaehlt, sonst fehlen genau ihre Vorquests (Versunkener Tempel).
				if target and not NOT_YOURS[Lk.QuestBlock(target, p) or ""] and not K.IsQuestCompleted(pq.id)
					and not K.IsOnQuest(pq.id) and not hidden(pq.id) then
					for _, cid in ipairs(pq.chain) do
						local crec = C.Quest(cid)
						-- Die Stufe sperrt hier nicht (QuestBlock meldet "level"): zu hohe Glieder sind "later".
						local why = crec and Lk.QuestBlock(crec, p)
						local state
						if not crec or (why and why ~= "level") or K.IsQuestCompleted(cid) then
							state = nil
						elseif innen[cid] then
							-- Das naechste offene Glied beginnt im Dungeon: vor dem Dungeon ist hier nichts zu tun.
							break
						elseif K.IsOnQuest(cid) then
							state = "log"
						elseif hidden(cid) then
							break
						elseif prereqsDone(crec, K) then
							state = (crec.minLevel or 1) <= p.level and "take" or "later"
						end
						if state then
							local e = byId[cid]
							if not e then
								e = { id = cid, quest = crec, state = state, targets = {}, keys = {} }
								byId[cid] = e
								out[#out + 1] = e
							end
							local dupe = false
							for _, t in ipairs(e.targets) do
								if t.dungeonKey == key and t.title == (pq.title or target.title) then dupe = true end
							end
							if not dupe then
								e.targets[#e.targets + 1] = { title = pq.title or target.title or "?", dungeonKey = key, dungeonName = dname }
							end
							if not e.keys[key] then
								e.keys[key] = true
								counts[key] = (counts[key] or 0) + 1
							end
							break
						end
					end
				end
			end
		end
	end
	return out, counts
end

-- "Vorquest für "Titel" (Dungeon), "Titel" (Dungeon)." fuer die Notiz eines Schritts.
local function prequestLine(e)
	local parts = {}
	for _, t in ipairs(e.targets) do
		parts[#parts + 1] = "\"" .. t.title .. "\" (" .. t.dungeonName .. ")"
	end
	if e.dungeonQuest then return "Dungeon-Quest annehmen: " .. table.concat(parts, ", ") .. "." end
	return "Vorquest für " .. table.concat(parts, ", ") .. "."
end

-- Zustand je Dungeon fuer den Vorquest-Reiter: "open" (Vorquests offen), "take" (Kette fertig, Dungeon-Quest
-- noch abzuholen), "later" (Dungeon-Quest erst ab hoeherer Stufe), "ready" (Dungeon-Quests im Log), sonst nil.
-- Gibt zurueck: { [key] = { name, state, takes = { quest }, laters = { quest } } }. Meldet beim Wechsel einmal:
-- open -> take "Vorquests erledigt", open/take -> ready "bereit". Der erste Blick auf einen Dungeon merkt sich
-- nur (Einloggen, Neuladen, Reiter oeffnen); focus.preState = {} setzt das zurueck.
focus.preState = {}
function focus.preNotice(text)
	if RaidNotice_AddMessage and RaidWarningFrame then
		pcall(RaidNotice_AddMessage, RaidWarningFrame, text, { r = 0.25, g = 1.0, b = 0.35 })
	end
	if PlaySound and SOUNDKIT and SOUNDKIT.READY_CHECK then pcall(PlaySound, SOUNDKIT.READY_CHECK) end
	say("important", text)
end

function focus.prequestStates(keys, p)
	local ns = Polestar
	local C, Lk, K, Dg = ns and ns.Codex, ns and ns.Lookup, ns and ns.Compat, ns and ns.Dungeons
	local res = {}
	if not (C and Lk and K and Dg and Lk.QuestBlock and K.IsQuestCompleted and K.IsOnQuest) then return res end
	local _, counts = dungeonPrequests(keys, p)
	local done = db().dungeonDone
	for _, key in ipairs(keys) do
		if not done[key] then
			local d = Dg.Get and Dg.Get(key)
			local r = { name = d and d.name or key, takes = {}, laters = {} }
			local logs = 0
			if (counts[key] or 0) > 0 then
				r.state = "open"
			else
				for _, pq in ipairs(prequestData(key)) do
					local target = C.Quest(pq.id)
					if target and not NOT_YOURS[Lk.QuestBlock(target, p) or ""] and not hidden(pq.id)
						and not K.IsQuestCompleted(pq.id) then
						if K.IsOnQuest(pq.id) then
							logs = logs + 1
						elseif prereqsDone(target, K) then
							local list = (target.minLevel or 1) <= p.level and r.takes or r.laters
							list[#list + 1] = target
						end
					end
				end
				if #r.takes > 0 then r.state = "take"
				elseif #r.laters > 0 then r.state = "later"
				elseif logs > 0 then r.state = "ready" end
			end
			local prev = focus.preState[key]
			focus.preState[key] = r.state or "none"
			if prev == "open" and r.state == "take" then
				focus.preNotice("Vorquests erledigt: " .. r.name .. " - Dungeon-Quest abholen")
			elseif (prev == "open" or prev == "take") and r.state == "ready" then
				focus.preNotice(r.name .. " bereit - du kannst loslegen")
			end
			res[key] = r
		end
	end
	return res
end

-- Planer "sgprequest": ein Reiter mit den offenen Vorquests der Dungeons in `arg` (Schluessel, mit "," verbunden).
-- Annehmbare nach Questgeber (Geber im Gebiet des Spielers zuerst, nach Naehe), Quests im Log je ein Schritt,
-- Quests ab hoeherer Stufe nur als Hinweis.
local function prequestGuide(arg)
	local ns = Polestar
	local C, Lk, K, Dg = ns and ns.Codex, ns and ns.Lookup, ns and ns.Compat, ns and ns.Dungeons
	if not (C and Lk and K and Dg and Lk.PlayerInfo and Lk.SideOK) then return nil, "missing" end
	local keys = {}
	for k in tostring(arg or ""):gmatch("[^,]+") do keys[#keys + 1] = k end
	if #keys == 0 then return nil, "unknown" end
	local p = Lk.PlayerInfo()
	local entries = dungeonPrequests(keys, p)
	-- Ende der Kette: je Dungeon die Dungeon-Quest selbst (abholen, ab Stufe N) und, wenn alles im Log ist, "Bereit".
	local states = focus.prequestStates(keys, p)
	local readyKeys = {}
	for _, key in ipairs(keys) do
		local r = states[key]
		if r then
			for _, target in ipairs(r.takes) do
				entries[#entries + 1] = { id = target.id, quest = target, state = "take", dungeonQuest = true,
					targets = { { title = target.title or "?", dungeonKey = key, dungeonName = r.name } } }
			end
			for _, target in ipairs(r.laters) do
				entries[#entries + 1] = { id = target.id, quest = target, state = "later", dungeonQuest = true,
					targets = { { title = target.title or "?", dungeonKey = key, dungeonName = r.name } } }
			end
			if r.state == "ready" then readyKeys[#readyKeys + 1] = key end
		end
	end
	local zone = K.GetUnitZone and K.GetUnitZone("player") or nil
	local givers, list, logs, later = {}, {}, {}, {}
	for _, e in ipairs(entries) do
		if e.state == "take" then
			local g = zone and giverIn(e.quest, zone, C, Lk, p) or nil
			if not g then g = giverAnywhere(e.quest, C, Lk, p) end
			if g then
				local ge = givers[g.npc]
				if not ge then
					ge = g
					ge.entries = {}
					givers[g.npc] = ge
					list[#list + 1] = ge
				end
				ge.entries[#ge.entries + 1] = e
			end
		elseif e.state == "log" then
			logs[#logs + 1] = e
		else
			later[#later + 1] = e
		end
	end
	-- Reihenfolge: Geber im Gebiet des Spielers zuerst (nach Naehe), dann die anderen nach Gebietsname.
	local inside, away = {}, {}
	for _, ge in ipairs(list) do
		if zone and ge.map == zone then inside[#inside + 1] = ge else away[#away + 1] = ge end
	end
	local mapName = function(m) return K.MapName and K.MapName(m) or tostring(m) end
	table.sort(away, function(a, b)
		local na, nb = mapName(a.map), mapName(b.map)
		if na ~= nb then return na < nb end
		return tostring(a.name) < tostring(b.name)
	end)
	local from
	local route = {}
	if #inside > 0 then
		table.sort(inside, function(a, b) return #a.entries > #b.entries end)
		local cx, cy
		if K.GetPlayerMapPosition then
			local _, px, py = K.GetPlayerMapPosition()
			if px and py then
				cx, cy = px, py
				from = { map = zone, x = px, y = py }
			end
		end
		if not cx then cx, cy = inside[1].x, inside[1].y end
		takeNearest(inside, route, cx, cy)
	elseif zone and K.GetPlayerMapPosition then
		local _, px, py = K.GetPlayerMapPosition()
		if px and py then from = { map = zone, x = px, y = py } end
	end
	for _, ge in ipairs(away) do
		if #route < MAX_STOPS then route[#route + 1] = ge end
	end
	local steps = {}
	for _, ge in ipairs(route) do
		local goals, levels, lines = {}, {}, {}
		for _, e in ipairs(ge.entries) do
			local q = e.quest
			goals[#goals + 1] = { t = "accept", quest = q.id, title = q.title, npc = ge.npc, npcName = ge.name,
				map = ge.map, x = ge.x, y = ge.y, f = ge.f, minLevel = q.minLevel }
			levels[#levels + 1] = tostring(q.level or "?")
			lines[#lines + 1] = prequestLine(e)
		end
		local where = (zone and ge.map ~= zone) and ("Steht in " .. mapName(ge.map) .. ". ") or ""
		steps[#steps + 1] = { title = ge.name or "Questgeber",
			note = where .. table.concat(lines, " ") .. " Stufe " .. table.concat(levels, ", ")
				.. ".",
			goals = goals }
	end
	for _, e in ipairs(logs) do
		local step = questLogStep(e.quest, Lk, from, "Im Questlog - " .. prequestLine(e))
		if step then steps[#steps + 1] = step end
	end
	for _, key in ipairs(readyKeys) do
		local name = states[key].name
		local note = "Alle Vorquests erledigt, die Dungeon-Quests sind im Log - du kannst loslegen."
		local goal = { t = "note", text = note }
		if Dg.Entrance then
			local okE, em, ex, ey, ef = pcall(Dg.Entrance, key)
			if okE and em and ex and ey then
				goal = { t = "goto", text = name, map = em, x = ex, y = ey, f = ef == "e" and "e" or nil }
			end
		end
		steps[#steps + 1] = { title = "Bereit: " .. name, note = note, goals = { goal } }
	end
	if #later > 0 then
		local names = {}
		for _, e in ipairs(later) do
			names[#names + 1] = (e.quest.title or "?") .. " (ab Stufe " .. tostring(e.quest.minLevel or "?") .. ")"
		end
		local hint = "Später: " .. table.concat(names, ", ") .. "."
		if steps[1] then
			steps[1].note = (steps[1].note and (steps[1].note .. " ") or "") .. hint
		else
			say("all", "Vorquests, die noch Stufe brauchen: " .. table.concat(names, ", ") .. ".")
		end
	end
	if #steps == 0 then return nil, "noguide" end
	local title
	if #keys == 1 then
		local d = Dg.Get and Dg.Get(keys[1])
		title = "Vorquests: " .. (d and d.name or keys[1])
	else
		title = "Vorquests: " .. #keys .. " Dungeons"
	end
	return { title = title, steps = steps }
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
	-- Vorquests fuer Dungeons: Geber in diesem Gebiet, auch ueber der ueblichen Stufengrenze. Geht etwas schief,
	-- bleibt der Gebiet-Reiter ohne sie.
	if S().prequestZone then
		local okPre, errPre = pcall(function()
			local Dg = ns.Dungeons
			if not (Dg and Dg.Load and Dg.Load()) then return end
			local dl, dh = dungeonCandidates(p)
			local keys = {}
			for _, d in ipairs(dl) do keys[#keys + 1] = d.key end
			for _, d in ipairs(dh) do keys[#keys + 1] = d.key end
			for _, pe in ipairs(dungeonPrequests(keys, p)) do
				if pe.state == "take" then
					local q = pe.quest
					local g = giverIn(q, map, C, Lk, p)
					if g then
						local e = givers[g.npc]
						if not e then
							e = g
							e.quests = {}
							givers[g.npc] = e
							list[#list + 1] = e
						end
						local have = false
						for _, o in ipairs(e.quests) do
							if o.id == q.id then have = true; break end
						end
						if not have then e.quests[#e.quests + 1] = q end
						-- Den Hinweis auch, wenn die Quest ohnehin im Reiter stand.
						e.preFor = e.preFor or {}
						for _, t in ipairs(pe.targets) do
							local known = false
							for _, n in ipairs(e.preFor) do
								if n == t.dungeonName then known = true; break end
							end
							if not known then e.preFor[#e.preFor + 1] = t.dungeonName end
						end
					end
				end
			end
		end)
		if not okPre then say("all", "Dungeon-Vorquests im Gebiet übersprungen: " .. tostring(errPre)) end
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
			local pre = e.preFor and (" Vorquest für " .. table.concat(e.preFor, ", ") .. ".") or ""
			steps[#steps + 1] = { title = e.name or "Questgeber",
				note = where .. lead .. table.concat(levels, ", ") .. "." .. pre,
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
	-- Reiter des Suchfelds sind keine Polestar-Route: sonst hielte "Gebiet pruefen" das Gebiet fuer belegt.
	if gid:sub(1, 14) == "lookup/sgfind/" or gid:sub(1, 12) == "lookup/zone/" or gid:sub(1, 13) == "lookup/quest/"
		or gid:sub(1, 16) == "lookup/sghandin/" then return nil end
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

-- (focus: Questie-Fokus, deklariert vor prequestData, weil openZone den Fokus-Reiter schont und prequestGuide ihn nutzt)

-- Vorquest-Modus: gilt, bis der Spieler ihn selbst beendet (Gebiet, Solo, Gruppe, Dungeon, Reiter zu).
-- Hilfsfunktionen haengen an focus (die Hauptdatei hat fast 200 locals). prequestGid gibt die Reiter-Kennung.
function focus.prequestGid()
	local k = db().prequest
	if not k then return nil end
	return "lookup/sgprequest/" .. k
end

function focus.prequestOn()
	local gid = focus.prequestGid()
	local E = Polestar and Polestar.Engine
	if not (gid and E and E.GetTabs) then return false end
	for _, t in ipairs(E.GetTabs()) do
		if t.guideId == gid then return true end
	end
	return false
end

-- Laufende Aufgabe: der aktive Reiter, wenn er kein Gebiet-Reiter des SoftGuiders ist (Quest abgeben,
-- Dungeon-Vorquests, Knoepfe der Leiste, Polestar-Route). Gibt Reiter-Nummer und Reiter zurueck, sonst nil.
function focus.activeTask()
	local E = Polestar and Polestar.Engine
	if not (E and E.GetTabs) then return nil end
	local ok, tabs, active = pcall(E.GetTabs)
	if not (ok and type(tabs) == "table" and type(active) == "number") then return nil end
	local hi = Hand.index(tabs) -- laeuft eine Abgaberunde, zaehlt sie immer als gewaehlte Aufgabe
	if hi then return hi, tabs[hi] end
	local t = tabs[active]
	local gid = type(t) == "table" and t.guideId
	if type(gid) ~= "string" or gid:sub(1, 14) == "lookup/sgzone/" then return nil end
	return active, t
end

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
		local pre = not all and gid == focus.prequestGid()
		if gid ~= keepGid and not (not all and focus.gid and gid == focus.gid) and not route and not pre then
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
	if on then db().prequest = nil; Hand.stop(true) end -- ein Dungeon zu waehlen beendet den Vorquest-Modus und die Abgaberunde
	if modeRefresh then modeRefresh() end
end

-- Eingaenge je Dungeon (seit 1.11.0). Ein Dungeon, der hier steht, hat im Dungeon-Fenster einen Knopf zur Wahl des
-- Eingangs; alle anderen fuehren zu Polestars naechstem Eingang. Die Koordinaten sind Tatsachen aus
-- Polestar_Codex\Dungeons1.lua (Uldaman, Schwarzfels-Spitze); Fluegel (wing) und auto fragt Polestar selbst.
-- Alles haengt an Find (kein neues Top-Level-local). Gewaehlt wird je Charakter: SarevocSoftGuiderCharDB.entrance[key].
function Find.entWings(info, list)
	local out = {}
	for _, w in ipairs(list) do out[#out + 1] = { name = w[1], info = info, wing = w[2] } end
	return out
end
Find.ENT = {
	uldaman = {
		{ name = "Vordereingang", info = "Anfang des Dungeons.", pts = { { map = 1418, x = 44.5, y = 12.2 }, { map = 1418, x = 35.2, y = 11.0 } } },
		{ name = "Hintereingang", info = "Hinterer Teil des Dungeons.", pts = { { map = 1418, x = 67.8, y = 44.4 } } },
	},
	stratholme = {
		{ name = "Haupttor", info = "Lebende Seite.", wing = "live" },
		{ name = "Dienstboteneingang", info = "Untote Seite, nur mit dem Schlüssel zur Stadt.", wing = "undead", key = 12382 },
	},
	["blackrock-spire"] = {
		{ name = "Nächster", info = "Der Eingang, der beim Wählen näher liegt.", auto = true },
		{ name = "Sengende Schlucht", pts = { { map = 1427, x = 34.8, y = 85.3 } } },
		{ name = "Brennende Steppe", pts = { { map = 1428, x = 29.4, y = 38.3 } } },
	},
}
Find.ENT["scarlet-monastery"] = Find.entWings("Jeder Flügel ist ein eigener Dungeon.",
	{ { "Friedhof", "graveyard" }, { "Bibliothek", "library" }, { "Waffenkammer", "armory" }, { "Kathedrale", "cathedral" } })
Find.ENT["dire-maul"] = Find.entWings("Jeder Flügel ist ein eigener Dungeon.",
	{ { "Ost", "east" }, { "West", "west" }, { "Nord", "north" } })

-- Gewaehlter Eingang (Nummer) des Dungeons; ohne Wahl oder ausserhalb der Liste der erste.
function Find.entIndex(key)
	local o = Find.ENT[key]
	if not o then return 1 end
	local t = db().entrance
	local i = type(t) == "table" and tonumber(t[key]) or 1
	if not i or i < 1 or i > #o or i ~= math.floor(i) then return 1 end
	return i
end

-- Die Eingaenge des Dungeons (Liste) oder nil, wenn er keine Wahl hat.
function Find.entOptions(key) return Find.ENT[key] end

-- Name und Hinweis eines Eingangs (idx, sonst der gewaehlte); nil ohne Wahl.
function Find.entName(key, idx)
	local o = Find.ENT[key]
	o = o and o[idx or Find.entIndex(key)]
	if not o then return nil end
	return o.name, o.info
end

-- Name des gewaehlten Eingangs fuer Titel und Chat. Beim Eingang "Naechster" (auto) das Gebiet des Punkts e,
-- damit dort "Brennende Steppe" steht statt "Naechster". nil, wenn der Dungeon keine Wahl hat.
function Find.entLabel(key, e)
	local o = Find.ENT[key]
	o = o and o[Find.entIndex(key)]
	if not o then return nil end
	if o.auto and e and e.map then
		local ok, z = pcall(zoneName, e.map)
		if ok and type(z) == "string" and z ~= "" then return z end
	end
	return o.name
end

-- Naechsten Eingang waehlen (nach dem letzten wieder der erste), je Charakter gemerkt. Gibt die neue Nummer zurueck.
function Find.entCycle(key)
	local o = Find.ENT[key]
	if not o then return 1 end
	local i = Find.entIndex(key) % #o + 1
	local d = db()
	d.entrance = type(d.entrance) == "table" and d.entrance or {}
	d.entrance[key] = i
	return i
end

-- Der Punkt des gewaehlten Eingangs { map, x, y, f ... }: Punkte nehmen den naechsten auf dem Kontinent des Spielers
-- (sonst den ersten), Fluegel fragen Polestars EntranceFor, auto und Dungeons ohne Wahl nehmen Polestars Eingang.
function Find.entPoint(key)
	local ns = Polestar
	local Dg = ns and ns.Dungeons
	if not (Dg and Dg.Get) then return nil end
	local opts = Find.ENT[key]
	local o = opts and opts[Find.entIndex(key)]
	local e
	if o and o.pts then
		e = o.pts[1]
		local K = ns.Compat
		if #o.pts > 1 and K and K.GetPlayerWorldPosition and K.MapToWorld then
			local ok, c1, px, py = pcall(K.GetPlayerWorldPosition)
			if ok and c1 and px and py then
				local best
				for _, pt in ipairs(o.pts) do
					local ok2, c2, bx, by = pcall(K.MapToWorld, pt.map, pt.x, pt.y, pt.f)
					if ok2 and c2 == c1 and bx and by then
						local dist = (bx - px) * (bx - px) + (by - py) * (by - py)
						if not best or dist < best then best, e = dist, pt end
					end
				end
			end
		end
	elseif o and o.wing and Dg.EntranceFor then
		local ok, w = pcall(Dg.EntranceFor, key, o.wing, false)
		if ok and type(w) == "table" then e = w end
	end
	if not e then
		local d = Dg.Get(key)
		e = d and d.entrance
	end
	return e
end

-- Der Weg zu einem Dungeon in Worten: sein Name, der gewaehlte Eingang (nil ohne Wahl), dessen Punkt und die Zeile fuer den Chat
function Find.entTold(key)
	local ns = Polestar
	local d = ns.Dungeons.Get and ns.Dungeons.Get(key)
	local name, e = tostring((d and d.name) or key), Find.entPoint(key)
	local en = Find.entLabel(key, e)
	local line = name .. ": Polestar führt dich zum Eingang" .. (en and (" (" .. en .. ")") or "") .. "."
	local o = Find.ENT[key]
	o = o and o[Find.entIndex(key)]
	local gic = (ns.Compat and ns.Compat.GetItemCount) or (C_Item and C_Item.GetItemCount) or GetItemCount
	if o and o.key and gic then
		local ok, cnt = pcall(gic, o.key, true)
		if ok and tonumber(cnt) == 0 then line = line .. " Du brauchst dafür den Schlüssel zur Stadt." end
	end
	return name, en, e, line
end

-- Ein Dungeon ohne Quests zum Einsammeln: ein Reiter mit dem Weg zum Eingang (Planer, wie der des Gebiets).
-- Seit 1.11.0 ist das der einzige Weg des Dungeon-Knopfs: nur zum (gewaehlten) Eingang, keine Quest-Runde.
local function dungeonGuide(key)
	local ns = Polestar
	local Dg = ns and ns.Dungeons
	if not (Dg and Dg.Load and Dg.Get and Dg.Load()) then return nil, "missing" end
	local d = Dg.Get(key)
	local e = d and Find.entPoint(key)
	if not (e and e.map and e.x and e.y) then return nil, "unknown" end
	local enemy = Dg.EnemyEntrance and Dg.EnemyEntrance(key)
	local en = Find.entLabel(key, e)
	return {
		title = "Dungeon: " .. d.name .. (en and (" (" .. en .. ")") or ""),
		steps = { {
			title = d.name,
			note = enemy or ("Polestar führt dich zum Eingang" .. (en and (" (" .. en .. ")") or "") .. "."),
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
	Find.lockClear("zone") -- nur gewollte Wege kommen hierher (die selbstaendigen sind vorher gesperrt): das beendet den festen Weg
	-- Ein Gebiet zu spielen beendet den Vorquest-Modus und den Dungeon-Modus.
	db().prequest = nil
	Hand.stop(true) -- ein Gebiet zu spielen beendet auch die Abgaberunde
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

function focus.zoneAccept(_, data) if data then openZone(data.best) end end

function focus.zoneCancel(_, data, reason)
	if not (data and reason == "clicked") then return end
	if data.hereN > 0 then
		openZone(data.here)
	else
		say("important", noneMessage())
	end
end

StaticPopupDialogs.SAREVOCSOFTGUIDER_ZONE = {
	text = "%s",
	button1 = "Dorthin",
	button2 = "Hier bleiben",
	OnAccept = focus.zoneAccept,
	OnCancel = focus.zoneCancel,
	timeout = 0, whileDead = true, hideOnEscape = true, noCancelOnEscape = true, preferredIndex = 3,
}

-- Wie oben, aber mit laufender Aufgabe: der dritte Knopf laesst alles, wie es ist (kein Gebiet, kein Reiter zu).
StaticPopupDialogs.SAREVOCSOFTGUIDER_ZONE_TASK = {
	text = "%s",
	button1 = "Dorthin",
	button2 = "Hier bleiben",
	button3 = "Aufgabe weitermachen",
	OnAccept = focus.zoneAccept,
	OnCancel = focus.zoneCancel,
	OnAlt = function(_, data) focus.keepTask(data) end,
	timeout = 0, whileDead = true, hideOnEscape = true, noCancelOnEscape = true, preferredIndex = 3,
}

-- Aufgabe weitermachen: nichts oeffnen, nichts schliessen, den Aufgaben-Reiter wieder nach vorn holen.
function focus.keepTask(data)
	local idx = data and data.task
	local E = Polestar and Polestar.Engine
	local name = ""
	if idx and E and E.GetTabs then
		local ok, tabs, active = pcall(E.GetTabs)
		local t = ok and type(tabs) == "table" and tabs[idx]
		if t then
			if active ~= idx and E.SelectTab then E.SelectTab(idx) end
			if type(t.title) == "string" and t.title ~= "" then name = ": " .. t.title end
		end
	end
	say("important", "Aufgabe bleibt" .. name)
end

-- "Gebiet prüfen" bei passendem Gebiet, aber gewaehlter Aufgabe: erst fragen. Escape laesst die Aufgabe auch stehen.
StaticPopupDialogs.SAREVOCSOFTGUIDER_ZONE_KEEP = {
	text = "Du hast gerade eine Aufgabe gewählt.\n\nDie Route für %s öffnen? Dann geht die Aufgabe zu.",
	button1 = "Gebiet öffnen",
	button2 = "Aufgabe weitermachen",
	OnAccept = function(_, data) if data then openZone(data.here) end end,
	OnCancel = function(_, data, reason) if reason == "clicked" then focus.keepTask(data) end end,
	timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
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
			if c.leadAuto and not focus.prequestOn() and not focus.activeTask() and not Find.locked() then
				if openZone(map) then
					say("important", who .. " gibt das Gebiet vor: " .. zoneName(map) .. " - übernommen.")
				end
			elseif c.leadAsk or c.leadAuto then -- leadAuto landet hier nur im Vorquest-Modus, mit gewaehlter Aufgabe oder festem Weg: dann fragen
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
	Find.lockClear("check") -- Knopf "Gebiet pruefen" (auch Minimap, Befehl, Neu laden): ein Klick des Spielers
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
		local taskIdx = focus.activeTask()
		StaticPopup_Show(taskIdx and "SAREVOCSOFTGUIDER_ZONE_TASK" or "SAREVOCSOFTGUIDER_ZONE", text, nil,
			{ best = best.map, here = map, hereN = here.n, task = taskIdx })
		return
	end
	-- Jeder Klick meldet das Ergebnis, auch wenn das Gebiet schon gespielt wird (sonst sieht man nicht,
	-- dass neu geprueft und der Reiter neu gebaut wurde).
	if here.n > 0 then
		local who = grouped() and ("eure Gruppe" .. bandTxt) or "dich allein"
		say("important", ("%s neu geprüft: %d passende Quests für %s, %d %% der Quests dort hast du schon erledigt."):format(
			zoneName(map), here.n, who, math.floor(here.share * 100 + 0.5)))
	end
	-- Gewaehlte Aufgabe: nicht ungefragt durch die Gebiet-Route ersetzen.
	local taskIdx = focus.activeTask()
	if taskIdx then
		StaticPopup_Show("SAREVOCSOFTGUIDER_ZONE_KEEP", zoneName(map), nil, { here = map, task = taskIdx })
		return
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
	if inTab and Find.locked() then
		inTab = false -- Lookup.Guide waehlt den Reiter an: bei festem Weg nicht (der Hinweis kommt trotzdem)
	elseif inTab then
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
	if focus.activeTask() then return end -- gewaehlte Aufgabe: beim Reisen nicht stoeren
	if Find.locked() then return end -- fester Weg: nichts Selbstaendiges daneben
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
	Find.lockClear("next")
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
	if focus.prequestOn() or focus.activeTask() or Find.locked() then return end -- Vorquest-Modus, gewaehlte Aufgabe oder fester Weg: nichts schliessen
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
	Bloecke.install()
	if bar then bar:SetShown(S().showBar and true or false) end
	refreshModeButtons()
end

-- Fester Modus: nil = Automatik. apply() kuemmert sich selbst um die Kampfsperre.
local function setMode(m)
	Find.lockClear("mode") -- Solo, Gruppe, Automatik: ein Klick des Spielers
	db().prequest = nil -- Solo/Gruppe beendet den Vorquest-Modus
	Hand.stop(true) -- und die Abgaberunde
	db().mode = m
	lastState = nil
	apply()
	refreshModeButtons()
end

---------------------------------------------------------------------------
-- Dungeon-Auswahl: nutzt Polestars eigene Dungeon-Wahl je Charakter (DungeonsSection), damit sie mit
-- Polestars Dungeon-Uebersicht uebereinstimmt.
---------------------------------------------------------------------------

local DROWS = 26 -- passende Dungeons, Zwischenzeile, Dungeons ueber der Stufe, Zwischenzeile, Dungeons darunter
local dungeonFrame

local function makeDungeonFrame()
	if dungeonFrame then return dungeonFrame end
	local f = CreateFrame("Frame", "SarevocSoftGuiderDungeons", UIParent, "BasicFrameTemplateWithInset")
	f:SetSize(600, 100 + DROWS * 28)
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
	title:SetText("Dungeons für deine Stufe - links wählen, rechts erledigt")
	f.rows = {}
	for i = 1, DROWS do
		local r = CreateFrame("Frame", nil, f)
		r:SetSize(570, 26)
		r:SetPoint("TOPLEFT", 14, -30 - (i - 1) * 28)
		r.check = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate")
		r.check:SetSize(26, 26)
		r.check:SetPoint("LEFT")
		r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		r.text:SetPoint("LEFT", r.check, "RIGHT", 4, 0)
		r.text:SetWidth(510)
		r.text:SetJustifyH("LEFT")
		r.done = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate")
		r.done:SetSize(22, 22)
		r.done:SetPoint("RIGHT")
		r.done:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine("Erledigt: für diesen Dungeon keine Vorquests mehr vorschlagen.", 1, 1, 1, true)
			GameTooltip:Show()
		end)
		r.done:SetScript("OnLeave", GameTooltip_Hide)
		-- Eingang waehlen (nur bei Dungeons mit mehreren Eingaengen, siehe Find.ENT)
		r.ent = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
		r.ent:SetSize(104, 20)
		r.ent:SetPoint("RIGHT", r.done, "LEFT", -6, 0)
		pcall(r.ent.SetNormalFontObject, r.ent, "GameFontNormalSmall")
		pcall(r.ent.SetHighlightFontObject, r.ent, "GameFontHighlightSmall")
		r.ent:SetScript("OnLeave", GameTooltip_Hide)
		r.ent:Hide()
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
	f.pre = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	f.pre:SetSize(100, 22)
	f.pre:SetPoint("LEFT", f.stop, "RIGHT", 4, 0)
	f.pre:SetText("Vorquests")
	f.note = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.note:SetPoint("BOTTOMLEFT", 12, 40)
	f.note:SetText("Die Auswahl gilt auch in Polestars Dungeon-Übersicht.")
	dungeonFrame = f
	return f
end

-- Zum Dungeon: ein Reiter mit dem Weg zum Eingang des ersten gewaehlten Dungeons (seit 1.11.0 ohne Quest-Runde bei den
-- Questgebern; die Vorquests haben ihren eigenen Knopf). Hat der Dungeon mehrere Eingaenge, gilt der gewaehlte
-- (Find.entPoint). Danach sind alle anderen Reiter zu und der grüne Haken steht auf "Dungeon". Gibt den Reiter zurueck.
local function goDungeon()
	local ns = Polestar
	local Dg = ns and ns.Dungeons
	local DS = ns and ns.UI and ns.UI.DungeonsSection
	if not (Dg and DS and DS.Picked and ns.Lookup and ns.Lookup.Guide) then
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
	local gid, why = open(function() return ns.Lookup.Guide(DUNGEON_PLANNER, keys[1]) end)
	if gid == true then gid = "lookup/" .. DUNGEON_PLANNER .. "/" .. keys[1] end
	if not gid then
		say("error", "Zum Dungeon ging nicht (" .. tostring(why) .. ").")
		return nil
	end
	local dname, en, e0, line = Find.entTold(keys[1])
	say("important", line)
	if ns.Set then pcall(ns.Set, "ui.shown", true) end
	closeOtherTabs(gid, true)
	-- Fester Weg: der gewaehlte Eingang des ersten Dungeons (Zeit im Dungeon selbst zaehlt als angekommen).
	Find.lockSet(gid, "Dungeon: " .. dname .. (en and (" (" .. en .. ")") or ""),
		{ map = e0 and e0.map, x = e0 and e0.x, y = e0 and e0.y, f = e0 and e0.f, inst = true })
	return gid
end

local function openDungeons()
	Find.lockClear("dungeon")
	local ns = Polestar
	local Dg = ns and ns.Dungeons
	local DS = ns and ns.UI and ns.UI.DungeonsSection
	if not (Dg and Dg.Load and Dg.List and DS and DS.Pick and DS.Picked and DS.Choice and DS.HandInAll) then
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
	local list, higher, bestOf, lower = dungeonCandidates(p)
	table.sort(list, function(a, b)
		local da, db2 = math.abs((bestOf[a.key] or lvl) - lvl), math.abs((bestOf[b.key] or lvl) - lvl)
		if da ~= db2 then return da < db2 end
		return tostring(a.name) < tostring(b.name)
	end)
	local none = #list == 0 and #higher == 0 and #lower == 0
	if #higher > 0 then
		table.sort(higher, function(a, b)
			if dungeonLow(a) ~= dungeonLow(b) then return dungeonLow(a) < dungeonLow(b) end
			return tostring(a.name) < tostring(b.name)
		end)
		list[#list + 1] = { header = "Mit Stärkeren (über deiner Stufe)" }
		for _, d in ipairs(higher) do list[#list + 1] = d end
	end
	if #lower > 0 then
		-- Naechstniedrigere zuerst.
		table.sort(lower, function(a, b)
			if dungeonLow(a) ~= dungeonLow(b) then return dungeonLow(a) > dungeonLow(b) end
			return tostring(a.name) < tostring(b.name)
		end)
		list[#list + 1] = { header = "Niedrigere Dungeons (unter deiner Stufe)" }
		for _, d in ipairs(lower) do list[#list + 1] = d end
	end
	-- Offene Vorquests je Dungeon: nur beim Oeffnen des Fensters gezaehlt.
	local shown, counts = {}, {}
	for _, d in ipairs(list) do
		if d.key then shown[#shown + 1] = d.key end
	end
	local okCount, found = pcall(function() return select(2, dungeonPrequests(shown, p)) end)
	if okCount and type(found) == "table" then counts = found end
	local dungeonDone = db().dungeonDone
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
		if gid then
			setDungeonOn(true); closeOtherTabs(gid, true); f:Hide()
			if type(gid) == "string" then Find.lockSet(gid, "Dungeon: Abgeben", nil) end
		end
	end)
	f.stop:SetScript("OnClick", function()
		setDungeonOn(false)
		say("important", "Dungeon-Modus beendet. Deine Auswahl bleibt für Abgeben.")
		f:Hide()
	end)
	-- Vorquests: die gewaehlten Dungeons, sonst alle im Fenster, die nicht als erledigt markiert sind.
	f.pre:SetScript("OnClick", function()
		local keys = {}
		for _, k in ipairs(DS.Picked()) do keys[#keys + 1] = k end
		if #keys == 0 then
			for _, k in ipairs(shown) do
				if not dungeonDone[k] then keys[#keys + 1] = k end
			end
		end
		if #keys == 0 then
			say("important", "Keine offenen Vorquests für diese Dungeons.")
			return
		end
		table.sort(keys)
		local arg = table.concat(keys, ",")
		setDungeonOn(false)
		Hand.stop(true) -- Vorquests beenden eine laufende Abgaberunde
		focus.preState = {} -- neuer Reiter: der erste Blick merkt sich die Zustaende nur, meldet nichts
		local ok, err = ns.Lookup.Guide("sgprequest", arg)
		if not ok and err == "tabs" and S().closeTabs then
			local E = ns.Engine
			if E and E.GetTabs and E.CloseTab then E.CloseTab(#E.GetTabs(), false) end
			ok, err = ns.Lookup.Guide("sgprequest", arg)
		end
		if ok then
			db().prequest = arg -- Vorquest-Modus an, bis der Spieler ihn beendet
			if ns.Set then pcall(ns.Set, "ui.shown", true) end
			-- Wie ein Gebiet (openZone): Polestar-Routen bleiben offen, nur bei der Dungeon-Fuehrung gehen auch sie zu.
			closeOtherTabs("lookup/sgprequest/" .. arg)
			Find.lockSet("lookup/sgprequest/" .. arg, "Vorquests", nil)
			f:Hide()
		elseif err == "noguide" then
			say("important", "Keine offenen Vorquests für diese Dungeons.")
		elseif err == "tabs" then
			say("error", "Alle sechs Polestar-Reiter sind belegt - schließ einen und versuch es noch einmal.")
		else
			say("error", "Vorquests ging nicht (" .. tostring(err) .. ").")
		end
	end)
	for i, r in ipairs(f.rows) do
		local d = list[i]
		if d and d.header then
			r.text:SetText("|cffffd100" .. d.header .. "|r")
			r.check:Hide()
			r.done:Hide()
			r.ent:Hide()
			r:Show()
		elseif d then
			r.check:Show()
			local q = d.quests or {}
			local best = bestOf[d.key]
			-- Die Zeile nennt das Gebiet des gewaehlten Eingangs (wechselt mit dem Knopf, deshalb eine Funktion).
			local function rowText()
				local ent = Find.entPoint(d.key) or d.entrance
				local text = d.name .. ((ent and ent.map) and (" (" .. zoneName(ent.map) .. ")") or "") .. " - Stufe " .. dungeonLow(d) .. "-" .. (d.maxLevel or d.minLevel) .. " - "
					.. (q[side] or 0) .. " Quests"
					.. ((best and best ~= dungeonLow(d)) and (" - am besten ab " .. best) or "")
				if dungeonDone[d.key] then
					text = "|cff808080" .. text .. " (erledigt)|r"
				elseif (counts[d.key] or 0) > 0 then
					text = text .. " - " .. counts[d.key] .. (counts[d.key] == 1 and " Vorquest offen" or " Vorquests offen")
				end
				return text
			end
			r.text:SetText(rowText())
			if Find.entOptions(d.key) then
				r.ent:SetText(Find.entName(d.key))
				local function tip(self)
					local idx = Find.entIndex(d.key)
					local nm, info = Find.entName(d.key, idx)
					local nxt = Find.entName(d.key, idx % #Find.entOptions(d.key) + 1)
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					GameTooltip:AddLine("Eingang: " .. tostring(nm), 1, 0.82, 0)
					if info then GameTooltip:AddLine(info, 1, 1, 1, true) end
					GameTooltip:AddLine("Klick wechselt zu: " .. tostring(nxt) .. ".", 1, 1, 1, true)
					GameTooltip:Show()
				end
				r.ent:SetScript("OnEnter", tip)
				r.ent:SetScript("OnClick", function(self)
					Find.entCycle(d.key)
					self:SetText(Find.entName(d.key))
					r.text:SetText(rowText())
					if GameTooltip:GetOwner() == self then tip(self) end
					-- Wird dieser Dungeon gerade angeführt, gilt der neue Eingang sofort.
					if dungeonOn() and DS.Picked()[1] == d.key then goDungeon() end
				end)
				r.ent:Show()
			else
				r.ent:Hide()
			end
			r.done:Show()
			r.done:SetChecked(dungeonDone[d.key] and true or false)
			r.done:SetScript("OnClick", function(self)
				db().dungeonDone[d.key] = self:GetChecked() and true or nil
				openDungeons()
			end)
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
	-- Breite nach der laengsten Zeile, damit keine Zeile umbricht (Ju, 15.12.2026): mindestens 510 (seit 1.11.0, vorher
	-- 430), hoechstens 1000. Zeile = Text + 60 (Haken links, Erledigt rechts), Fenster = Text + 90. Eine Zeile mit
	-- Eingangsknopf braucht 110 mehr (104 Knopf + 6 Abstand); ihr Text ist dann 110 schmaler (mindestens 400).
	local widest = 504 -- plus 6 unten: 510 Text, Fenster 600
	for _, r in ipairs(f.rows) do
		if r:IsShown() then
			local ok, w = pcall(r.text.GetUnboundedStringWidth, r.text)
			if ok and type(w) == "number" then
				w = w + (r.ent:IsShown() and 110 or 0)
				if w > widest then widest = w end
			end
		end
	end
	widest = math.min(math.ceil(widest) + 6, 1000)
	f:SetWidth(widest + 90)
	for _, r in ipairs(f.rows) do
		r:SetWidth(widest + 60)
		r.text:SetWidth(r.ent:IsShown() and (widest - 110) or widest)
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

---------------------------------------------------------------------------
-- Suchfeld: ein Wort in der vierten Reihe der Knopfleiste, Enter fuehrt es aus. Alles Fremde (Polestar,
-- Tnny's Mob Loot, Auctionator) wird nur ueber pcall und mit Pruefung angefasst; fehlt etwas, kommt ein Hinweis im Chat.
-- Die Hilfsfunktionen haengen an der Tabelle Find, damit die Hauptfunktion nicht an die Grenze von 200 Locals stoesst.
---------------------------------------------------------------------------

local PENDING_HINT = " (Polestar rechnet noch, gleich noch einmal versuchen)"
local SCAN_LIMIT = 2000 -- Quests, die die Gear-Rueckfallsuche hoechstens prueft

-- Stichwoerter: deutsch und englisch, klein geschrieben.
Find.WORDS = {
	flug = "flight", flugpunkt = "flight", flight = "flight", fp = "flight",
	gasthaus = "inn", inn = "inn",
	gear = "gear", ["ausrüstung"] = "gear", ausruestung = "gear", upgrade = "gear",
	leder = "skin", ["kürschnern"] = "skin", kuerschnern = "skin", skinning = "skin", skin = "skin",
	gold = "gold", farm = "gold",
	leveln = "level", level = "level",
	klasse = "class", klassenquest = "class",
	["kräuter"] = "herb", kraeuter = "herb", herb = "herb",
	erz = "ore", bergbau = "ore", ore = "ore",
	fisch = "fish", angeln = "fish", fish = "fish",
	stoff = "cloth", cloth = "cloth",
	gruppe = "party", mitglied = "party", party = "party",
	munition = "ammo", pfeile = "ammo", kugeln = "ammo", ammo = "ammo",
	futter = "petfood", tierfutter = "petfood",
	["zähmen"] = "tame", zaehmen = "tame", tame = "tame", tier = "tame",
}

-- Deutsche Platznamen fuer die Rueckfallsuche (die Route-Eintraege bringen ihren eigenen Namen mit).
Find.SLOT = {
	[1] = "Kopf", [2] = "Hals", [3] = "Schulter", [5] = "Brust", [6] = "Taille", [7] = "Beine", [8] = "Füße",
	[9] = "Handgelenke", [10] = "Hände", [11] = "Ring", [12] = "Ring", [13] = "Schmuck", [14] = "Schmuck",
	[15] = "Rücken", [16] = "Waffenhand", [17] = "Schildhand", [18] = "Fernkampf",
}

-- Polestar bereit? Sonst Hinweis und nil.
function Find.ready()
	local ns = Polestar
	if not (ns and ns.Lookup and ns.Lookup.Guide and ns.Compat and ns.Codex) then
		say("error", "Polestar ist noch nicht bereit.")
		return nil
	end
	return ns
end

function Find.fail(err, what)
	if err == "tabs" then
		say("error", "Alle sechs Polestar-Reiter sind belegt - schließ einen und versuch es noch einmal.")
	elseif err == "noguide" then
		say("important", what .. ": dazu gibt es keine Führung.")
	else
		say("error", what .. " ging nicht (" .. tostring(err) .. ").")
	end
end

-- FESTER WEG BEGIN
-- Fester Weg (ab 1.10.0): Ein Knopf waehlt ein Ziel, und dieser Reiter bleibt, bis der Spieler dort ist oder einen
-- anderen Knopf des SoftGuiders drueckt. Zustand je Charakter in db().lock = { gid, title, map, x, y, f, inst, stay },
-- ueberlebt /reload. Nichts Selbstaendiges (Ereignis, Zeitgeber, Meldungsfenster) darf den Reiter ersetzen oder
-- verstecken: die Wege fragen Find.locked(), und Polestars eigenes Umschalten faengt der Haken auf Engine.SelectTab ab.
Find.LOCK_YARDS = 25 -- so nah gilt ein Ziel mit Koordinaten als erreicht
Find.LOCK_GRACE = 60 -- Sekunden nach dem Laden, in denen ein noch fehlender Reiter nicht als geschlossen gilt (Polestar holt sie erst spaeter zurueck)
Find.LOCK_SAY = 30 -- hoechstens alle so viele Sekunden "bleibt aktiv"
-- Dateien in Polestar, aus denen ein Klick des Spielers kommt (Pfade klein, mit /). Alles andere gilt als selbstaendig.
Find.LOCK_PLAYER = { "polestar/ui/guideframetabs.lua", "polestar/ui/tabstyles/", "polestar/ui/othertab.lua",
	"polestar/ui/guideframe.lua", "polestar/ui/picker.lua", "polestar/core/commands.lua", "polestar/ui/lookup.lua",
	"polestar/ui/goto.lua" }
Find.lockBorn = (GetTime and GetTime()) or 0

-- Zielangabe aus einer Quellenzeile von Polestar (Lookup.Sources): Karte, Stelle, Rahmen, Instanz.
function Find.rowLock(row, title)
	if type(row) ~= "table" then return { title = title } end
	return { title = title, map = row.map, x = row.x, y = row.y, f = row.f, inst = row.instance and true or nil }
end

-- Nummer des Reiters mit dieser Kennung, dazu die Nummer des aktiven Reiters und der Reiter selbst; nil ohne Polestar.
function Find.lockTab(gid)
	local E = Polestar and Polestar.Engine
	if not (E and E.GetTabs) then return nil end
	local ok, tabs, active = pcall(E.GetTabs)
	if not (ok and type(tabs) == "table") then return nil end
	for i, t in ipairs(tabs) do
		if type(t) == "table" and t.guideId == gid then return i, active, t end
	end
	return false, active
end

-- Der feste Weg, wenn es einen gibt und sein Reiter noch offen ist; sonst nil (und er wird geloescht).
function Find.locked()
	local lk = db().lock
	if type(lk) ~= "table" or type(lk.gid) ~= "string" then
		if lk ~= nil then db().lock = nil end
		return nil
	end
	local i = Find.lockTab(lk.gid)
	if i == nil then return lk end -- Polestar nicht zu sehen: nichts behaupten
	if i then return lk end
	if not Find.lockSession and GetTime and GetTime() - Find.lockBorn < Find.LOCK_GRACE then return lk end
	Find.lockClear("tab", true)
	say("all", "Fester Weg aufgehoben: " .. tostring(lk.title) .. " ist zu.")
	return nil
end

-- Feste Weg setzen. target (alles optional): title, map, x, y, f, inst. Ohne Ziel gilt er, bis der Reiter zu ist.
function Find.lockSet(gid, title, target)
	if type(gid) ~= "string" then return end
	target = type(target) == "table" and target or {}
	local t = title or target.title
	if type(t) ~= "string" or t == "" then
		local _, _, tab = Find.lockTab(gid)
		t = (type(tab) == "table" and type(tab.title) == "string" and tab.title ~= "" and tab.title) or "Weg"
	end
	local lk = { gid = gid, title = t, map = tonumber(target.map), x = tonumber(target.x), y = tonumber(target.y),
		f = target.f, inst = target.inst and true or nil }
	if not (lk.x and lk.y) then lk.x, lk.y = nil, nil end
	if lk.map and not lk.x and not lk.inst then
		local K = Polestar and Polestar.Compat
		local ok, here = false, nil
		if K and K.GetUnitZone then ok, here = pcall(K.GetUnitZone, "player") end
		if ok and here == lk.map then lk.stay = true end -- schon dort: kein Ankommen, nur Reiter zu oder anderer Knopf
	end
	db().lock = lk
	Find.lockSession = true
	Find.lockGen = (Find.lockGen or 0) + 1
	Find.lockSaid = nil
	Find.lockHook()
	Find.lockStart()
	if lk.map or lk.inst then
		say("important", "Fester Weg: " .. t .. " - bleibt, bis du dort bist oder einen anderen Knopf drückst.")
	else
		say("important", "Fester Weg: " .. t .. " - bleibt, bis du den Reiter schließt oder einen anderen Knopf drückst.")
	end
end

-- Aufheben. quiet: nichts sagen (derzeit sagt nur Find.locked und die Ankunft etwas, die rufen selbst).
function Find.lockClear(reason, quiet)
	local d = SarevocSoftGuiderCharDB
	local had = type(d) == "table" and d.lock ~= nil
	if had then d.lock = nil end
	if reason ~= "arrived" and reason ~= "tab" then Find.lockGen = (Find.lockGen or 0) + 1 end -- Klick des Spielers: wartende Suchen verfallen
	if Find.lockTicker then Find.lockTicker:Cancel(); Find.lockTicker = nil end
	Find.lockSaid = nil
	return had
end

-- Steht der Spieler am Ziel? Mit Koordinaten: innerhalb von LOCK_YARDS (Weltkoordinaten wie bei der Vorauswahl der
-- Berufe); Instanz: auch, sobald er drin ist; nur Karte: wenn er in diesem Gebiet steht (nicht, wenn er schon dort war).
function Find.lockArrived(lk)
	if lk.inst and IsInInstance then
		local okI, inI = pcall(IsInInstance)
		if okI and inI then return true end
	end
	local K = Polestar and Polestar.Compat
	if not K then return false end
	if lk.map and lk.x and lk.y then
		if not (K.MapToWorld and K.GetPlayerWorldPosition) then return false end
		local ok1, c, x, y = pcall(K.MapToWorld, lk.map, lk.x, lk.y, lk.f)
		local ok2, pc, wx, wy = pcall(K.GetPlayerWorldPosition)
		if not (ok1 and ok2 and c and x and y and pc == c and wx and wy) then return false end
		return (x - wx) ^ 2 + (y - wy) ^ 2 <= Find.LOCK_YARDS ^ 2
	end
	if lk.map and not lk.inst and not lk.stay and K.GetUnitZone then
		local ok, here = pcall(K.GetUnitZone, "player")
		return ok and here == lk.map
	end
	return false
end

-- Ein Schlag des Zeitgebers (jede Sekunde, nur solange es einen festen Weg gibt).
function Find.lockTick()
	local lk = Find.locked()
	if not lk then
		if Find.lockTicker then Find.lockTicker:Cancel(); Find.lockTicker = nil end
		return
	end
	if Find.lockArrived(lk) then
		Find.lockClear("arrived", true)
		Find.tabArrived(lk.gid)
		say("important", "Am Ziel: " .. tostring(lk.title) .. ". Der feste Weg ist aufgehoben.")
	end
end

function Find.lockStart()
	if Find.lockTicker or not (C_Timer and C_Timer.NewTicker) then return end
	Find.lockTicker = C_Timer.NewTicker(1, function()
		local ok, err = pcall(Find.lockTick)
		if not ok then say("error", "Fester Weg: " .. tostring(err)) end
	end)
end

-- Kam der Aufruf von Engine.SelectTab von einem Klick des Spielers oder vom SoftGuider selbst? stack ist
-- debugstack() aus dem Haken; die Zeilen bis einschliesslich unserer eigenen (erste mit dem Dateinamen des
-- SoftGuiders) gehoeren zum Haken. Danach: eine Datei aus LOCK_PLAYER oder wieder der SoftGuider = Absicht.
function Find.lockFromPlayer(stack)
	if type(stack) ~= "string" then return false end
	local lines = {}
	for line in (stack:gsub("\\", "/"):lower() .. "\n"):gmatch("([^\n]*)\n") do lines[#lines + 1] = line end
	local from = 1
	for i, line in ipairs(lines) do
		if line:find("sarevocsoftguider.lua", 1, true) then from = i + 1; break end
	end
	for i = from, #lines do
		local line = lines[i]
		if line:find("sarevocsoftguider", 1, true) then return true, "softguider" end
		for _, name in ipairs(Find.LOCK_PLAYER) do
			if line:find(name, 1, true) then return true, name end
		end
	end
	return false
end

-- Der Reiter des festen Wegs soll wieder vorn sein (naechster Schritt nach einem selbstaendigen Umschalten).
function Find.lockRestore()
	local lk = Find.locked()
	if not lk then return end
	local E = Polestar and Polestar.Engine
	local i, active = Find.lockTab(lk.gid)
	if not (i and E and E.SelectTab) or active == i then return end
	Find.lockReselecting = true
	local ok = pcall(E.SelectTab, i)
	Find.lockReselecting = false
	local now = (GetTime and GetTime()) or 0
	if ok and (not Find.lockSaid or now - Find.lockSaid >= Find.LOCK_SAY) then
		Find.lockSaid = now
		say("important", "Fester Weg: " .. tostring(lk.title) .. " bleibt aktiv.")
	end
end

-- Haken auf Polestars Engine.SelectTab und Engine.OpenTab: ein anderer Reiter vorn. Klick des Spielers (Polestars Fenster oder
-- SoftGuider): angenommen, der feste Weg ist aufgehoben. Alles andere: Reiter am naechsten Bild wieder nach vorn.
function Find.lockOnSelect()
	if Find.lockReselecting then return end
	local lk = Find.locked()
	if not lk then return end
	local i, active = Find.lockTab(lk.gid)
	if not i or active == i then return end
	local stack = debugstack and debugstack() or ""
	if Find.lockFromPlayer(stack) then
		Find.lockClear("player", true)
		say("all", "Fester Weg aufgehoben: du hast einen anderen Reiter gewählt.")
		return
	end
	C_Timer.After(0, function()
		local ok, err = pcall(Find.lockRestore)
		if not ok then say("error", "Fester Weg: " .. tostring(err)) end
	end)
end

function Find.lockHook()
	if Find.lockHooked then return end
	local E = Polestar and Polestar.Engine
	if not (E and E.SelectTab and hooksecurefunc) then return end
	Find.lockHooked = true
	hooksecurefunc(E, "SelectTab", Find.lockOnSelect)
	-- Ein neuer Reiter (Engine.OpenTab) wird ohne SelectTab aktiv: dieselbe Pruefung.
	if E.OpenTab then hooksecurefunc(E, "OpenTab", Find.lockOnSelect) end
end
-- FESTER WEG END

-- Oeffnet einen Lookup-Reiter (wie goDungeon: bei "tabs" geht der letzte Reiter zu), waehlt ihn und schliesst die
-- anderen wie openZone. Gibt die Reiter-ID zurueck, sonst nil und den Grund. lock (ab 1.10.0): Ziel des festen Wegs
-- { title, map, x, y, f, inst }; ohne Angabe gilt der Reiter allein als fester Weg (Titel des Reiters), false: kein
-- fester Weg (die Abgaberunde).
function Find.open(ns, kind, id, index, keep, lock)
	local function try()
		local ok, gid, err = pcall(ns.Lookup.Guide, kind, id, index)
		if not ok then return nil, gid end
		return gid, err
	end
	local gid, err = try()
	if not gid and err == "tabs" and S().closeTabs and not keep then
		local E = ns.Engine
		if E and E.GetTabs and E.CloseTab then
			pcall(function()
				-- den letzten Reiter schliessen, der nicht der Vorquest-Reiter ist
				local tabs, pg = E.GetTabs(), focus.prequestGid()
				for i = #tabs, 1, -1 do
					if not (pg and tabs[i].guideId == pg) then E.CloseTab(i, false); break end
				end
			end)
		end
		gid, err = try()
	end
	if not gid then return nil, err end
	if gid == true then gid = "lookup/" .. kind .. "/" .. tostring(id) end
	if dungeonOn() then setDungeonOn(false) end
	if ns.Set then pcall(ns.Set, "ui.shown", true) end
	if not keep then closeOtherTabs(gid) end
	if lock ~= false then Find.lockSet(gid, type(lock) == "table" and lock.title or nil, lock) end
	return gid
end

-- Itemname und -verweis; was das Spiel noch nicht kennt, kommt aus Polestars Codex.
function Find.itemName(id)
	local ok, name = pcall(GetItemInfo, id)
	if ok and name then return name end
	local C = Polestar and Polestar.Codex
	local ok2, rec = pcall(function() return C and C.Item and C.Item(id) end)
	if ok2 and type(rec) == "table" and rec.name then return rec.name end
	return "Item " .. tostring(id)
end

function Find.itemText(id, fallback)
	local ok, _, link = pcall(GetItemInfo, id)
	if ok and link then return link end
	return fallback or Find.itemName(id)
end

function Find.levels(lo, hi)
	lo, hi = tonumber(lo), tonumber(hi)
	if lo and hi and lo ~= hi then return lo .. "-" .. hi end
	return tostring(hi or lo or "?")
end

-- Flugmeister und Gasthaus: erste Zeile der Gebietsquellen, die Polestar fuehren kann und die dir offensteht.
function Find.service(kind)
	local ns = Find.ready()
	if not ns then return end
	local Lk, K = ns.Lookup, ns.Compat
	local what = kind == "flight" and "Flugmeister" or "Gasthaus"
	local zone = K.GetUnitZone and K.GetUnitZone("player") or nil
	local idx, row
	if zone and Lk.Sources then
		local ok, rows = pcall(Lk.Sources, "zone", zone)
		if ok and type(rows) == "table" then
			for i, r in ipairs(rows) do
				if not idx and r.type == kind and r.guideable and r.available then idx, row = i, r end
			end
		end
	end
	if idx then
		local gid, err = Find.open(ns, "zone", zone, idx, nil, Find.rowLock(row, row.label))
		if gid then
			say("important", "Nächster " .. what .. ": " .. tostring(row.label or what) .. ".")
		else
			Find.fail(err, what .. "-Suche")
		end
		return
	end
	local text = "Hier im Gebiet kein " .. what .. " gefunden."
	if kind == "flight" and ns.Nav and ns.Nav.NearestKnownFlight and K.GetPlayerWorldPosition then
		local okP, c, wx, wy = pcall(K.GetPlayerWorldPosition)
		if okP and c and wx and wy then
			local okN, node = pcall(ns.Nav.NearestKnownFlight, c, wx, wy)
			if okN and type(node) == "table" then
				local name = node.name
				local T = ns.Nav.travel
				if T and T.TaxiName then
					local okT, n = pcall(T.TaxiName, node, true)
					if okT and type(n) == "string" and n ~= "" then name = n end
				end
				text = text .. " Der nächste bekannte: " .. tostring(name or "?")
					.. (node.map and (" (" .. zoneName(node.map) .. ")") or "") .. "."
			end
		end
	end
	say("important", text)
end

-- Ist dieses Belohnungs-Item ein Upgrade fuer den Charakter? -> { delta, pct, slot, empty, ... } | nil, pending
-- Mit state (Find.V.State) zaehlt es, als truege es schon die Verzauberung des getragenen Teils, und darf bis zu AUSR_AHEAD
-- Stufen voraus sein; ohne gilt Polestars Vergleich.
function Find.reward(G, itemID, state)
	local link = "item:" .. itemID
	if state then
		local v, wait = Find.V.Compare(state, link, true, Find.AUSR_AHEAD)
		if v and v.better then return v end
		return nil, wait
	end
	local okC, r = pcall(G.CompareToEquipped, link)
	if not okC or type(r) ~= "table" then return nil end
	if r.pending then return nil, true end
	local okU, up, delta, pct = pcall(G.IsUpgrade, link)
	if not (okU and up) then return nil end
	return { delta = delta or 0, pct = pct, slot = r.slot, empty = r.empty and true or false }
end

-- Alle Gegenstaende, die eine Quest hergibt (zur Wahl und sicher) -> { itemID, ... }
function Find.questItems(DB, quest)
	local out = {}
	local okQ, q = pcall(DB.Quest, quest)
	if okQ and type(q) == "table" then
		for _, group in ipairs({ q.choices or {}, q.items or {} }) do
			for _, id in ipairs(group) do out[#out + 1] = id end
		end
	end
	return out
end

-- Rueckfall ohne Route: alle Quests durchgehen, die jetzt annehmbar sind, und nach Belohnungen mit Upgrade suchen.
-- Filter wie zoneGuide, dazu Stufe hoechstens +3 (und hoechstens 8 darunter) und nach SCAN_LIMIT Quests Schluss.
-- sink (optional): bekommt jede Belohnung mit Upgrade, nicht nur die beste je Quest ({ slot = Platznummer, ... }); tick
-- (optional) wird je geprueftem Eintrag gerufen und darf in einer Coroutine abgeben (hier steht kein pcall dazwischen).
-- state (optional, Find.V.State): damit wird gerechnet, und die Quests im Log zaehlen mit, gleich welcher Stufe.
function Find.scanGear(ns, G, DB, sink, tick, state)
	local C, Lk, K = ns.Codex, ns.Lookup, ns.Compat
	local out, pending, cut = {}, false, false
	if not (C.Each and C.Quest and Lk.PlayerInfo and Lk.QuestBlock and K.IsQuestCompleted and K.IsOnQuest) then
		return out, pending, cut
	end
	local p = Lk.PlayerInfo()
	local lvl = p.level or UnitLevel("player")
	local c = col()
	local ids, checked = {}, 0
	C.Each("quest", function(id) ids[#ids + 1] = id end)
	for _, id in ipairs(ids) do
		if checked >= SCAN_LIMIT then cut = true; break end
		if tick then tick() end
		local rec = DB.Quest(id)
		local lv = rec and rec.level
		local mine = rec and state and K.IsOnQuest(id)
		if rec and ((rec.choices and #rec.choices > 0) or (rec.items and #rec.items > 0))
			and (mine or not lv or (lv <= lvl + 3 and lv >= lvl - 8)) then
			local q = C.Quest(id)
			if type(q) == "table" and (mine or q.level and not q.unseen and not hidden(id)
				and q.level <= lvl + 3 and q.level >= lvl - 8
				and not K.IsQuestCompleted(id) and not K.IsOnQuest(id) and not Lk.QuestBlock(q, p)
				and prereqsDone(q, K) and not waitsForBook(q, K)
				and allowedClass(q, C, ns.Dungeons, p.code, c)) then
				checked = checked + 1
				-- Wahlbelohnung: nur die beste zaehlt; feste Belohnungen bekommt man alle.
				local best
				local function consider(itemID)
					local r, pend = Find.reward(G, itemID, state)
					if pend then pending = true end
					if r and sink then
						sink[#sink + 1] = { slot = r.slot, delta = r.delta, pct = r.pct, empty = r.empty, effect = r.effect,
							item = itemID, quest = id, title = q.title or rec.name }
					end
					if r and (not best or Find.better(r, best)) then r.item = itemID; best = r end
				end
				for _, itemID in ipairs(rec.choices or {}) do consider(itemID) end
				for _, itemID in ipairs(rec.items or {}) do consider(itemID) end
				if best then
					best.quest, best.title = id, q.title or rec.name
					best.slot = Find.SLOT[best.slot]
					out[#out + 1] = best
				end
			end
		end
	end
	return out, pending, cut
end

-- Ordnung der Treffer: freier Platz zuerst, dann der groessere Zuwachs in Prozent, dann in Punkten.
function Find.better(a, b)
	if (a.empty and true or false) ~= (b.empty and true or false) then return a.empty and true or false end
	if (a.pct or 0) ~= (b.pct or 0) then return (a.pct or 0) > (b.pct or 0) end
	return (a.delta or 0) > (b.delta or 0)
end

-- Gear: die Quest mit dem besten Upgrade. Erst Polestars Route, sonst die Rueckfallsuche.
function Find.gear()
	local ns = Find.ready()
	if not ns then return end
	local G, DB = ns.Gear, ns.ItemDB
	local missing = "Gear-Daten fehlen (Polestars Gear-Teil oder Polestar_ItemDB) - ohne sie geht die Gear-Suche nicht."
	if not (G and G.RouteUpgrades and G.CompareToEquipped and G.IsUpgrade and DB and DB.IsLoaded and DB.Quest) then
		say("important", missing)
		return
	end
	if not DB.IsLoaded() and DB.Load and not InCombatLockdown() then pcall(DB.Load) end
	if not DB.IsLoaded() then say("important", missing); return end
	local state = Find.V and Find.V.State() or nil
	local okO, owned = pcall(Find.betterOwned, G, state)
	for _, o in ipairs(okO and owned or {}) do
		say("important", "Besser als dein Teil: " .. Find.itemText(o.link, Find.itemName(o.id)) .. " - "
			.. (o.where == "Bank" and "auf der Bank" or "in den Taschen") .. (o.needs and ", wenn verzaubert" or ""))
	end
	local picks, pending = {}, false
	local okR, list, meta = pcall(G.RouteUpgrades, true)
	if not (okR and type(meta) == "table") then meta = {} end
	if okR and type(list) == "table" then
		for _, e in ipairs(list) do
			if e.kind == "quest" and e.quest and state then
				local best -- Polestar nennt die beste, wie sie ist; mit der Verzauberung kann es eine andere sein
				for _, id in ipairs(Find.questItems(DB, e.quest)) do
					local r = Find.reward(G, id, state)
					if r and not (best and Find.better(best, r)) then best = r; best.item = id end
				end
				if best then
					picks[#picks + 1] = { item = best.item, slot = Find.SLOT[best.slot], pct = best.pct, delta = best.delta,
						empty = best.empty, effect = best.effect, quest = e.quest, title = e.questTitle }
				end
			elseif e.kind == "quest" and e.quest then
				local slot = (e.slotName and e.slotName ~= "") and e.slotName or Find.SLOT[e.slot]
				picks[#picks + 1] = { item = e.item, link = e.link, name = e.name, slot = slot, pct = e.pct, delta = e.delta,
					empty = e.empty and true or false, quest = e.quest, title = e.questTitle }
			end
		end
	end
	pending = meta.pending and true or false
	if #picks == 0 or meta.noGuide then
		local pend, cut
		picks, pend, cut = Find.scanGear(ns, G, DB, nil, nil, state)
		pending = pending or pend
		if cut then say("all", "Gear-Suche nach " .. SCAN_LIMIT .. " geprüften Quests beendet.") end
	end
	if #picks == 0 then
		say("important", "Keine Quest mit Ausrüstungs-Upgrade in Reichweite gefunden." .. (pending and PENDING_HINT or ""))
		return
	end
	table.sort(picks, Find.better)
	for i = 1, math.min(3, #picks) do
		local e = picks[i]
		local gain = Find.A and Find.A.gain(e) or "Upgrade"
		local text = Find.itemText(e.item, e.name) .. " (" .. tostring(e.slot or "?") .. ", " .. gain .. ") - Quest: "
			.. tostring(e.title or ("#" .. tostring(e.quest)))
		if i == math.min(3, #picks) and pending then text = text .. PENDING_HINT end
		say("important", text)
	end
	local gid, err = Find.open(ns, "quest", picks[1].quest)
	if not gid then Find.fail(err, "Quest-Führung") end
end

-- Erfahrung einer Quest fuer den Charakter oder nil: bei einer Quest im Log die Zahl des Clients (wie Polestars
-- Own.questXp, das lokal ist), sonst der Codex-Wert mal Levels.Share.
function Find.questXp(ns, id, q, lvl, inLog)
	if inLog and type(GetQuestLogRewardXP) == "function" then
		local ok, n = pcall(GetQuestLogRewardXP, id)
		if ok and type(n) == "number" and n > 0 then return n end
	end
	local xp = type(q) == "table" and q.xp
	if type(xp) ~= "number" or xp <= 0 then return nil end
	local Lv = ns.Levels
	if Lv and Lv.Share and Lv.QuestLevel then
		local okL, ql = pcall(Lv.QuestLevel, id)
		local okS, share = pcall(Lv.Share, lvl, (okL and ql) or q.level or lvl)
		if okS and type(share) == "number" then return math.floor(xp * share) end
	end
	return xp
end

-- Meiste Erfahrung: alle Quests im Log (gleich wo) und alle jetzt annehmbaren (Filter wie scanGear), die im
-- Gebiet des Spielers beginnen (Gebietsregel wie survey: questMap); ohne bekanntes Gebiet nur das Log. Die mit der
-- meisten Erfahrung zuerst; Polestar fuehrt zur besten.
function Find.xp()
	local ns = Find.ready()
	if not ns then return end
	local C, Lk, K = ns.Codex, ns.Lookup, ns.Compat
	if not (C and C.Each and C.Quest and Lk and Lk.PlayerInfo and Lk.QuestBlock and K.IsQuestCompleted and K.IsOnQuest) then
		say("important", "Quest-Daten fehlen - ohne sie geht die Suche nach der meisten Erfahrung nicht.")
		return
	end
	local p = Lk.PlayerInfo()
	local lvl = p.level or UnitLevel("player")
	local c = col()
	local okZ, here = pcall(function() return K.GetUnitZone and K.GetUnitZone("player") or nil end)
	if not okZ then here = nil end
	local ids, picks, checked, cut = {}, {}, 0, false
	C.Each("quest", function(id) ids[#ids + 1] = id end)
	for _, id in ipairs(ids) do
		if checked >= SCAN_LIMIT then cut = true; break end
		local q = C.Quest(id)
		if type(q) == "table" and q.xp then
			local inLog = K.IsOnQuest(id) and true or false
			local inWindow = q.level and q.level <= lvl + 3 and q.level >= lvl - 8
			if inLog or (here and inWindow) then checked = checked + 1 end
			local ok = inLog
			if not ok and here and inWindow then
				ok = not q.unseen and not hidden(id)
					and not K.IsQuestCompleted(id) and not Lk.QuestBlock(q, p)
					and prereqsDone(q, K) and not waitsForBook(q, K)
					and allowedClass(q, C, ns.Dungeons, p.code, c)
					and questMap(q, C, Lk, p) == here
			end
			if ok then
				local xp = Find.questXp(ns, id, q, lvl, inLog)
				if xp then picks[#picks + 1] = { quest = id, title = q.title, xp = xp } end
			end
		end
	end
	if cut then say("all", "Suche nach " .. SCAN_LIMIT .. " geprüften Quests beendet.") end
	if #picks == 0 then
		say("important", "Keine Quest mit Erfahrung in diesem Gebiet oder im Log gefunden.")
		return
	end
	table.sort(picks, function(a, b)
		if a.xp ~= b.xp then return a.xp > b.xp end
		return a.quest < b.quest
	end)
	for i = 1, math.min(3, #picks) do
		local e = picks[i]
		say("important", tostring(e.title or ("#" .. tostring(e.quest))) .. " - " .. e.xp .. " EP")
	end
	local gid, err = Find.open(ns, "quest", picks[1].quest)
	if not gid then Find.fail(err, "Quest-Führung") end
end

-- Kuerschnerei-Wert des Charakters oder nil. Erst Polestars Compat (Skill-Linie 393, auch mit dem Namen), dann die
-- alte Fertigkeitsliste nach dem Namen "Kuerschnerei" (deutsch) oder "Skinning" (englisch).
function Find.skinSkill()
	local K = Polestar and Polestar.Compat
	if K and K.GetSkillRank then
		local ok, rank = pcall(K.GetSkillRank, 393)
		if ok and tonumber(rank) and rank > 0 then return rank end
	end
	local rank
	pcall(function()
		for i = 1, GetNumSkillLines() do
			local name, header, _, r = GetSkillLineInfo(i)
			if not header and (name == "Kürschnerei" or name == "Skinning") then rank = tonumber(r); return end
		end
	end)
	if rank and rank > 0 then return rank end
	return nil
end

-- Mobdaten fuer Leder, Stoff und Gold: Tnny's Mob Loot, wenn es geladen ist (volle Daten), sonst der eingebaute Auszug
-- aus MobData.lua. Liefert die Tabellen Starter und Forever (je mit .npc) oder nil; alle Zugriffe gehen hierueber.
function Find.mobData()
	local own = SarevocSoftGuider_MobData
	local starter = TnnysMobLoot_Starter or (own and own.starter)
	local forever = TnnysMobLoot_Forever or (own and own.forever)
	return starter, forever
end

-- Beute-Betrachter (Beute.lua): Doppelklick auf einen Gegner ausserhalb des Kampfes. Bleibt mit dem vollen Tnny's Mob Loot aus.
function Find.beuteInit()
	if Find.B and Find.B.init then
		Find.B.CLOTH = Find.CLOTH
		Find.B.profs = function() return Find.craftProfs(Find.rank) end
		Find.B.init(Find.mobData)
	end
end

-- Preise des Auktionshauses (Preise.lua): lesen, Tooltip, zweite Preisspalte im Beutefenster.
function Find.priceInit()
	local P, B = Find.P, Find.B
	if not (P and P.init) then return end
	P.init({ acct = acct, S = function(key) return S()[key] end, say = say,
		changed = function()
			if B and B.refreshSoon then B.refreshSoon() end
			if Find.G and Find.G.changed then Find.G.changed() end
		end })
	if B then B.market, B.priceState = P.market, P.state end
end

-- Liste "Beste Beute" (Gold.lua), mit der auch die Meldungen rechnen (Melder.lua); dazu ihr Knopf im Lootanzeiger
function Find.goldInit()
	if not (Find.G and Find.P and Find.B) then return end
	Find.G.init({ say = say, mobData = Find.mobData, codex = function() return Polestar and Polestar.Codex end, auctionator = Find.auctionator,
		skinCap = Find.skinCap, homeMap = Find.homeMap, place = Find.goldPlace, go = Find.goldGo })
	Find.B.toBest = function() Find.gold(true) end
	if Find.Menu.startNotes then Find.Menu.startNotes() end
end

-- Hoechste Mobstufe, die der Skill haeutet; ohne Skill die Stufe des Spielers. Zweiter Wert: Skill vorhanden.
function Find.skinCap()
	local skill = Find.skinSkill()
	if not skill then return UnitLevel("player") or 1, false end
	if skill <= 100 then return math.floor(skill / 10) + 10, true end
	return math.floor(skill / 5), true
end

-- Normaler Mob mit Spawns (kein Elite, Boss oder Instanzmob)? -> Codex-Eintrag | nil
function Find.plainNpc(C, id)
	local rec = C.Npc(id)
	if type(rec) ~= "table" or rec.elite or rec.boss or (rec.instance and rec.instance ~= "") then return nil end
	if type(rec.spawns) ~= "table" or #rec.spawns == 0 then return nil end
	return rec
end

-- Spawns eines Mobs je Gebiet: { [map] = { n = Anzahl, s = erster Spawn } }
function Find.spawnsByMap(rec)
	local per = {}
	for _, s in ipairs(rec.spawns) do
		if s.map and s.x and s.y then
			local e = per[s.map]
			if e then e.n = e.n + 1 else per[s.map] = { n = 1, s = s } end
		end
	end
	return per
end

-- Leder: die drei Gebiete mit den meisten haeutbaren Mobs im Stufenfenster [cap-8, cap].
function Find.computeSkin(ns)
	local C = ns.Codex
	local cap = Find.skinCap()
	local maps = {}
	for id, raw in pairs((Find.mobData()).npc) do
		local skin, lo, hi = raw[2], raw[5], raw[6]
		if type(skin) == "string" and skin ~= "" and type(hi) == "number" and hi <= cap and hi >= cap - 8 then
			local rec = Find.plainNpc(C, id)
			if rec then
				for map, e in pairs(Find.spawnsByMap(rec)) do
					local m = maps[map]
					if not m then m = { score = 0, list = {} }; maps[map] = m end
					m.score = m.score + e.n
					m.list[#m.list + 1] = { id = id, name = rec.name or raw[4] or ("#" .. id), lo = lo, hi = hi, n = e.n,
						s = e.s, skin = skin }
				end
			end
		end
	end
	local arr = {}
	for map, m in pairs(maps) do arr[#arr + 1] = { map = map, score = m.score, list = m.list } end
	table.sort(arr, function(a, b)
		if a.score ~= b.score then return a.score > b.score end
		return a.map < b.map
	end)
	local picks = {}
	for i = 1, math.min(3, #arr) do
		local m = arr[i]
		table.sort(m.list, function(a, b)
			if a.n ~= b.n then return a.n > b.n end
			return a.id < b.id
		end)
		local lead = m.list[1]
		local names, lo, hi, rate = {}, nil, nil, {}
		for k = 1, math.min(3, #m.list) do
			local e = m.list[k]
			names[#names + 1] = e.name
			lo = lo and math.min(lo, e.lo or lo) or e.lo
			hi = hi and math.max(hi, e.hi or hi) or e.hi
			for part in e.skin:gmatch("[^,]+") do
				local item, pct = part:match("^(%d+):([%d%.]+)")
				item, pct = tonumber(item), tonumber(pct)
				if item and (not rate[item] or rate[item] < (pct or 0)) then rate[item] = pct or 0 end
			end
		end
		local items = {}
		for item, pct in pairs(rate) do items[#items + 1] = { item = item, pct = pct } end
		table.sort(items, function(a, b)
			if a.pct ~= b.pct then return a.pct > b.pct end
			return a.item < b.item
		end)
		local leather, leatherIds = {}, {}
		for k = 1, math.min(3, #items) do
			leather[#leather + 1] = Find.itemName(items[k].item)
			leatherIds[#leatherIds + 1] = items[k].item
		end
		picks[#picks + 1] = { map = m.map, zone = zoneName(m.map), x = lead.s.x, y = lead.s.y,
			f = lead.s.f == "e" and "e" or nil, lead = lead.name, names = table.concat(names, ", "),
			lo = lo, hi = hi, leather = table.concat(leather, ", "), leatherIds = leatherIds, count = #m.list }
	end
	if #picks == 0 then return nil, "noguide" end
	return picks
end

-- Der Preis eines Gegenstands bei Auctionator, nil ohne; ohne itemID nur, ob es ihn gibt
function Find.auctionator(itemID)
	local A = Auctionator
	local v1 = type(A) == "table" and type(A.API) == "table" and A.API.v1
	if type(v1) ~= "table" or not v1.GetAuctionPriceByItemID then return nil end
	if not itemID then return true end
	local ok, p = pcall(v1.GetAuctionPriceByItemID, "SarevocSoftGuider", itemID)
	return ok and type(p) == "number" and p > 0 and p or nil
end

-- Schluessel der Rechnung: aendert sich er, gilt der Merker nicht mehr (Stufe, Skill, Version).
function Find.key(kind)
	if kind == "skin" then return "skin:" .. Find.skinCap() .. ":" .. Find.version end
	local word = kind:match("^%a+")
	local rank = word == "skin" and (Find.skinSkill() or 0) or (Find.KIND[word] and Find.rank(Find.KIND[word].line)) or 0
	return kind .. ":" .. (UnitLevel("player") or 1) .. ":" .. rank .. ":" .. Find.version
end

-- Treffer fuer "skin", "cloth" oder einen Beruf im Gebiet. Je Sitzung im Speicher gemerkt; der Planer (nach /reload) nimmt auch den Merker
-- aus SarevocSoftGuiderCharDB.find, damit der Wiederaufbau des Reiters nicht alle Mobs neu durchgeht.
function Find.get(ns, kind, fromSaved)
	local key = Find.key(kind)
	if Find.mem[key] then return Find.mem[key] end
	local d = db()
	if fromSaved and type(d.find) == "table" then
		local sv = d.find[kind]
		if type(sv) == "table" and sv.key == key and type(sv.picks) == "table" and #sv.picks > 0 then
			Find.mem[key] = sv.picks
			return sv.picks
		end
	end
	local picks, why
	if kind == "skin" then
		picks, why = Find.computeSkin(ns)
	else
		local ok, a, b = pcall(Find.computeNew, ns, kind)
		if ok then
			picks, why = a, b
		else
			say("error", "Rechnung " .. kind .. " ging nicht: " .. tostring(a))
			return nil, "error"
		end
	end
	if not picks then return nil, why end
	Find.mem[key] = picks
	if type(d.find) ~= "table" then d.find = {} end
	d.find[kind] = { key = key, picks = picks }
	return picks
end

-- Planer "sgfind": arg "skin" hat bis zu drei Schritte, je ein goto zum ersten Spawn; "mob<Kennung>" fuehrt zu einem Gegner
-- (Beste Beute), die uebrigen stehen bei der Knopfzeile.
function Find.guide(arg)
	local ns = Polestar
	arg = tostring(arg or "")
	local word, num = arg:match("^(%a+)(%d*)$")
	if word == "party" and num == "" then return Find.partyGuide() end
	if word == "class" and num == "" then
		if not (ns and ns.Codex and ns.Compat and ns.Lookup) then return nil, "missing" end
		local ok, def, why = pcall(Find.classGuide, ns)
		if not ok then say("error", "Klassenquest-Führung ging nicht: " .. tostring(def)); return nil, "error" end
		return def, why
	end
	if word == "mob" and num ~= "" then
		if not (ns and ns.Codex) then return nil, "missing" end
		return Find.mobGuide(tonumber(num))
	end
	if word and ns and ns.Codex and ns.Compat and ((word == "skin" and num ~= "") or (word == "cloth")
		or (Find.KIND[word] and num ~= "")) then
		if word == "cloth" and not (Find.mobData() and (Find.mobData()).npc) then return nil, "missing" end
		local ok, def, why = pcall(Find.zoneGuide, ns, word, arg)
		if not ok then say("error", "Führung " .. arg .. " ging nicht: " .. tostring(def)); return nil, "error" end
		return def, why
	end
	if not (ns and ns.Codex and ns.Compat and Find.mobData() and (Find.mobData()).npc) then return nil, "missing" end
	if arg ~= "skin" then return nil, "unknown" end
	local picks, why = Find.get(ns, arg, true)
	if not picks then return nil, why or "noguide" end
	local steps = {}
	for i, p in ipairs(picks) do
		if i > 3 then break end
		steps[#steps + 1] = { title = p.zone,
			note = "Häutbar: " .. p.names .. " (Stufe " .. Find.levels(p.lo, p.hi) .. ")."
				.. ((p.leather and p.leather ~= "") and (" Leder: " .. p.leather .. ".") or ""),
			goals = { { t = "goto", text = p.lead, map = p.map, x = p.x, y = p.y, f = p.f == "e" and "e" or nil } } }
	end
	if #steps == 0 then return nil, "noguide" end
	return { title = "Leder: beste Gebiete", steps = steps }
end

function Find.skin()
	local ns = Find.ready()
	if not ns then return end
	if not (Find.mobData() and (Find.mobData()).npc) then
		say("important", "Für die Leder-Suche fehlen die Beutedaten. Starte WoW einmal ganz neu.")
		return
	end
	local _, has = Find.skinCap()
	if not has then say("important", "Du hast kein Kürschnern gelernt.") end
	local picks = Find.get(ns, "skin")
	if not picks then
		say("important", "Keine häutbaren Mobs für deine Stufe gefunden.")
		return
	end
	local p = picks[1]
	say("important", "Leder: bestes Gebiet " .. p.zone .. " (" .. p.count .. " häutbare Mobs Stufe "
		.. Find.levels(p.lo, p.hi) .. ").")
	Find.stockSay(p.leatherIds)
	local gid, err = Find.open(ns, "sgfind", "skin", nil, nil, { map = p.map })
	if not gid then Find.fail(err, "Leder-Suche") end
end

-- Beste Beute (Gold.lua): die Liste oeffnen, oder mit show immer zeigen
function Find.gold(show)
	if not Find.ready() then return end
	if not (Find.mobData() and (Find.mobData()).npc) then
		say("important", "Für \"Beste Beute\" fehlen die Beutedaten. Starte WoW einmal ganz neu.")
		return
	end
	if show then Find.G.show() else Find.G.toggle() end
end

-- Karte, auf der die meisten Exemplare eines Gegners stehen
function Find.homeMap(id)
	local rec = Polestar.Codex.Npc(id)
	local best, n
	for map, e in pairs(rec and rec.spawns and Find.spawnsByMap(rec) or {}) do
		if not n or e.n > n or (e.n == n and map < best) then best, n = map, e.n end
	end
	return best
end

-- Wo man ihn am besten sucht: auf dieser Karte der Platz mit den meisten Nachbarn (im Umkreis von 4 Hundertsteln der Karte).
-- Dazu sein Eintrag.
function Find.mobSpot(id)
	local rec, map = Polestar.Codex.Npc(id), Find.homeMap(id)
	local here, best, most = {}, nil, 0
	for _, s in ipairs(map and rec.spawns or {}) do
		if s.map == map and s.x and s.y then here[#here + 1] = s end
	end
	for _, a in ipairs(here) do
		local n = 0
		for _, b in ipairs(here) do
			if a.f == b.f and (a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 <= 16 then n = n + 1 end
		end
		if n > most then best, most = a, n end
	end
	return best, rec
end

function Find.mobGuide(id)
	local s, rec = Find.mobSpot(id)
	if not s then return nil, "noguide" end
	local name = rec.name or ("#" .. id)
	return { title = "Farmen: " .. name, steps = { { title = name,
		note = "Stufe " .. Find.levels(rec.level, rec.levelMax) .. "." .. (Find.G and Find.G.hint(id) or ""),
		goals = { { t = "goto", text = name, map = s.map, x = s.x, y = s.y, f = s.f == "e" and "e" or nil } } } } }
end

-- Ort einer Zeile der Bestenliste: Gebiet und Stufe, oder der Dungeon, bei mehreren Fluegeln mit dem richtigen
function Find.goldPlace(row)
	if not row.inst then return zoneName(row.map) .. ", Stufe " .. Find.levels(row.lo, row.hi) end
	local Dg = Polestar.Dungeons
	local d = Dg and Dg.Load and Dg.Load() and Dg.Get(row.inst) or Polestar.Codex.Instance(row.inst)
	local name = d and d.name or row.inst
	for _, o in ipairs(row.wing and Find.ENT[row.inst] or {}) do
		if o.wing == row.wing then return name .. " (" .. o.name .. ")" end
	end
	return name
end

-- Zu einer Zeile der Bestenliste fuehren: zum Gegner, im Dungeon zum Eingang (mit Fluegel zu dem, in dem er steht)
function Find.goldGo(row)
	local ns = Find.ready()
	if not ns then return false end
	local gid, err, line
	if row.inst then
		for i, o in ipairs(row.wing and Find.ENT[row.inst] or {}) do
			if o.wing == row.wing then
				local d = db()
				d.entrance = type(d.entrance) == "table" and d.entrance or {}
				d.entrance[row.inst] = i
			end
		end
		local name, en, e
		name, en, e, line = Find.entTold(row.inst)
		e = e or {}
		gid, err = Find.open(ns, DUNGEON_PLANNER, row.inst, nil, nil,
			{ title = "Dungeon: " .. name .. (en and (" (" .. en .. ")") or ""), map = e.map, x = e.x, y = e.y, f = e.f, inst = true })
	else
		local s = Find.mobSpot(row.id) or {}
		gid, err = Find.open(ns, "sgfind", "mob" .. row.id, nil, nil, { title = row.name, map = s.map, x = s.x, y = s.y, f = s.f })
		line = "Polestar führt dich zu " .. row.name .. " (" .. Find.goldPlace(row) .. ")."
	end
	if gid then say("important", line) else Find.fail(err, "Der Weg zu " .. row.name) end
	return gid ~= nil
end

---------------------------------------------------------------------------
-- Knopfzeile: bis zu 10 Symbolknoepfe je Reihe in der Leiste (Rest in einer zweiten Reihe darunter), je Charakter automatisch nach Klasse und Berufen oder
-- von Hand gewaehlt (SarevocSoftGuiderCharDB.iconBar). Die Knoepfe rufen dieselben Funktionen wie das Suchfeld. Alles haengt
-- an der Tabelle Find (Grenze von 200 Locals). Planer "sgfind" kennt jetzt auch "class", "skin<map>", "herb<map>",
-- "ore<map>", "fish<map>", "cloth<map>" und "cloth"; die Treffer der Rechnungen stehen in SarevocSoftGuiderCharDB.find.
---------------------------------------------------------------------------

Find.QMARK = "Interface\\Icons\\INV_Misc_QuestionMark"
Find.KIND = {
	herb = { line = 182, name = "Kräuter" },
	ore = { line = 186, name = "Erz" },
	fish = { line = 356, name = "Fischschwärme" },
}
Find.TITLE = {
	skin = "Leder im Gebiet", herb = "Kräuter: Fundstellen", ore = "Erz: Fundstellen",
	fish = "Fischschwärme: Fundstellen", cloth = "Stoff: beste Mobs",
}
Find.CLASSNAME = {
	SHAMAN = "Totem-Quests", WARLOCK = "Dämonen-Quests", WARRIOR = "Haltungs-Quests", DRUID = "Gestalt-Quests",
	ROGUE = "Schurken-Quests", PALADIN = "Paladin-Quests", HUNTER = "Jäger-Quests", MAGE = "Magier-Quests",
	PRIEST = "Priester-Quests",
}
Find.CLOTH = { [2589] = true, [2592] = true, [4306] = true, [4338] = true, [14047] = true }
Find.DIGITS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWYabcdefghijklmnopqrstuvwy+/"

function Find.yes() return true end

-- Skill-Rang einer Skill-Linie (Polestars Compat) oder 0.
function Find.rank(line)
	local K = Polestar and Polestar.Compat
	if not (K and K.GetSkillRank) then return 0 end
	local ok, r = pcall(K.GetSkillRank, line)
	return (ok and tonumber(r)) or 0
end

-- Symbol eines Items: C_Item.GetItemIconByID oder GetItemIcon, je nachdem was es gibt.
function Find.itemIcon(id)
	local fn = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
	if not fn then return nil end
	local ok, tex = pcall(fn, id)
	if ok and tex then return tex end
	return nil
end

-- Das Gebiet, in dem gesucht wird: das gespielte, sonst das aktuelle.
function Find.zoneHere(ns)
	local z = playedZone()
	if z then return z end
	local K = ns.Compat
	local ok, m = pcall(K.GetUnitZone, "player")
	return ok and m or nil
end

function Find.round(v)
	return math.floor(v * 10 + 0.5) / 10
end

-- Punkte aus Polestars Kodierung (NodeData): je vier Zeichen x, y in 3599stel der Karte, Basis 60. Haengt
-- { x, y, tag, frame } in Prozent der Karte an `out` an.
function Find.decode(digits, out, tag, frame)
	local v = Find.VAL
	if not v then
		v = {}
		for i = 1, #Find.DIGITS do v[Find.DIGITS:byte(i)] = i - 1 end
		Find.VAL = v
	end
	for i = 1, #digits - 3, 4 do
		local a, b, c, d = digits:byte(i, i + 3)
		local va, vb, vc, vd = v[a], v[b], v[c], v[d]
		if va and vb and vc and vd then
			out[#out + 1] = { (va * 60 + vb) / 3599 * 100, (vc * 60 + vd) / 3599 * 100, tag, frame }
		end
	end
	return out
end

-- Die dichtesten Gitterzellen (Kantenlaenge 8 Prozent der Karte, also 0.08) der Punkte, hoechstens n; die Mitten
-- liegen mindestens 6 Prozent auseinander. Je Zelle: x, y (Mittel), n, tags (Zahl je Tag), f (Rahmen des ersten Punkts).
function Find.clusters(pts, n)
	local cells = {}
	for _, p in ipairs(pts) do
		local k = math.floor(p[1] / 8) * 100 + math.floor(p[2] / 8)
		local c = cells[k]
		if not c then
			c = { k = k, n = 0, sx = 0, sy = 0, tags = {} }
			cells[k] = c
		end
		c.n = c.n + 1
		c.sx = c.sx + p[1]
		c.sy = c.sy + p[2]
		if p[3] then c.tags[p[3]] = (c.tags[p[3]] or 0) + 1 end
		c.f = c.f or p[4]
	end
	local arr = {}
	for _, c in pairs(cells) do
		c.x, c.y = c.sx / c.n, c.sy / c.n
		arr[#arr + 1] = c
	end
	table.sort(arr, function(a, b)
		if a.n ~= b.n then return a.n > b.n end
		return a.k < b.k
	end)
	local out = {}
	for _, c in ipairs(arr) do
		if #out >= n then break end
		local near = false
		for _, o in ipairs(out) do
			if (o.x - c.x) ^ 2 + (o.y - c.y) ^ 2 < 36 then near = true; break end
		end
		if not near then out[#out + 1] = c end
	end
	return out
end

-- Namen (hoechstens `max`, ohne Doppelte) zu Item-IDs.
function Find.nameList(ids, max)
	local out, seen = {}, {}
	for _, id in ipairs(ids or {}) do
		if #out >= max then break end
		local name = Find.itemName(id)
		if not seen[name] then
			seen[name] = true
			out[#out + 1] = name
		end
	end
	return table.concat(out, ", ")
end

---------------------------------------------------------------------------
-- Leveln
---------------------------------------------------------------------------

-- Bestes Gebiet zum Leveln: Polestars Rangliste (survey/ranked) plus das Gebiet, in dem der Spieler steht, mit denselben
-- Toren und Faktor 1. Ausgeblendete Gebiete zaehlen nicht. Oeffnet das beste wie "Gebiet prüfen".
function Find.level()
	local ns = Find.ready()
	if not ns then return end
	if ns.Codex.Load then ns.Codex.Load() end
	local K = ns.Compat
	local here = K.GetUnitZone and K.GetUnitZone("player") or nil
	local zones = survey()
	local list = {}
	for _, z in ipairs(ranked(zones, here)) do
		if not zoneHidden(z.map) then list[#list + 1] = z end
	end
	local z = here and zones[here]
	if z and not zoneHidden(here) then
		local cc = col()
		local _, bandHi = levelBand(ns.Lookup.PlayerInfo())
		local lo, hi = levelsOf(here)
		local withLevels = ns.Maps and ns.Maps.GetZoneLevels
		if z.n >= cc.minHere and z.share < cc.worn / 100 and (lo or not withLevels) and not (hi and hi < bandHi - 2) then
			z.lo, z.hi = lo, hi
			z.score = z.w * (1 - z.share)
			list[#list + 1] = z
			table.sort(list, function(a, b) return a.score > b.score end)
		end
	end
	local best = list[1]
	if not best then
		say("important", "Kein passendes Gebiet zum Leveln gefunden.")
		return
	end
	local text = "Leveln " .. (grouped() and "mit Gruppe" or "allein") .. ": " .. zoneName(best.map) .. " - "
		.. best.n .. " Quests, Stufe " .. Find.levels(best.lo, best.hi) .. "."
	local rest = {}
	for i = 2, math.min(3, #list) do rest[#rest + 1] = zoneName(list[i].map) .. " (" .. list[i].n .. ")" end
	if #rest > 0 then text = text .. " Danach: " .. table.concat(rest, ", ") .. "." end
	say("important", text)
	openZone(best.map)
end

---------------------------------------------------------------------------
-- Klassenquest
---------------------------------------------------------------------------

function Find.classTitle()
	local _, cls = UnitClass("player")
	return Find.CLASSNAME[cls] or "Klassenquests"
end

-- Offene Klassenquests: { p, take = { { quest, forTitle } }, log = { ... }, later = { { title, minLevel } } }.
-- Eine Quest, deren Vorquests nicht erledigt sind, wird durch das erste offene Glied ihrer Kette vertreten
-- (forTitle nennt dann die Klassenquest). Nicht erledigt, nicht abgebrochen, nicht fuer andere Fraktion, Volk oder
-- Beruf. nil, wenn Polestars Lookup die Werkzeuge nicht hat.
function Find.classTodo(ns)
	local C, Lk, K = ns.Codex, ns.Lookup, ns.Compat
	if not (C.Each and C.Quest and Lk.PlayerInfo and Lk.QuestBlock and Lk.QuestFor and K.IsQuestCompleted and K.IsOnQuest) then
		return nil
	end
	local p = Lk.PlayerInfo()
	local lvl = p.level or 1
	local ids = {}
	C.Each("quest", function(id) ids[#ids + 1] = id end)
	table.sort(ids)
	local out = { p = p, take = {}, log = {}, later = {} }
	local seen = {}
	for _, id in ipairs(ids) do
		local q = C.Quest(id)
		local who = (type(q) == "table" and not q.unseen) and Lk.QuestFor(q) or nil
		local mine = false
		for _, c in ipairs(who and who.classes or {}) do
			if c == p.class then mine = true end
		end
		local why = mine and Lk.QuestBlock(q, p) or nil
		if mine and not K.IsQuestCompleted(id) and not hidden(id) and (why == nil or why == "level") then
			local link, hops = q, 0
			while link and not prereqsDone(link, K) and hops < 10 do
				local nextId
				for _, pid in ipairs(link.pre or {}) do
					if not K.IsQuestCompleted(pid) then nextId = pid; break end
				end
				if not nextId then nextId = (link.preAny or {})[1] end
				link = nextId and C.Quest(nextId) or nil
				hops = hops + 1
				if type(link) ~= "table" then link = nil end
			end
			local lid = link and link.id
			if lid and not seen[lid] and not hidden(lid) then
				local forTitle = link ~= q and (q.title or "?") or nil
				if inLog(lid, K) then
					seen[lid] = true
					out.log[#out.log + 1] = { quest = link, forTitle = forTitle }
				elseif not K.IsOnQuest(lid) and not K.IsQuestCompleted(lid) then
					local lwhy = link == q and why or Lk.QuestBlock(link, p)
					local min = link.minLevel or 1
					if lwhy == nil and min <= lvl then
						seen[lid] = true
						out.take[#out.take + 1] = { quest = link, forTitle = forTitle }
					elseif (lwhy == nil or lwhy == "level") and min > lvl and min <= lvl + 10 then
						seen[lid] = true
						out.later[#out.later + 1] = { title = q.title or "?", minLevel = min }
					end
				end
			end
		end
	end
	table.sort(out.take, function(a, b)
		local la, lb = a.quest.minLevel or 1, b.quest.minLevel or 1
		if la ~= lb then return la < lb end
		return a.quest.id < b.quest.id
	end)
	return out
end

-- Titel der Klassenquests fuer den Chat: erst annehmbare, dann die im Log.
function Find.classTitles(todo)
	local out, seen = {}, {}
	local function add(e)
		local t = e.forTitle or e.quest.title or "?"
		if not seen[t] then
			seen[t] = true
			out[#out + 1] = t
		end
	end
	for _, e in ipairs(todo.take) do add(e) end
	for _, e in ipairs(todo.log) do add(e) end
	return out
end

-- Planer "sgfind" mit "class": Annehmen-Schritte nach Questgeber (Geber im Gebiet zuerst, nach Naehe), Quests im Log
-- je ein Schritt, spaetere Quests als Hinweis. Aufbau wie prequestGuide.
function Find.classGuide(ns)
	local C, Lk, K = ns.Codex, ns.Lookup, ns.Compat
	local todo = Find.classTodo(ns)
	if not todo then return nil, "missing" end
	local p = todo.p
	local okZ, zone = pcall(K.GetUnitZone, "player")
	if not okZ then zone = nil end
	local givers, list = {}, {}
	for _, e in ipairs(todo.take) do
		local g = zone and giverIn(e.quest, zone, C, Lk, p) or nil
		if not g then g = giverAnywhere(e.quest, C, Lk, p) end
		if g then
			local ge = givers[g.npc]
			if not ge then
				ge = g
				ge.entries = {}
				givers[g.npc] = ge
				list[#list + 1] = ge
			end
			ge.entries[#ge.entries + 1] = e
		end
	end
	local inside, away = {}, {}
	for _, ge in ipairs(list) do
		if zone and ge.map == zone then inside[#inside + 1] = ge else away[#away + 1] = ge end
	end
	table.sort(away, function(a, b)
		local na, nb = zoneName(a.map), zoneName(b.map)
		if na ~= nb then return na < nb end
		return tostring(a.name) < tostring(b.name)
	end)
	local from
	local route = {}
	if #inside > 0 then
		table.sort(inside, function(a, b) return #a.entries > #b.entries end)
		local cx, cy
		if K.GetPlayerMapPosition then
			local _, px, py = K.GetPlayerMapPosition()
			if px and py then
				cx, cy = px, py
				from = { map = zone, x = px, y = py }
			end
		end
		if not cx then cx, cy = inside[1].x, inside[1].y end
		takeNearest(inside, route, cx, cy)
	elseif zone and K.GetPlayerMapPosition then
		local _, px, py = K.GetPlayerMapPosition()
		if px and py then from = { map = zone, x = px, y = py } end
	end
	for _, ge in ipairs(away) do
		if #route < MAX_STOPS then route[#route + 1] = ge end
	end
	local steps = {}
	for _, ge in ipairs(route) do
		local goals, levels, lines = {}, {}, {}
		for _, e in ipairs(ge.entries) do
			local q = e.quest
			goals[#goals + 1] = { t = "accept", quest = q.id, title = q.title, npc = ge.npc, npcName = ge.name,
				map = ge.map, x = ge.x, y = ge.y, f = ge.f, minLevel = q.minLevel }
			levels[#levels + 1] = tostring(q.level or "?")
			if e.forTitle then
				lines[#lines + 1] = "\"" .. (q.title or "?") .. "\" (Vorquest für \"" .. e.forTitle .. "\")."
			else
				lines[#lines + 1] = "\"" .. (q.title or "?") .. "\"."
			end
		end
		local where = (zone and ge.map ~= zone) and ("Steht in " .. zoneName(ge.map) .. ". ") or ""
		steps[#steps + 1] = { title = ge.name or "Questgeber",
			note = where .. "Klassenquest: " .. table.concat(lines, " ") .. " Stufe " .. table.concat(levels, ", ")
				.. ".",
			goals = goals }
	end
	for _, e in ipairs(todo.log) do
		local lead = "Im Questlog - Klassenquest" .. (e.forTitle and (" (Vorquest für \"" .. e.forTitle .. "\")") or "") .. "."
		local step = questLogStep(e.quest, Lk, from, lead)
		if step then steps[#steps + 1] = step end
	end
	if #todo.later > 0 then
		local names = {}
		for _, e in ipairs(todo.later) do names[#names + 1] = "Später: " .. e.title .. " (ab Stufe " .. e.minLevel .. ")" end
		local hint = table.concat(names, ", ") .. "."
		if steps[1] then
			steps[1].note = (steps[1].note and (steps[1].note .. " ") or "") .. hint
		else
			say("all", hint)
		end
	end
	if #steps == 0 then return nil, "noguide" end
	return { title = Find.classTitle(), steps = steps }
end

function Find.class()
	local ns = Find.ready()
	if not ns then return end
	if ns.Codex.Load then ns.Codex.Load() end
	local todo = Find.classTodo(ns)
	if not todo then
		say("important", "Die Klassenquest-Suche braucht Polestars Lookup - das gibt es hier nicht.")
		return
	end
	local titles = Find.classTitles(todo)
	if #titles == 0 then
		if #todo.later > 0 then
			local names = {}
			for _, e in ipairs(todo.later) do names[#names + 1] = e.title .. " (ab Stufe " .. e.minLevel .. ")" end
			say("important", "Noch keine Klassenquest für deine Stufe. Später: " .. table.concat(names, ", ") .. ".")
		else
			say("important", "Keine offenen Klassenquests in Reichweite.")
		end
		return
	end
	local first = {}
	for i = 1, math.min(3, #titles) do first[i] = titles[i] end
	say("important", Find.classTitle() .. ": " .. table.concat(first, ", ") .. ".")
	local gid, err = Find.open(ns, "sgfind", "class")
	if not gid then Find.fail(err, "Klassenquest-Führung") end
end

---------------------------------------------------------------------------
-- Leder im Gebiet, Kraeuter, Erz, Fischschwaerme, Stoff
---------------------------------------------------------------------------

-- Haeutbare Mobs im Gebiet `zone` (hoechste Stufe nicht ueber der Kuerschner-Grenze, bevorzugt ab Grenze - 10):
-- Polestars NodeData.beasts (Stufe und Spawns) mit Codex.Npc fuer Namen und Elite-Filter; fehlt das, die
-- Tnny-Daten wie computeSkin. Die dichtesten Zellen werden zu bis zu 4 Treffern.
function Find.skinPicks(ns, zone)
	local C = ns.Codex
	if C.Load then C.Load() end
	local cap = Find.skinCap()
	local D = ns.NodeData
	local starter = Find.mobData()
	starter = starter and starter.npc
	local cands = {}
	for id, b in pairs(D and D.beasts or {}) do
		local digits, frame
		for map, fr, dg in tostring(b[3] or ""):gmatch("(%d+)([el]):([^;]+)") do
			if tonumber(map) == zone then digits, frame = dg, fr == "e" and "e" or nil end
		end
		if digits then
			local rec = C.Npc(id)
			local rok = type(rec) == "table"
			if not (rok and (rec.elite or rec.boss or (rec.instance and rec.instance ~= ""))) then
				local lo = (rok and rec.level) or tonumber(b[2])
				local hi = (rok and (rec.levelMax or rec.level)) or tonumber(b[2])
				if hi and hi <= cap then
					local raw = starter and starter[id]
					cands[id] = { id = id, name = (rok and rec.name) or b[1], lo = lo, hi = hi,
						skin = type(raw) == "table" and type(raw[2]) == "string" and raw[2] or nil,
						pts = Find.decode(digits, {}, id, frame) }
				end
			end
		end
	end
	if not next(cands) and starter then
		for id, raw in pairs(starter) do
			local skin, lo, hi = raw[2], raw[5], raw[6]
			if type(skin) == "string" and skin ~= "" and type(hi) == "number" and hi <= cap then
				local rec = Find.plainNpc(C, id)
				if rec then
					local pts = {}
					for _, s in ipairs(rec.spawns) do
						if s.map == zone and s.x and s.y then pts[#pts + 1] = { s.x, s.y, id, s.f == "e" and "e" or nil } end
					end
					if #pts > 0 then
						cands[id] = { id = id, name = rec.name or raw[4] or ("#" .. id), lo = lo, hi = hi, skin = skin, pts = pts }
					end
				end
			end
		end
	end
	if not next(cands) then return nil, "noguide" end
	local pref = {}
	for id, c in pairs(cands) do
		if c.hi >= cap - 10 then pref[id] = c end
	end
	if next(pref) then cands = pref end
	local pts = {}
	for _, c in pairs(cands) do
		for _, pt in ipairs(c.pts) do pts[#pts + 1] = pt end
	end
	local zname = zoneName(zone)
	local picks = {}
	for _, cl in ipairs(Find.clusters(pts, 4)) do
		local tags = {}
		for id, n in pairs(cl.tags) do tags[#tags + 1] = { id = id, n = n } end
		table.sort(tags, function(a, b)
			if a.n ~= b.n then return a.n > b.n end
			return a.id < b.id
		end)
		local names, lo, hi, rate = {}, nil, nil, {}
		for k = 1, math.min(3, #tags) do
			local c = cands[tags[k].id]
			names[#names + 1] = c.name
			lo = lo and math.min(lo, c.lo or lo) or c.lo
			hi = hi and math.max(hi, c.hi or hi) or c.hi
			for part in (c.skin or ""):gmatch("[^,]+") do
				local item, pct = part:match("^(%d+):([%d%.]+)")
				item, pct = tonumber(item), tonumber(pct)
				if item and (not rate[item] or rate[item] < (pct or 0)) then rate[item] = pct or 0 end
			end
		end
		local items = {}
		for item, pct in pairs(rate) do items[#items + 1] = { item = item, pct = pct } end
		table.sort(items, function(a, b)
			if a.pct ~= b.pct then return a.pct > b.pct end
			return a.item < b.item
		end)
		local leather = {}
		for k = 1, math.min(3, #items) do leather[k] = items[k].item end
		picks[#picks + 1] = { map = zone, zone = zname, x = Find.round(cl.x), y = Find.round(cl.y), f = cl.f,
			lead = names[1], title = names[2] and (names[1] .. ", " .. names[2]) or names[1],
			names = table.concat(names, ", "), lo = lo, hi = hi, leather = leather }
	end
	if #picks == 0 then return nil, "noguide" end
	return picks
end

-- Knotenarten (NodeData.kinds) der Linie, die der Skill schafft; bevorzugt ab Skill - 50 (geben noch Skillpunkte).
-- Fischschwaerme: alle Gewaesser bis zum Skill. -> { { key, skill, icon, items } }
function Find.nodeKinds(ns, word)
	local D = ns.NodeData
	local info = Find.KIND[word]
	local skill = Find.rank(info.line)
	local all, near = {}, {}
	for i, k in ipairs(D and D.kinds or {}) do
		local need = tonumber(k[3]) or 1
		if k[2] == info.line and need <= skill then
			local icon = (tonumber(k[5]) or 0) ~= 0 and tonumber(k[5]) or nil
			local e = { key = i, skill = need, icon = icon, items = tostring(k[6] or "") }
			all[#all + 1] = e
			if need >= skill - 50 then near[#near + 1] = e end
		end
	end
	if info.line ~= 356 and #near > 0 then return near end
	return all
end

-- Zahl der Fundpunkte der Arten in einem Gebiet (vier Zeichen je Punkt).
function Find.nodeCount(D, kinds, map)
	local text = D.maps and D.maps[map]
	if type(text) ~= "string" then return 0 end
	local n = 0
	for _, k in ipairs(kinds) do
		local digits = text:match(";" .. k.key .. ":([^;]+)")
		if digits then n = n + math.floor(#digits / 4) end
	end
	return n
end

-- Welches Gebiet fuer Kraeuter/Erz/Fisch: das gespielte oder aktuelle; ohne Punkte dort das Gebiet desselben
-- Kontinents mit den meisten (moved = das uebersprungene Gebiet). nil, Grund: "missing", "skill", "none".
function Find.gatherPlan(ns, word)
	local D = ns.NodeData
	if not (D and D.kinds and D.maps) then return nil, "missing" end
	local kinds = Find.nodeKinds(ns, word)
	if #kinds == 0 then return nil, "skill" end
	local zone = Find.zoneHere(ns)
	local n = zone and Find.nodeCount(D, kinds, zone) or 0
	if n > 0 then return { map = zone, n = n } end
	local cont = zone and continentOf(zone)
	local best, bestN
	for m in pairs(D.maps) do
		if not cont or continentOf(m) == cont then
			local c = Find.nodeCount(D, kinds, m)
			if c > 0 and (not bestN or c > bestN or (c == bestN and m < best)) then best, bestN = m, c end
		end
	end
	if not best then return nil, "none" end
	return { map = best, n = bestN, moved = zone }
end

-- Treffer fuer Kraeuter/Erz/Fisch in Gebiet `map`: bis zu 4 dichteste Zellen; `items` sind die Item-IDs der Arten
-- (nach Skill absteigend), die der Planer als sammelbares Ziel anhaengt, damit Polestar die Fundpunkte zeigt.
function Find.gatherPicks(ns, word, map)
	local D = ns.NodeData
	local kinds = Find.nodeKinds(ns, word)
	local text = D and D.maps and D.maps[map]
	if #kinds == 0 or type(text) ~= "string" then return nil, "noguide" end
	local frame = text:sub(1, 1) == "e" and "e" or nil
	local pts, have, total = {}, {}, 0
	for _, k in ipairs(kinds) do
		local digits = text:match(";" .. k.key .. ":([^;]+)")
		if digits then
			local n = math.floor(#digits / 4)
			Find.decode(digits, pts, nil, frame)
			total = total + n
			have[#have + 1] = { k = k, n = n }
		end
	end
	table.sort(have, function(a, b)
		if a.k.skill ~= b.k.skill then return a.k.skill > b.k.skill end
		return a.k.key < b.k.key
	end)
	local items, seen = {}, {}
	for _, h in ipairs(have) do
		local id = h.k.icon
		if id and not h.k.items:find("%f[%d]" .. id .. "%f[%D]") then id = tonumber(h.k.items:match("%d+")) end
		if id and not seen[id] and #items < 3 then
			seen[id] = true
			items[#items + 1] = id
		end
	end
	local zname = zoneName(map)
	local picks = {}
	for _, cl in ipairs(Find.clusters(pts, 4)) do
		picks[#picks + 1] = { map = map, zone = zname, x = Find.round(cl.x), y = Find.round(cl.y), f = cl.f or frame,
			count = total, items = items }
	end
	if #picks == 0 then return nil, "noguide" end
	return picks
end

-- Stoff: Mobs der Stufe [Stufe - 6, Stufe] mit Stoffdrops (Tnny-Daten). Punkte = Summe der Stoffprozente mal
-- Zahl der Spawns (hoechstens 20). Mit `zone`: nur Spawns dort, Stoffchance mindestens 5 Prozent;
-- ohne: das beste Gebiet je Mob.
function Find.clothPicks(ns, zone)
	local C = ns.Codex
	local starter = Find.mobData()
	starter = starter and starter.npc
	if not starter then return nil, "missing" end
	if C.Load then C.Load() end
	local lvl = UnitLevel("player") or 1
	local scored = {}
	for id, raw in pairs(starter) do
		local drops, hi = raw[1], raw[6]
		if type(drops) == "string" and type(hi) == "number" and hi <= lvl and hi >= lvl - 6 then
			local pct, found = 0, {}
			for part in drops:gmatch("[^,]+") do
				local item, p, flag = part:match("^(%d+):([%d%.]+):?(%a*)$")
				item = tonumber(item)
				if item and Find.CLOTH[item] and flag ~= "q" then
					pct = pct + tonumber(p)
					found[#found + 1] = { item = item, pct = tonumber(p) }
				end
			end
			if pct > 0 and (not zone or pct >= 5) then
				local rec = Find.plainNpc(C, id)
				if rec then
					local per = Find.spawnsByMap(rec)
					local map, e
					if zone then
						map, e = zone, per[zone]
					else
						for m, v in pairs(per) do
							if not e or v.n > e.n or (v.n == e.n and m < map) then map, e = m, v end
						end
					end
					if e then
						table.sort(found, function(a, b)
							if a.pct ~= b.pct then return a.pct > b.pct end
							return a.item < b.item
						end)
						local keep = {}
						for k = 1, math.min(2, #found) do keep[k] = found[k] end
						scored[#scored + 1] = { score = pct * math.min(zone and e.n or (rec.spawnCount or #rec.spawns), 20),
							id = id, map = map, zone = zoneName(map), x = Find.round(e.s.x), y = Find.round(e.s.y),
							f = e.s.f == "e" and "e" or nil, lead = rec.name or raw[4] or ("#" .. id), lo = raw[5], hi = hi,
							pct = pct, cloth = keep }
					end
				end
			end
		end
	end
	table.sort(scored, function(a, b)
		if a.score ~= b.score then return a.score > b.score end
		return a.id < b.id
	end)
	local picks = {}
	for i = 1, math.min(3, #scored) do
		local e = scored[i]
		e.score = nil
		picks[i] = e
	end
	if #picks == 0 then return nil, "noguide" end
	return picks
end

-- Rechnung fuer "skin<map>", "herb<map>", "ore<map>", "fish<map>", "cloth<map>", "cloth".
function Find.computeNew(ns, kind)
	local word, num = kind:match("^(%a+)(%d*)$")
	local map = tonumber(num)
	if word == "skin" and map then return Find.skinPicks(ns, map) end
	if word == "cloth" then return Find.clothPicks(ns, map) end
	if word and Find.KIND[word] and map then return Find.gatherPicks(ns, word, map) end
	return nil, "unknown"
end

-- Note eines Schritts aus dem Treffer (Namen erst beim Bauen aufgeloest, damit nichts Unfertiges gespeichert wird).
function Find.pickNote(word, p)
	if word == "skin" then
		local leather = Find.nameList(p.leather, 3)
		return "Häutbar: " .. tostring(p.names) .. " (Stufe " .. Find.levels(p.lo, p.hi) .. ")."
			.. (leather ~= "" and (" Leder: " .. leather .. ".") or "")
	elseif word == "cloth" then
		local parts = {}
		for _, c in ipairs(p.cloth or {}) do parts[#parts + 1] = Find.itemName(c.item) .. " " .. string.format("%.0f", c.pct) .. " %" end
		return "Stoff: " .. table.concat(parts, ", ") .. " von " .. tostring(p.lead) .. " (Stufe "
			.. Find.levels(p.lo, p.hi) .. ") in " .. tostring(p.zone) .. "."
	end
	local info = Find.KIND[word]
	return info.name .. ": " .. Find.nameList(p.items, 3) .. " - " .. tostring(p.count) .. " Fundpunkte in " .. tostring(p.zone) .. "."
end

-- Planer "sgfind" fuer die neuen Argumente: bis zu 4 (Stoff 3) goto-Schritte; bei Kraeuter, Erz und Fisch je ein
-- optionales Sammelziel der Art, das Polestars Fundpunkt-Markierungen auf Karte und Minikarte anschaltet.
function Find.zoneGuide(ns, word, arg)
	local picks, why = Find.get(ns, arg, true)
	if not picks then return nil, why or "noguide" end
	local info = Find.KIND[word]
	local steps = {}
	for i, p in ipairs(picks) do
		if i > (word == "cloth" and 3 or 4) then break end
		local title
		if word == "skin" then title = p.title
		elseif word == "cloth" then title = p.lead
		else title = info.name .. " - " .. tostring(p.zone) end
		local goals = { { t = "goto", text = title, map = p.map, x = p.x, y = p.y, f = p.f == "e" and "e" or nil } }
		if info then
			for _, id in ipairs(p.items or {}) do
				goals[#goals + 1] = { t = "collect", item = id, itemName = Find.itemName(id), count = 20, optional = true,
					gather = { skillLine = info.line } }
			end
		end
		steps[#steps + 1] = { title = title, note = Find.pickNote(word, p), goals = goals }
	end
	if #steps == 0 then return nil, "noguide" end
	return { title = Find.TITLE[word], steps = steps }
end

-- Leder-Knopf, Teil 1: Leder im Gebiet, in dem der Spieler steht (nicht im gefuehrten). Ohne Treffer kein Rueckfall.
function Find.leatherHere()
	local ns = Find.ready()
	if not ns then return end
	local ok, zone = pcall(ns.Compat.GetUnitZone, "player")
	if not (ok and zone) then say("important", "Gebiet nicht erkannt."); return end
	local picks = Find.get(ns, "skin" .. zone)
	if not picks then
		say("important", "In " .. zoneName(zone) .. " gibt es nichts zu häuten.")
		return
	end
	local p = picks[1]
	say("important", "Leder in " .. p.zone .. ": " .. p.names .. " (Stufe " .. Find.levels(p.lo, p.hi) .. ").")
	Find.stockSay(p.leather)
	local gid, err = Find.open(ns, "sgfind", "skin" .. zone, nil, nil, { map = zone })
	if not gid then Find.fail(err, "Leder-Suche") end
end

-- Fliegt der Spieler (Flugpunkt-Taxi oder eigenes Fliegen)?
function Find.flying()
	if UnitOnTaxi and UnitOnTaxi("player") then return true end
	return (IsFlying and IsFlying()) and true or false
end

-- Die gewaehlte Suche ("here" oder "best") ausfuehren; im Flug erst nach der Landung (Pruefung je Sekunde, nach
-- 10 Minuten still aufgegeben, eine neue Wahl ersetzt die wartende).
function Find.leatherRun(which)
	Find.lockClear("menu") -- Zeile eines Menues: ein Klick des Spielers; die Suche setzt ggf. einen neuen festen Weg
	local function go()
		if which == "best" then Find.skin() else Find.leatherHere() end
	end
	if Find.leatherTicker then Find.leatherTicker:Cancel(); Find.leatherTicker = nil end
	if not Find.flying() then go(); return end
	say("important", "Du fliegst gerade - ich suche, sobald du gelandet bist.")
	local waited = 0
	local gen = Find.lockGen -- ein Klick auf einen anderen Knopf in der Zwischenzeit (Find.lockClear) verwirft die wartende Suche
	Find.leatherTicker = C_Timer.NewTicker(1, function(t)
		waited = waited + 1
		if Find.lockGen ~= gen then
			t:Cancel()
			if Find.leatherTicker == t then Find.leatherTicker = nil end
			return
		end
		if Find.flying() then
			if waited >= 600 then t:Cancel(); if Find.leatherTicker == t then Find.leatherTicker = nil end end
			return
		end
		t:Cancel()
		if Find.leatherTicker == t then Find.leatherTicker = nil end
		local ok, err = pcall(go)
		if not ok then say("error", "Leder-Suche ging nicht: " .. tostring(err)) end
	end)
end

-- Leder-Knopf, Teil 2: kleines Menue unter dem Knopf. Zweiter Klick auf den Knopf, Esc oder eine Wahl schliesst es.
function Find.leather(owner)
	local f = Find.leatherMenu
	if f and f:IsShown() and f.owner == owner then f:Hide(); return end
	if not f then
		f = CreateFrame("Frame", "SarevocSoftGuiderLeatherMenu", UIParent, "BackdropTemplate")
		f:SetSize(250, 82)
		f:SetFrameStrata("DIALOG")
		f:SetClampedToScreen(true)
		if f.SetBackdrop then
			f:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
				edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
			f:SetBackdropColor(0, 0, 0, 0.9)
		end
		tinsert(UISpecialFrames, "SarevocSoftGuiderLeatherMenu") -- Esc schliesst
		f.here = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
		f.here:SetSize(234, 22)
		f.here:SetPoint("TOP", 0, -8)
		f.here:SetText("Hier im Gebiet")
		f.here:SetScript("OnClick", function() f:Hide(); Find.leatherRun("here") end)
		f.best = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
		f.best:SetSize(234, 22)
		f.best:SetPoint("TOP", f.here, "BOTTOM", 0, -4)
		f.best:SetText("Bestes Gebiet für meine Stufe")
		f.best:SetScript("OnClick", function() f:Hide(); Find.leatherRun("best") end)
		f.hint = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		f.hint:SetPoint("TOP", f.best, "BOTTOM", 0, -5)
		f.hint:SetWidth(234)
		Find.leatherMenu = f
	end
	-- Hat das Gebiet, in dem der Spieler steht, etwas zum Haeuten? Sonst ist "Hier im Gebiet" grau.
	local hint
	local ns = Find.ready()
	local okZ, zone = false, nil
	if ns then okZ, zone = pcall(ns.Compat.GetUnitZone, "player") end
	if not (okZ and zone) then
		hint = "Gebiet nicht erkannt"
	else
		local okG, picks = pcall(Find.get, ns, "skin" .. zone)
		if not (okG and picks) then hint = "In " .. zoneName(zone) .. " gibt es nichts zu häuten" end
	end
	if hint then f.here:Disable() else f.here:Enable() end
	f.hint:SetText(hint or "")
	f:SetHeight(hint and 98 or 82)
	f.owner = owner
	f:ClearAllPoints()
	if owner then f:SetPoint("TOP", owner, "BOTTOM", 0, -2) else f:SetPoint("CENTER") end
	f:Show()
end

-- Kraeuter, Erz, Fischschwaerme.
function Find.gather(word)
	local ns = Find.ready()
	if not ns then return end
	local info = Find.KIND[word]
	local plan, why = Find.gatherPlan(ns, word)
	if not plan then
		if why == "skill" then
			say("important", "Dafür hast du noch keinen passenden Skill (" .. info.name .. ").")
		elseif why == "missing" then
			say("important", "Polestars Fundpunkte fehlen - ohne sie geht die Suche nicht.")
		else
			say("important", "Keine Fundpunkte für " .. info.name .. " in Reichweite gefunden.")
		end
		return
	end
	local arg = word .. plan.map
	local picks = Find.get(ns, arg)
	if not picks then
		say("important", "Keine Fundpunkte für " .. info.name .. " gefunden.")
		return
	end
	if plan.moved then
		say("important", "In " .. zoneName(plan.moved) .. " gibt es dafür keine Fundpunkte - das beste Gebiet in der Nähe ist " .. picks[1].zone .. ".")
	end
	say("important", Find.pickNote(word, picks[1]))
	Find.stockSay(picks[1].items)
	local gid, err = Find.open(ns, "sgfind", arg, nil, nil, { map = plan.map })
	if not gid then Find.fail(err, info.name .. "-Suche") end
end

-- Stoff-Knopf.
function Find.cloth()
	local ns = Find.ready()
	if not ns then return end
	if not (Find.mobData() and (Find.mobData()).npc) then
		say("important", "Für die Stoff-Suche fehlen die Beutedaten. Starte WoW einmal ganz neu.")
		return
	end
	local zone = Find.zoneHere(ns)
	local arg = "cloth"
	local picks
	if zone then
		arg = "cloth" .. zone
		picks = Find.get(ns, arg)
	end
	if not picks then
		if zone then
			say("important", "In " .. zoneName(zone) .. " gibt es keinen Mob mit mindestens 5 % Stoffchance für deine Stufe - ich nehme das beste Gebiet überall.")
		end
		arg = "cloth"
		picks = Find.get(ns, arg)
	end
	if not picks then
		say("important", "Keine Stoff-Mobs für deine Stufe gefunden.")
		return
	end
	say("important", Find.pickNote("cloth", picks[1]))
	local ids = {}
	for _, c in ipairs(picks[1].cloth or {}) do ids[#ids + 1] = c.item end
	Find.stockSay(ids)
	local gid, err = Find.open(ns, "sgfind", arg, nil, nil, { map = picks[1].map })
	if not gid then Find.fail(err, "Stoff-Suche") end
end

-- Berufe-Menue (ab 1.10.0): das Gebiet mit den meisten Fundpunkten der Arten, die der Spieler sammeln kann, egal wo er
-- steht. Bewusst auf allen Kontinenten gesucht (wie Find.skin fuer Leder); Find.gatherPlan sucht im Rueckfall nur auf
-- dem Kontinent des Spielers und bleibt, wie es ist. nil, Grund: "missing", "skill", "none".
function Find.gatherBest(ns, word)
	local D = ns.NodeData
	if not (D and D.kinds and D.maps) then return nil, "missing" end
	local kinds = Find.nodeKinds(ns, word)
	if #kinds == 0 then return nil, "skill" end
	local best, bestN
	for m in pairs(D.maps) do
		local c = Find.nodeCount(D, kinds, m)
		if c > 0 and (not bestN or c > bestN or (c == bestN and m < best)) then best, bestN = m, c end
	end
	if not best then return nil, "none" end
	return { map = best, n = bestN }
end

-- Kraeuter, Erz oder Fischschwaerme aus dem Berufe-Menue. which = "here": nur das Gebiet, in dem der Spieler steht,
-- ohne Rueckfall (kein Treffer: Meldung); "best": Find.gatherBest.
function Find.gatherRun(word, which)
	local ns = Find.ready()
	if not ns then return end
	local info = Find.KIND[word]
	if not info then return end
	local plan, why
	if which == "best" then
		plan, why = Find.gatherBest(ns, word)
	else
		local D = ns.NodeData
		if not (D and D.kinds and D.maps) then
			why = "missing"
		elseif #Find.nodeKinds(ns, word) == 0 then
			why = "skill"
		else
			local ok, zone = pcall(ns.Compat.GetUnitZone, "player")
			if not (ok and zone) then say("important", "Gebiet nicht erkannt."); return end
			local n = Find.nodeCount(D, Find.nodeKinds(ns, word), zone)
			if n == 0 then
				say("important", "In " .. zoneName(zone) .. " gibt es keine Fundpunkte für " .. info.name .. ".")
				return
			end
			plan = { map = zone, n = n }
		end
	end
	if not plan then
		if why == "skill" then
			say("important", "Dafür hast du noch keinen passenden Skill (" .. info.name .. ").")
		elseif why == "missing" then
			say("important", "Polestars Fundpunkte fehlen - ohne sie geht die Suche nicht.")
		else
			say("important", "Keine Fundpunkte für " .. info.name .. " gefunden.")
		end
		return
	end
	local arg = word .. plan.map
	local picks = Find.get(ns, arg)
	if not picks then
		say("important", "Keine Fundpunkte für " .. info.name .. " gefunden.")
		return
	end
	say("important", Find.pickNote(word, picks[1]))
	Find.stockSay(picks[1].items)
	local gid, err = Find.open(ns, "sgfind", arg, nil, nil, { map = plan.map })
	if not gid then Find.fail(err, info.name .. "-Suche") end
end

-- Stoff aus dem Berufe-Menue. which = "here": nur das Gebiet, in dem der Spieler steht, ohne Rueckfall; "best": das beste
-- Gebiet fuer die Stufe ueberall (Find.get(ns, "cloth")). Find.cloth (Knopf oben im Menue, Suchwort) bleibt, wie es ist.
function Find.clothRun(which)
	local ns = Find.ready()
	if not ns then return end
	if not (Find.mobData() and (Find.mobData()).npc) then
		say("important", "Für die Stoff-Suche fehlen die Beutedaten. Starte WoW einmal ganz neu.")
		return
	end
	local arg, picks = "cloth", nil
	if which == "best" then
		picks = Find.get(ns, arg)
		if not picks then say("important", "Keine Stoff-Mobs für deine Stufe gefunden."); return end
	else
		local ok, zone = pcall(ns.Compat.GetUnitZone, "player")
		if not (ok and zone) then say("important", "Gebiet nicht erkannt."); return end
		arg = "cloth" .. zone
		picks = Find.get(ns, arg)
		if not picks then
			say("important", "In " .. zoneName(zone) .. " gibt es keinen Mob mit mindestens 5 % Stoffchance für deine Stufe.")
			return
		end
	end
	say("important", Find.pickNote("cloth", picks[1]))
	local ids = {}
	for _, c in ipairs(picks[1].cloth or {}) do ids[#ids + 1] = c.item end
	Find.stockSay(ids)
	local gid, err = Find.open(ns, "sgfind", arg, nil, nil, { map = picks[1].map })
	if not gid then Find.fail(err, "Stoff-Suche") end
end

---------------------------------------------------------------------------
-- Abgaberunde (Knopf "Abgeben", Planer "sghandin"): alle abgabebereiten Quests im Log, eine Station je NPC, in der
-- kuerzesten offenen Tour ab dem Spieler. Gespeichert in SarevocSoftGuiderCharDB.handin = { stations = { { questId, ... }, ... } }
-- (Reihenfolge der Tour); der Planer baut den Reiter daraus, auch nach /reload. Die Runde gilt als gewaehlte Aufgabe
-- (focus.activeTask), bis alles abgegeben ist oder ein anderer Knopf oder Modus gewaehlt wird. Die Rechnung ist still.
---------------------------------------------------------------------------

Hand.ID = "runde"
Hand.GID = "lookup/sghandin/runde"
Hand.BIG = 1e6 -- Sekunden fuer "Weg unbekannt"

-- TOUR BEGIN
-- Offene Tour ab dem Spieler: d0[i] = Kosten Spieler -> i, d[i][j] = Kosten i -> j, n Stationen.
-- Bis 12 Stationen exakt (Held-Karp), darueber naechster zuerst plus 2-opt und Or-opt.
-- Gibt die Reihenfolge (Liste der Stationsnummern) und die Gesamtkosten zurueck. Rein, ohne Spiel-Aufrufe.
Hand.tour = function(d0, d, n)
	local BIG = 1e9
	local function c0(i) return d0[i] or BIG end
	local function c(i, j)
		local r = d[i]
		return r and r[j] or BIG
	end
	if n <= 0 then return {}, 0 end
	if n == 1 then return { 1 }, c0(1) end
	if n <= 12 then
		local p = {}
		for j = 1, n do p[j] = 2 ^ (j - 1) end
		local full = 2 ^ n - 1
		local dp, par = {}, {}
		for j = 1, n do dp[p[j] * n + j] = c0(j) end
		for mask = 1, full do
			for j = 1, n do
				local cur = dp[mask * n + j]
				if cur and math.floor(mask / p[j]) % 2 == 1 then
					for k = 1, n do
						if math.floor(mask / p[k]) % 2 == 0 then
							local idx = (mask + p[k]) * n + k
							local v = cur + c(j, k)
							if not dp[idx] or v < dp[idx] then
								dp[idx] = v
								par[idx] = j
							end
						end
					end
				end
			end
		end
		local bj, bv
		for j = 1, n do
			local v = dp[full * n + j]
			if v and (not bv or v < bv) then bj, bv = j, v end
		end
		local order, mask, j = {}, full, bj
		for pos = n, 1, -1 do
			order[pos] = j
			local pj = par[mask * n + j]
			mask = mask - p[j]
			j = pj
		end
		return order, bv
	end
	-- Naechster zuerst
	local order, left, at = {}, {}, nil
	for i = 1, n do left[i] = true end
	for _ = 1, n do
		local bi, bd
		for i = 1, n do
			if left[i] then
				local dd = at and c(at, i) or c0(i)
				if not bd or dd < bd then bi, bd = i, dd end
			end
		end
		order[#order + 1] = bi
		left[bi] = nil
		at = bi
	end
	local function cost(o)
		local t = c0(o[1])
		for i = 2, #o do t = t + c(o[i - 1], o[i]) end
		return t
	end
	local best = cost(order)
	local EPS = 1e-9
	local rounds = 0
	local improved = true
	while improved and rounds < 60 do
		improved = false
		rounds = rounds + 1
		-- 2-opt: ein Stueck i..j umdrehen
		for i = 1, n - 1 do
			for j = i + 1, n do
				local cand = {}
				for k = 1, i - 1 do cand[#cand + 1] = order[k] end
				for k = j, i, -1 do cand[#cand + 1] = order[k] end
				for k = j + 1, n do cand[#cand + 1] = order[k] end
				local v = cost(cand)
				if v < best - EPS then order, best, improved = cand, v, true end
			end
		end
		-- Or-opt: ein Stueck von 1 bis 3 Stationen an eine andere Stelle setzen
		for len = 1, 3 do
			for i = 1, n - len + 1 do
				local seg, rest = {}, {}
				for k = i, i + len - 1 do seg[#seg + 1] = order[k] end
				for k = 1, n do
					if k < i or k >= i + len then rest[#rest + 1] = order[k] end
				end
				for pos = 0, #rest do
					if pos ~= i - 1 then
						local cand = {}
						for k = 1, pos do cand[#cand + 1] = rest[k] end
						for k = 1, len do cand[#cand + 1] = seg[k] end
						for k = pos + 1, #rest do cand[#cand + 1] = rest[k] end
						local v = cost(cand)
						if v < best - EPS then order, best, improved = cand, v, true; break end
					end
				end
				if improved then break end
			end
			if improved then break end
		end
	end
	return order, best
end
-- TOUR END

-- Gespeicherte Runde, wenn es eine gibt.
function Hand.state()
	local h = db().handin
	if type(h) == "table" and type(h.stations) == "table" then return h end
	return nil
end

-- Nummer des Runden-Reiters in `tabs`, wenn eine Runde gespeichert und ihr Reiter offen ist.
function Hand.index(tabs)
	if not Hand.state() or type(tabs) ~= "table" then return nil end
	for i, t in ipairs(tabs) do
		if type(t) == "table" and t.guideId == Hand.GID then return i end
	end
	return nil
end

function Hand.on()
	local E = Polestar and Polestar.Engine
	if not (E and E.GetTabs) then return false end
	local ok, tabs = pcall(E.GetTabs)
	return ok and Hand.index(tabs) ~= nil
end

-- Runde beenden: Speicher leeren, laufende Rechnung abbrechen, auf Wunsch den Reiter schliessen.
function Hand.stop(closeTab)
	local had = Hand.state() ~= nil
	if not (had or Hand.job) then return end
	Hand.job = nil
	db().handin = nil
	Hand.cache = nil
	Hand.skip = nil
	if not closeTab then return end
	local E = Polestar and Polestar.Engine
	if not (E and E.GetTabs and E.CloseTab) then return end
	local ok, tabs = pcall(E.GetTabs)
	if not (ok and type(tabs) == "table") then return end
	for i = #tabs, 1, -1 do
		if tabs[i].guideId == Hand.GID then pcall(E.CloseTab, i, false) end
	end
end

-- Nach einem Symbolknopf (nicht Abgeben): oeffnete er eine andere Fuehrung, ist die Runde zu Ende.
function Hand.afterButton()
	if not (Hand.state() or Hand.job) then return end
	local E = Polestar and Polestar.Engine
	local ok, tabs, active = false, nil, nil
	if E and E.GetTabs then ok, tabs, active = pcall(E.GetTabs) end
	if not (ok and type(tabs) == "table") then return end
	local mine = Hand.index(tabs)
	local t = type(active) == "number" and tabs[active]
	if mine and not (t and t.guideId == Hand.GID) then
		Hand.stop(true)
	elseif not mine then
		Hand.stop(false)
	end
end

-- Nach Abgabe oder Abbruch einer Quest: bleibt eine Quest der Runde im Log, wird still neu geplant (ab der Stelle,
-- an der du jetzt stehst); ist keine mehr da und auch keine neue bereit, ist die Runde fertig.
function Hand.after()
	if Find.locked() then return end -- fester Weg: die Runde plant nicht von selbst neu (sie endet mit dem naechsten Knopf)
	local h = Hand.state()
	local K = Polestar and Polestar.Compat
	if not (h and K and K.IsOnQuest) then return end
	for _, ids in ipairs(h.stations) do
		for _, id in ipairs(ids) do
			if K.IsOnQuest(id) then
				Hand.plan(true)
				return
			end
		end
	end
	if Hand.newReady() then
		Hand.plan(true) -- eine Folgequest ist gleich bereit: die Runde geht mit ihr weiter
		return
	end
	say("important", "Abgaberunde fertig.")
	Hand.stop(true)
end

-- Ist eine abgabebereite Quest im Log, die nicht in der gespeicherten Runde steht (und einen bekannten Abgabeort
-- ausser Dungeons hat)? Guenstig vorab: ohne neuen Kandidaten wird nichts gesammelt.
function Hand.newReady()
	local h = Hand.state()
	local ns = Polestar
	local K = ns and ns.Compat
	if not (h and K and K.GetLogQuests and K.IsQuestReadyForTurnIn) then return false end
	local known = {}
	for _, ids in ipairs(h.stations) do
		for _, id in ipairs(ids) do known[id] = true end
	end
	Hand.skip = Hand.skip or {}
	local cand = false
	for _, id in ipairs(K.GetLogQuests()) do
		if K.IsQuestReadyForTurnIn(id) and not (K.IsQuestFailed and K.IsQuestFailed(id)) and not known[id] and not Hand.skip[id] then
			cand = true
			break
		end
	end
	if not cand then return false end
	local from = ns.PlayerPoint and ns.PlayerPoint()
	local ok, stations, left = pcall(Hand.collect, from)
	if not (ok and stations) then return false end
	for _, e in ipairs(left) do
		if e.id then Hand.skip[e.id] = true end -- ohne Abgabeort: nicht noch einmal sammeln
	end
	for _, st in ipairs(stations) do
		for _, id in ipairs(st.quests) do
			if not known[id] then return true end
		end
	end
	return false
end

-- QUEST_LOG_UPDATE kommt oft: hoechstens einmal je Sekunde nachsehen, und nur, solange eine Runde gespeichert ist.
function Hand.logUpdate()
	if Hand.watching or not Hand.state() then return end
	Hand.watching = true
	C_Timer.After(1, function()
		Hand.watching = false
		if not Hand.state() or Hand.job then return end
		if InCombatLockdown and InCombatLockdown() then return end
		local ok, new = pcall(Hand.newReady)
		if ok and new then Hand.plan(true) end
	end)
end

-- Der Abgabe-Schritt einer Quest im Log: gibt das turnin-Ziel zurueck, sonst nil und den Grund ("dungeon", "ort").
function Hand.turnin(rec, from)
	local Lk = Polestar and Polestar.Lookup
	if not (type(rec) == "table" and Lk and Lk.QuestStep) then return nil, "ort" end
	local ok, step = pcall(Lk.QuestStep, rec, from, { direct = true, inLog = true })
	if not (ok and type(step) == "table") then return nil, "ort" end
	local goal
	for _, g in ipairs(step.goals or {}) do
		if g.t == "turnin" then goal = g end
	end
	if not (goal and goal.map and goal.x and goal.y) then return nil, "ort" end
	if goal.group then return nil, "dungeon" end
	local okM, info = pcall(C_Map.GetMapInfo, goal.map)
	if okM and type(info) == "table" and info.mapType == 4 then return nil, "dungeon" end
	return goal
end

-- Alle abgabebereiten Quests im Log: gibt Stationen { key, place, name, quests, goals }, die ausgelassenen
-- { title, why } und die Zahl der bereiten Quests zurueck; nil, wenn Polestar noch nicht bereit ist.
function Hand.collect(from)
	local ns = Polestar
	local C, K = ns and ns.Codex, ns and ns.Compat
	if not (C and K and C.Quest and K.GetLogQuests and K.IsQuestReadyForTurnIn) then return nil end
	if C.Load then C.Load() end
	local stations, byKey, left, ready = {}, {}, {}, 0
	for _, id in ipairs(K.GetLogQuests()) do
		if K.IsQuestReadyForTurnIn(id) and not (K.IsQuestFailed and K.IsQuestFailed(id)) then
			ready = ready + 1
			local rec = C.Quest(id)
			local title = (K.GetQuestTitle and K.GetQuestTitle(id)) or (type(rec) == "table" and rec.title) or ("Quest " .. id)
			local goal, why = Hand.turnin(rec, from)
			if goal then
				local key = goal.npc and ("n" .. goal.npc) or goal.object and ("o" .. goal.object)
					or (goal.map .. ":" .. goal.x .. ":" .. goal.y)
				local st = byKey[key]
				if not st then
					st = { key = key, place = { map = goal.map, x = goal.x, y = goal.y, f = goal.f },
						name = goal.npcName or goal.objName, quests = {} }
					byKey[key] = st
					stations[#stations + 1] = st
				end
				st.quests[#st.quests + 1] = id
			else
				left[#left + 1] = { title = title, why = why, id = id }
			end
		end
	end
	return stations, left, ready
end

-- Tooltip: wie viele Quests bereit sind und an wie vielen Stationen (alle 5 Sekunden neu).
function Hand.tipExtra()
	local now = GetTime()
	if not (Hand.cache and now - Hand.cache.at < 5) then
		local ns = Polestar
		local from = ns and ns.PlayerPoint and ns.PlayerPoint()
		local ok, stations, left, ready = pcall(Hand.collect, from)
		if not (ok and stations) then return "Polestar ist noch nicht bereit." end
		local n = 0
		for _, st in ipairs(stations) do n = n + #st.quests end
		Hand.cache = { at = now, n = n, m = #stations, ready = ready, left = #left }
	end
	local c = Hand.cache
	local text
	if c.n == 0 then
		text = c.ready > 0 and "Keine Quest mit bekanntem Abgabeort außerhalb von Dungeons bereit." or "Keine Quest zum Abgeben bereit."
	else
		text = c.n .. (c.n == 1 and " Quest" or " Quests") .. " bereit, "
			.. c.m .. (c.m == 1 and " Station." or " Stationen.")
	end
	if Hand.state() then text = text .. " Eine Runde läuft." end
	return text, 0.6, 0.9, 0.6
end

-- Die Reihenfolge steht fest: speichern, Reiter oeffnen. Still (neu geplant): der offene Runden-Reiter wird an seiner
-- Stelle neu gebaut (Engine.ReloadTab, wie beim Gebiet-Reiter), bleibt also, wie er ist, und springt nicht.
function Hand.finish(ns, stations, order, silent)
	local saved = {}
	for _, i in ipairs(order) do
		local ids = {}
		for _, id in ipairs(stations[i].quests) do ids[#ids + 1] = id end
		saved[#saved + 1] = ids
	end
	local old = db().handin
	db().prequest = nil -- die Runde beendet den Vorquest-Modus
	db().handin = { stations = saved }
	if silent then
		local done = false
		local E, Lk = ns.Engine, ns.Lookup
		if E and E.GetTabs and E.ReloadTab and Lk and Lk.BuildGuide and ns.RegisterGuide then
			pcall(function()
				local okT, tabs = pcall(E.GetTabs)
				if not (okT and Hand.index(tabs)) then return end
				local def = Lk.BuildGuide("sghandin", Hand.ID)
				if type(def) == "table" and def.id == Hand.GID and ns.RegisterGuide(def) then
					done = E.ReloadTab(Hand.GID) ~= nil
				end
			end)
		end
		if not done then db().handin = old end -- Reiter nicht offen oder Bau gescheitert: alter Stand bleibt
		return
	end
	local gid, err = Find.open(ns, "sghandin", Hand.ID, nil, nil, false) -- die Runde ist kein fester Weg
	if not gid then
		db().handin = nil
		Find.fail(err, "Abgaberunde")
	end
end

-- Knopf "Abgeben": sammeln, Kostentabelle in Haeppchen ueber mehrere Bilder fuellen (still), Tour loesen, Reiter oeffnen.
function Hand.start() Find.lockClear("handin"); Hand.plan(false) end

-- Die Planung selbst, auch fuer das stille Neuplanen einer laufenden Runde (silent: keine Chatzeile, auch keine Fehler).
-- Eine neue Planung ersetzt eine laufende Rechnung.
function Hand.plan(silent)
	if silent and Find.locked() then return end -- stilles Neuplanen kommt von Ereignissen: nicht bei festem Weg
	local ns
	if silent then
		ns = Polestar
		if not (ns and ns.Lookup and ns.Lookup.Guide and ns.Compat and ns.Codex) then return end
	else
		ns = Find.ready()
		if not ns then return end
	end
	local say = silent and function() end or say
	local from = ns.PlayerPoint and ns.PlayerPoint()
	local ok, stations, left, ready = pcall(Hand.collect, from)
	if not ok then
		say("error", "Abgeben ging nicht (" .. tostring(stations) .. ").")
		return
	end
	if not stations then
		say("error", "Polestar ist noch nicht bereit.")
		return
	end
	if #left > 0 then
		local names = {}
		for i, e in ipairs(left) do
			if i <= 5 then
				names[#names + 1] = e.title .. (e.why == "dungeon" and " (Abgabe im Dungeon)" or " (Abgabeort unbekannt)")
			end
		end
		local more = #left > 5 and (" und " .. (#left - 5) .. " weitere") or ""
		say("important", "Abgaberunde ohne: " .. table.concat(names, ", ") .. more .. ".")
	elseif #stations == 0 then
		say("important", "Keine Quest zum Abgeben bereit.")
	end
	local n = #stations
	if n == 0 then return end
	if n == 1 then
		Hand.finish(ns, stations, { 1 }, silent)
		return
	end
	local BIG = Hand.BIG
	local job = { n = n, d0 = {}, d = {}, k = 0, total = n + n * (n - 1) }
	for i = 1, n do job.d[i] = {} end
	Hand.job = job
	local function cell(k)
		if k <= n then
			local s = stations[k].place
			local okT, v = pcall(ns.TravelCost, nil, s)
			if not (okT and type(v) == "number") then
				local okD, w = false, nil
				if from and ns.DirectTravelCost then okD, w = pcall(ns.DirectTravelCost, from, s) end
				v = (okD and type(w) == "number") and w or BIG
			end
			job.d0[k] = v
		else
			local m = k - n - 1
			local i = math.floor(m / (n - 1)) + 1
			local j = m % (n - 1) + 1
			if j >= i then j = j + 1 end
			local a, b = stations[i].place, stations[j].place
			local okT, v = pcall(ns.TravelCost, a, b)
			if not (okT and type(v) == "number") then
				local okD, w = pcall(ns.DirectTravelCost, a, b)
				v = (okD and type(w) == "number") and w or BIG
			end
			job.d[i][j] = v
		end
	end
	local function pump()
		if Hand.job ~= job then return end -- abgebrochen (anderer Knopf oder Modus)
		local t0 = debugprofilestop and debugprofilestop() or nil
		local cnt = 0
		repeat
			job.k = job.k + 1
			local okC, err = pcall(cell, job.k)
			if not okC then
				Hand.job = nil
				say("error", "Abgaberunde ging nicht (" .. tostring(err) .. ").")
				return
			end
			cnt = cnt + 1
		until job.k >= job.total or (t0 and debugprofilestop() - t0 > 3) or (not t0 and cnt >= 4)
		if job.k < job.total then
			C_Timer.After(0, pump)
			return
		end
		Hand.job = nil
		local okS, order = pcall(Hand.tour, job.d0, job.d, n)
		if not (okS and type(order) == "table" and #order == n) then
			say("error", "Abgaberunde ging nicht (" .. tostring(order) .. ").")
			return
		end
		Hand.finish(ns, stations, order, silent)
	end
	C_Timer.After(0, pump)
end

-- Planer "sghandin": je Station ein Schritt mit den Abgabe-Zielen, in der gespeicherten Reihenfolge. Quests, die nicht
-- mehr im Log oder nicht mehr abgabebereit sind, fallen weg (auch aus dem Speicher); bleibt nichts, gibt es keinen Reiter.
function Hand.guide()
	local ns = Polestar
	local C, K = ns and ns.Codex, ns and ns.Compat
	local h = Hand.state()
	if not h then return nil, "noguide" end
	if not (C and K and C.Quest and K.IsQuestReadyForTurnIn) then return nil, "missing" end
	local from = ns.PlayerPoint and ns.PlayerPoint()
	local steps, kept = {}, {}
	for _, ids in ipairs(h.stations) do
		local goals, keep, titles, name = {}, {}, {}, nil
		for _, id in ipairs(ids) do
			if K.IsQuestReadyForTurnIn(id) and not (K.IsQuestFailed and K.IsQuestFailed(id)) then
				local g = Hand.turnin(C.Quest(id), from)
				if g then
					goals[#goals + 1] = g
					keep[#keep + 1] = id
					titles[#titles + 1] = g.title or ("Quest " .. id)
					name = name or g.npcName or g.objName
				end
			end
		end
		if #goals > 0 then
			kept[#kept + 1] = keep
			steps[#steps + 1] = { title = name or "Abgabe", goals = goals, note = table.concat(titles, ", ") .. "." }
			from = { map = goals[1].map, x = goals[1].x, y = goals[1].y, f = goals[1].f }
		end
	end
	if #steps == 0 then return nil, "noguide" end
	h.stations = kept
	for i, s in ipairs(steps) do
		s.note = "Station " .. i .. " von " .. #steps .. ": " .. s.note
	end
	return { title = "Abgaberunde: " .. #steps .. (#steps == 1 and " Station" or " Stationen"), steps = steps }
end

---------------------------------------------------------------------------
-- Die Knopfliste, die Auswahl je Charakter und die Reihe in der Leiste
---------------------------------------------------------------------------

Find.BTN = {
	{ key = "level", title = "Meiste Erfahrung",
		tip = "Führt zur Quest in Reichweite, die die meiste Erfahrung bringt.",
		-- Gelbes "!" der Questgeber (Spielbild seit jeher im Client), ganz, ohne Zuschnitt.
		icon = function() return "Interface\\GossipFrame\\AvailableQuestIcon", true end, auto = Find.yes, run = function() Find.xp() end },
	{ key = "handin", title = "Abgeben",
		tip = "Sammelt alle Quests im Log, die du abgeben kannst, und führt dich in der kürzesten Reihenfolge von Abgabeort zu Abgabeort. Nicht dabei: Abgaben in einem Dungeon oder Raid und Quests ohne bekannten Abgabeort. Die Runde bleibt, bis alles abgegeben ist oder du einen anderen Knopf oder Modus wählst; abgegeben wird ganz normal über Polestar.",
		tipExtra = function() return Hand.tipExtra() end,
		-- Gelbes "?" der Questabgabe (Spielbild seit jeher im Client), ganz, ohne Zuschnitt.
		icon = function() return "Interface\\GossipFrame\\ActiveQuestIcon", true end, auto = Find.yes, run = function() Hand.start() end },
	{ key = "party", title = "Gruppe",
		tip = "Führt zu einem Gruppenmitglied. Im selben Gebiet folgt Polestars Pfeil ihm, sonst führt Polestar zu der Stelle, an der es beim Klick war.",
		-- Bild: das Portraet des ersten Mitglieds (wie in den Gruppenrahmen des Spiels), sonst das Fragezeichen.
		need = IsInGroup, icon = function() return Find.QMARK end, auto = IsInGroup,
		portrait = function() return Find.members()[1] end,
		run = function(owner) Find.party(owner) end },
	{ key = "flight", title = "Flugmeister", tip = "Öffnet ein Menü: oben der nächste Flugmeister in diesem Gebiet, darunter jeder Flugpunkt, der dir noch fehlt - nächste zuerst, mit Gebiet und Reisezeit. Ein Klick auf eine Zeile führt dich hin; die unterste Zeile wechselt den Kontinent.",
		icon = function() return 132057 end, auto = Find.yes, run = function(owner) Find.flightMenu(owner) end },
	{ key = "inn", title = "Gasthaus", tip = "Führt zum nächsten Gasthaus in diesem Gebiet.",
		icon = function() return Find.itemIcon(6948) end, auto = Find.yes, run = function() Find.service("inn") end },
	-- side = true: steht gross links neben den Reihen, unter Neu laden und Zahnrad (seit 1.37.0; in der Reihe war die Figur kaum zu sehen).
	{ key = "gear", title = "Ausrüstung", side = true,
		tip = "Öffnet die Tabelle: je Platz das Getragene, ein besseres Teil im Besitz und die beste Questbelohnung in Reichweite. Die Figur wird dort grün, wo es ein Upgrade gibt: Hals und Schmuck an der Brust, der Umhang an den Schultern, Ringe und Waffen an den Händen.",
		doll = function(btn) return Find.dollDraw(btn) end, tipExtra = function() return Find.ausrTip() end,
		icon = function()
			local ok, t = pcall(GetInventoryItemTexture, "player", 5)
			return (ok and t) or Find.itemIcon(2589)
		end,
		auto = function() return Polestar and Polestar.Gear and true or false end, run = function() Find.ausrOpen() end },
	{ key = "class", title = "Klassenquest", tip = "Die nächsten offenen Quests deiner Klasse.",
		titleFn = function() return Find.classTitle() end,
		icon = function()
			local _, cls = UnitClass("player")
			if not cls then return nil end
			return "Interface\\Icons\\ClassIcon_" .. cls:sub(1, 1) .. cls:sub(2):lower()
		end,
		auto = Find.yes, run = function() Find.class() end },
	{ key = "ammo", title = "Munition", tip = "Führt zum nächsten Händler mit der besten Munition für deine Waffe und Stufe.",
		need = function() return Find.isHunter() end, auto = function() return Find.isHunter() end,
		icon = function()
			local ok, t = pcall(GetInventoryItemTexture, "player", 0)
			return (ok and t) or Find.itemIcon(2512)
		end,
		run = function() Find.ammo() end },
	{ key = "petfood", title = "Tierfutter", tip = "Führt zum nächsten Händler mit Futter, das dein Tier frisst, passend zu seiner Stufe.",
		need = function() return Find.isHunter() end, auto = function() return Find.isHunter() end,
		icon = function() return Find.itemIcon(2287) or Find.itemIcon(117) end,
		run = function() Find.petFood() end },
	{ key = "tame", title = "Zähmen",
		tip = "Ziel ein Wildtier an und drück den Knopf: Familie, was sie kann und ob sie sich lohnt (Einschätzung aus Classic, Forever kann abweichen).",
		need = function() return Find.isHunter() end, auto = function() return Find.isHunter() end,
		icon = function()
			local ok, t = pcall(GetSpellTexture, 1515)
			return (ok and t) or "Interface\\Icons\\Ability_Hunter_BeastTaming"
		end,
		run = function() Find.tame() end },
	{ key = "skin", title = "Leder", tip = "Öffnet ein Menü: Leder im Gebiet, in dem du stehst, oder das beste Gebiet für deine Stufe.",
		icon = function() return Find.itemIcon(2318) end,
		auto = function() return Find.skinSkill() ~= nil end, run = function(owner) Find.leather(owner) end },
	{ key = "herb", title = "Kräuter", tip = "Die dichtesten Fundstellen der Kräuter, die du pflücken kannst, in diesem Gebiet.",
		icon = function() return Find.itemIcon(765) end,
		auto = function() return Find.rank(182) > 0 end, run = function() Find.gather("herb") end },
	{ key = "ore", title = "Erz", tip = "Die dichtesten Fundstellen der Erze, die du abbauen kannst, in diesem Gebiet.",
		icon = function() return Find.itemIcon(2770) end,
		auto = function() return Find.rank(186) > 0 end, run = function() Find.gather("ore") end },
	{ key = "fish", title = "Fischschwärme", tip = "Die dichtesten Fischschwärme, die du befischen kannst, in diesem Gebiet.",
		icon = function() return Find.itemIcon(6256) end,
		auto = function() return Find.rank(356) > 0 end, run = function() Find.gather("fish") end },
	{ key = "cloth", title = "Stoff", tip = "Öffnet ein Menü: oben die Mobs deiner Stufe mit der besten Stoffchance in diesem Gebiet, darunter deine Berufe. Ein Klick auf einen Beruf öffnet rechts sein Untermenü: der Lehrer für den nächsten Rang (auch in einem Dungeon, dann bis zum Eingang), der Lehrer für Rezepte, der Verkäufer für den Bedarf, Handwerkswaren (je mit Gebiet und Reisezeit) und darunter Leder, Kräuter, Erz, Fischschwärme oder Stoff im Gebiet und im besten Gebiet für dich. Ein Klick auf eine Zeile führt dich hin, und der Weg bleibt fest, bis du dort bist oder einen anderen Knopf drückst.",
		icon = function() return Find.itemIcon(2589) end,
		-- Bei jedem Beruf (1.17.1), wie die Liste "Deine Berufe" im Menue; bis 1.17.0 nur Schneiderei oder Erste Hilfe.
		auto = function() return #Find.craftProfs(Find.rank) > 0 end, run = function(owner) Find.craftMenu(owner) end },
	{ key = "gold", title = "Gold", tip = "Öffnet die Liste \"Beste Beute\": was auf deiner Stufe gerade das meiste Gold bringt, allein und im Dungeon, gerechnet mit den Preisen im Auktionshaus. Ein Klick auf eine Zeile führt dich hin.",
		icon = function() return "Interface\\MoneyFrame\\UI-GoldIcon", true end, auto = Find.yes, run = function() Find.gold() end },
	-- Ganz hinten (last = true: behaelt seinen Platz auch bei voller Reihe), immer da; ohne Gruppe meldet der Klick das im Chat.
	{ key = "partygo", title = "Zum Gruppenmitglied im Ziel", last = true,
		tip = "Führt zu dem Gruppenmitglied, das du als Ziel angewählt hast (Klick auf seinen Namen im Gruppenrahmen). Ohne angewähltes Mitglied geht es zum einzigen Mitglied, bei mehreren erscheint eine Liste. Im selben Gebiet folgt Polestars Pfeil ihm, sonst führt Polestar zu der Stelle, an der es beim Klick war. Ohne Gruppe meldet der Klick das im Chat.",
		auto = Find.yes,
		icon = function()
			local ok, t = pcall(GetSpellTexture, 1953)
			return (ok and t) or "Interface\\Icons\\Spell_Arcane_Blink"
		end,
		run = function(owner) Find.partyTarget(owner) end },
	-- Rotes X ganz hinten (1.22.0, Ju fuer Ingo; seit 1.31.0 fuer alle Routen): immer da, auch bei angehakter Auswahl,
	-- nicht in der Liste "Erweitert:".
	{ key = "reset", title = "Auswahl aus", last = true, always = true,
		tip = "Schaltet jede Route aus: alle Reiter in Polestar, feste Wege, Abgeben, Vorquests und Dungeon, den Questie-Fokus, die verfolgte Quest, das Ziel auf der Karte und den Pfeil von TomTom. Danach wählst du frei neu. Für dein Gebiet drück Gebiet prüfen. Die Reiter holst du in Polestar unter Zuletzt geschlossen zurück.",
		auto = Find.yes,
		-- Rotes X der Bereitschaftsabfrage (Spielbild im Client), ganz, ohne Zuschnitt.
		icon = function() return "Interface\\RaidFrame\\ReadyCheck-NotReady", true end,
		run = function() Find.reset() end },
}

function Find.btnTitle(b)
	return b.titleFn and b.titleFn() or b.title
end

-- Einstellung je Charakter: { auto = true, on = { [key] = true } }.
function Find.cfg()
	if type(SarevocSoftGuiderCharDB) ~= "table" then SarevocSoftGuiderCharDB = {} end
	local d = SarevocSoftGuiderCharDB
	if type(d.iconBar) ~= "table" then d.iconBar = { auto = true, on = {} } end
	local c = d.iconBar
	if c.auto == nil then c.auto = true end
	if type(c.on) ~= "table" then c.on = {} end
	return c
end

-- Verteilt die Knoepfe, die `test` annimmt, auf zwei Reihen in der Reihenfolge der Liste: Reihe 1, dann Reihe 2. Knoepfe
-- mit last = true stehen immer ganz hinten in Reihe 1. Je Reihe passen 10, neben dem Knopf mit side = true (dritter Wert) 9.
function Find.pick(test)
	local list, tail, row1, row2, side = {}, {}, {}, {}, nil
	for _, b in ipairs(Find.BTN) do
		if test(b) then
			if b.side then side = b
			elseif b.last then tail[#tail + 1] = b
			else list[#list + 1] = b end
		end
	end
	local per = side and 9 or 10
	for i, b in ipairs(list) do
		local row = i <= per - #tail and row1 or row2
		row[#row + 1] = b
	end
	for _, b in ipairs(tail) do row1[#row1 + 1] = b end
	return row1, row2, side
end

-- Die Auswahl nach Klasse und Berufen: Reihe 1, Reihe 2, Knopf daneben.
function Find.autoList()
	return Find.pick(function(b)
		local ok, yes = pcall(b.auto)
		return ok and yes
	end)
end

-- Die gezeigten Knoepfe: automatisch oder die angehakten, Rueckgabe wie Find.pick.
function Find.selected()
	local c = Find.cfg()
	if c.auto then return Find.autoList() end
	return Find.pick(function(b)
		return b.always or (c.on[b.key] and (not b.need or b.need()))
	end)
end

-- Die gezeigten Knoepfe: row1, row2, side.
function Find.rows()
	return Find.selected()
end

-- Automatik ein- oder ausschalten; beim Ausschalten wird die jetzige Auswahl in `on` uebernommen.
function Find.setAuto(v)
	local c = Find.cfg()
	v = v and true or false
	if v == c.auto then return end
	if not v then
		c.on = {}
		local r1, r2, side = Find.autoList()
		for _, b in ipairs(r1) do c.on[b.key] = true end
		for _, b in ipairs(r2) do c.on[b.key] = true end
		if side then c.on[side.key] = true end
	end
	c.auto = v
end

-- Zahl der von Hand angehakten Knoepfe.
function Find.countOn()
	local c, n = Find.cfg(), 0
	for _, b in ipairs(Find.BTN) do
		if c.on[b.key] and not b.always then n = n + 1 end
	end
	return n
end

---------------------------------------------------------------------------
-- Rotes X (seit 1.31.0, Ju: "auch alle anderen Routen, also freie Neuwahl"): danach fuehrt nichts mehr, und der
-- SoftGuider oeffnet nichts von sich aus. Zurueck zum Gebiet geht es mit "Gebiet prüfen". Alles Fremde (Polestar,
-- TomTom, OpenMap, Questie) nur ueber oeffentliche Funktionen und in pcall.
---------------------------------------------------------------------------

-- Alle Reiter in Polestar zu, auch Routen, die der Spieler dort selbst gestartet hat; die Einstellungen fuers
-- Schliessen gelten hier nicht. Der aktive geht zuletzt, sonst spraenge die Fuehrung bei jedem Schliessen auf den
-- Nachbarn. Nicht leise, damit sie unter "Zuletzt geschlossen" stehen. Gibt zurueck, wie viele offen blieben.
function Find.offTabs()
	local E = Polestar and Polestar.Engine
	if not (E and E.GetTabs and E.CloseTab) then return 0 end
	local function count()
		local ok, tabs, active = pcall(E.GetTabs)
		return ok and type(tabs) == "table" and #tabs or 0, active
	end
	for _ = 1, 3 do -- noch einmal, falls beim Schliessen jemand einen Reiter oeffnet
		local n, active = count()
		if n == 0 then return 0 end
		for i = n, 1, -1 do
			if i ~= active then pcall(E.CloseTab, i, false) end
		end
		pcall(E.CloseTab, 1, false)
	end
	return (count())
end

-- Ziele neben den Reitern: Polestars von Hand gesetztes Ziel (Suche, Klick auf die Karte, Flugpunkt, Gruppenmitglied)
-- und TomToms Pfeil samt seinem Wegpunkt; andere Wegpunkte von TomTom bleiben als Marken auf der Karte. Der Weg zur
-- Leiche bleibt: Polestar haelt ihn getrennt fest (Nav.Hold), TomTom wird im Tod nicht angefasst.
function Find.offTarget()
	local N = Polestar and Polestar.Nav
	if N and N.ReleaseTarget then pcall(N.ReleaseTarget) end
	local T = _G.TomTom
	if type(T) ~= "table" or not (T.ClearCrazyArrowPoint and T.SetCrazyArrow) then return end
	if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return end
	pcall(function()
		if T.IsCrazyArrowEmpty and T:IsCrazyArrowEmpty() then return end
		T:ClearCrazyArrowPoint(true) -- mit Wegpunkt, sonst zeigte der Pfeil nach /reload wieder hin
		T:SetCrazyArrow(nil) -- sonst spraenge er im naechsten Bild auf den naechstgelegenen Wegpunkt
	end)
end

-- Der Wegpunkt auf der Karte (Nadel des Spiels oder OpenMaps eigener): Text zum Vergleichen und die Funktion, die ihn
-- loescht; nil, wenn keiner da ist oder er Polestar gehoert (den raeumt Polestar selbst weg, der zur Leiche bleibt).
function Find.mapPin()
	local B = Polestar and Polestar.Nav and Polestar.Nav.bridges
	if B and B.OwnsPin and B.OwnsPin() then return nil end
	local function text(m, x, y) return tostring(m) .. ":" .. tostring(x) .. ":" .. tostring(y) end
	local om = _G.OpenMap
	local okM, mod = pcall(function() return om:GetModule("worldmap") end)
	if okM and type(mod) == "table" and mod.WaypointPoint and mod.ClearPin then
		local ok, m, x, y = pcall(mod.WaypointPoint)
		if ok then
			if m then return text(m, x, y), mod.ClearPin end
			return nil
		end
	end
	if not (C_Map and C_Map.GetUserWaypoint and C_Map.ClearUserWaypoint) then return nil end
	local p = C_Map.GetUserWaypoint()
	if not (p and p.position) then return nil end
	return text(p.uiMapID, p.position.x, p.position.y), C_Map.ClearUserWaypoint
end

-- Was das Spiel selbst verfolgt (eine Quest, ein Punkt auf der Karte; mit eigenem Pfeil), als Text zum Vergleichen; nil,
-- wenn nichts. Im Tod verfolgt es die Leiche, die zaehlt nicht.
function Find.tracked()
	local ST = C_SuperTrack
	if not (ST and ST.IsSuperTrackingAnything and ST.ClearAllSuperTracked) or not ST.IsSuperTrackingAnything() then return nil end
	if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return nil end
	return tostring(ST.GetHighestPrioritySuperTrackingType and ST.GetHighestPrioritySuperTrackingType())
		.. ":" .. tostring(ST.GetSuperTrackedQuestID and ST.GetSuperTrackedQuestID())
end

-- Questie-Fokus, Wegpunkt auf der Karte und Verfolgung des Spiels loesen (Questie merkt sich den Fokus und oeffnete ihn
-- nach /reload wieder). Alle drei ruehren an die Verfolgung: im Kampf braeche danach die Questliste des Spiels ab, weil
-- sie im Namen des Addons neu gezeichnet wird und Auren liest. Dann erst nach dem Kampf, und nur, was beim Klick schon
-- da war (was).
function Find.offMarks(was)
	local c = Questie and Questie.db and Questie.db.char
	local quest = c and c.TrackerFocus or nil
	local okP, pin, clear = pcall(Find.mapPin)
	if not okP then pin = nil end
	local okT, track = pcall(Find.tracked)
	if not okT then track = nil end
	if InCombatLockdown and InCombatLockdown() then
		was = was or { quest = quest, pin = pin, track = track }
		if was.quest or was.pin or was.track then C_Timer.After(2, function() pcall(Find.offMarks, was) end) end
		return
	end
	if quest and (not was or was.quest == quest) then
		local api = Questie.API
		local ok, done = pcall(function() return api.ClearFocusQuest() end)
		if not (ok and done) then pcall(function() QuestieLoader:ImportModule("TrackerUtils"):UnFocus() end) end
	end
	if pin and (not was or was.pin == pin) then pcall(clear) end
	if track and (not was or was.track == track) then pcall(C_SuperTrack.ClearAllSuperTracked) end
end

function Find.reset()
	Find.lockClear("button")
	Hand.stop(false) -- der Reiter geht unten mit allen anderen zu
	local d = db()
	d.prequest, d.recheck, d.playing, d.focusTab = nil, nil, nil, nil
	setDungeonOn(false) -- die Haken im Dungeon-Fenster bleiben, sie sind nur eine Auswahl
	-- Offene Fragen zum Gebiet gehoeren zu dem, was gerade zugeht.
	for _, name in ipairs({ "SAREVOCSOFTGUIDER_ZONE", "SAREVOCSOFTGUIDER_ZONE_TASK", "SAREVOCSOFTGUIDER_ZONE_KEEP" }) do
		if StaticPopup_Hide then pcall(StaticPopup_Hide, name) end
	end
	-- Vor Questie: mit Merker holte endFocus beim Loesen den Reiter von vor dem Fokus zurueck.
	focus.gid, focus.quest, focus.own, focus.back = nil, nil, nil, nil
	local left = Find.offTabs()
	Find.offTarget()
	pcall(Find.offMarks)
	if left > 0 then
		say("error", ("Auswahl aus, aber Polestar ließ %d Reiter offen - schließ sie dort von Hand."):format(left))
	else
		say("important", "Auswahl aus: keine Route mehr, du wählst frei neu. Für dein Gebiet drück Gebiet prüfen.")
	end
end

function Find.runBtn(b, owner)
	Find.lockClear("button") -- ein Klick des Spielers auf einen Knopf beendet den festen Weg; der Knopf setzt ggf. einen neuen
	local ok, err = pcall(b.run, owner)
	if not ok then say("error", Find.btnTitle(b) .. " ging nicht: " .. tostring(err)) end
	if b.key ~= "handin" then Hand.afterButton() end
end

-- Die Reihe neu belegen: Symbole, Tooltips, unbenutzte Plaetze verstecken.
function Find.iconsRefresh()
	local slots = Find.slots
	if not slots then return end
	local r1, r2, side = Find.rows()
	for i, s in ipairs(slots) do
		local b
		if i <= 10 then b = r1[i] elseif i <= 20 then b = r2[i - 10] else b = side end
		if b then
			s.def = b
			local ok, tex, full = pcall(b.icon)
			if not (ok and tex) then tex, full = Find.QMARK, false end
			s.icon:SetTexture(tex)
			-- Spielsymbole (Items, Faehigkeiten) haben den schwarzen Grund im Bild, ohne Alphakanal. Additiv gezeichnet
			-- zaehlt Schwarz nichts: der Grund wird durchsichtig, helle Teile leuchten (1.2.3). Bilder mit eigenem
			-- Alphakanal (ganz, `full`) und das Portraet bleiben normal.
			s.icon:SetBlendMode((Find.ICON_KEY_BLACK and not full and not b.portrait) and "ADD" or "BLEND")
			if full then s.icon:SetTexCoord(0, 1, 0, 1) else s.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
			if b.portrait then
				local okU, u = pcall(b.portrait)
				if okU and u and pcall(SetPortraitTexture, s.icon, u) then s.icon:SetTexCoord(0.12, 0.88, 0.12, 0.88) end
			end
			-- Haken `doll`: der Knopf zeichnet sich selbst (Figur); gelingt das nicht, bleibt das Symbol.
			if b.doll then
				local okD, drawn = pcall(b.doll, s)
				s.icon:SetAlpha((okD and drawn) and 0 or 1)
			end
			s:Show()
		else
			s.def = nil
			s:Hide()
		end
	end
	-- Lage: neben der Figur fangen die Reihen weiter rechts an, bei nur einer Reihe auch das Suchfeld. Mit zweiter Reihe
	-- waechst die Leiste um 30 px, Suchfeld und Fragezeichen ruecken nach unten.
	local two = #r2 > 0
	for i = 1, 20 do slots[i]:SetPoint("TOPLEFT", (side and 52 or 22) + (i - 1) % 10 * 30, i <= 10 and -49 or -79) end
	local bar, box, help = Find.barFrame, Find.searchBox, Find.helpBtn
	if bar then pcall(bar.SetHeight, bar, two and 136 or 106) end
	if box then
		local x = side and not two and 57 or 27
		pcall(box.ClearAllPoints, box)
		pcall(box.SetPoint, box, "TOPLEFT", x, two and -112 or -82)
		pcall(box.SetWidth, box, 289 - x)
	end
	if help then
		pcall(help.ClearAllPoints, help)
		pcall(help.SetPoint, help, "TOPLEFT", 296, two and -111 or -81)
	end
end

-- Deckkraft der schwarzen Kachel hinter jedem Symbol (1.2.2): 1 = voll deckend wie bis 1.2.0, 0 = ganz durchsichtig.
-- Die Symbole selbst bleiben voll deckend, ebenso das Aufleuchten unter der Maus.
Find.ICON_TILE_ALPHA = 0
-- Schwarzen Grund der Spielsymbole durchsichtig zeichnen (true) oder wie das Spiel (false); siehe iconsRefresh.
Find.ICON_KEY_BLACK = true

-- Die Knoepfe bauen: Reihe 1 (Plaetze 1-10) und Reihe 2 (11-20) mit 26x26 im Abstand 30, ihre Lage setzt iconsRefresh;
-- Platz 21 ist der grosse links daneben (Figur). Faengt auch die Ereignisse zum Auffrischen.
function Find.makeRow(parent)
	if Find.slots then return end
	Find.slots = {}
	for i = 1, 21 do
		local s = CreateFrame("Button", nil, parent)
		s:SetSize(26, 26)
		if i == 21 then
			s:SetSize(48, 56)
			s:SetPoint("TOPLEFT", 0, -49)
		end
		local bg = s:CreateTexture(nil, "BORDER")
		bg:SetAllPoints()
		bg:SetColorTexture(0, 0, 0, 1)
		bg:SetAlpha(Find.ICON_TILE_ALPHA)
		local ic = s:CreateTexture(nil, "ARTWORK")
		ic:SetPoint("TOPLEFT", 1, -1)
		ic:SetPoint("BOTTOMRIGHT", -1, 1)
		s.icon = ic
		s:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
		s:SetScript("OnMouseDown", function(self)
			self.icon:SetPoint("TOPLEFT", 2, -2)
			self.icon:SetPoint("BOTTOMRIGHT", 0, 0)
		end)
		s:SetScript("OnMouseUp", function(self)
			self.icon:SetPoint("TOPLEFT", 1, -1)
			self.icon:SetPoint("BOTTOMRIGHT", -1, 1)
		end)
		s:SetScript("OnClick", function(self)
			if self.def then Find.runBtn(self.def, self) end
		end)
		s:SetScript("OnEnter", function(self)
			if not self.def then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(Find.btnTitle(self.def))
			GameTooltip:AddLine(self.def.tip, 1, 1, 1, true)
			if self.def.tipExtra then
				local okX, text, r, g, b = pcall(self.def.tipExtra)
				if okX and text then GameTooltip:AddLine(text, r or 1, g or 1, b or 1, true) end
			end
			GameTooltip:Show()
		end)
		s:SetScript("OnLeave", GameTooltip_Hide)
		s:Hide()
		Find.slots[i] = s
	end
	local ev = CreateFrame("Frame")
	local due = false
	ev:SetScript("OnEvent", function()
		if due then return end
		due = true
		C_Timer.After(0.5, function()
			due = false
			local ok, err = pcall(Find.iconsRefresh)
			if not ok then say("error", "Knopfzeile nicht aufgefrischt: " .. tostring(err)) end
		end)
	end)
	for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED", "GROUP_ROSTER_UPDATE" }) do
		pcall(ev.RegisterEvent, ev, e)
	end
end

---------------------------------------------------------------------------
-- Bestand: was auf der Bank und in den Taschen lagert. Die Bank wird bei jedem Bankabruf neu gemerkt
-- (SarevocSoftGuiderDB.stock[Name-Realm]) und gilt bis zum naechsten Abruf; die Taschen der anderen Charaktere ebenfalls.
---------------------------------------------------------------------------

function Find.charKey()
	return tostring(UnitName("player")) .. "-" .. tostring(GetRealmName())
end

-- Der Eintrag dieses Charakters im Konto-Speicher.
function Find.stockRec()
	local a = acct()
	if type(a.stock) ~= "table" then a.stock = {} end
	local key = Find.charKey()
	local r = a.stock[key]
	if type(r) ~= "table" then
		r = {}
		a.stock[key] = r
	end
	local _, cls = UnitClass("player")
	r.name, r.class = UnitName("player"), cls
	return r
end

-- Inhalt der Behaelter `list` als { [itemID] = Anzahl }; C_Container, sonst die alten Funktionen.
function Find.scan(list)
	local out = {}
	local CC = C_Container
	for _, bag in ipairs(list) do
		local n
		if CC and CC.GetContainerNumSlots then n = CC.GetContainerNumSlots(bag) elseif GetContainerNumSlots then n = GetContainerNumSlots(bag) end
		for slot = 1, n or 0 do
			local id, count
			if CC and CC.GetContainerItemInfo then
				local info = CC.GetContainerItemInfo(bag, slot)
				if type(info) == "table" then id, count = info.itemID, info.stackCount end
			elseif GetContainerItemInfo then
				local t = { GetContainerItemInfo(bag, slot) }
				id, count = t[10], t[2]
			end
			if id then out[id] = (out[id] or 0) + (count or 1) end
		end
	end
	return out
end

-- Ausruestung in den Behaeltern `list` als Verweise ("item:...", mit Verzauberung und Anhaengsel), ohne Doppelte.
function Find.gearLinks(list)
	local out, seen = {}, {}
	local CC = C_Container
	local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
	for _, bag in ipairs(list) do
		for slot = 1, CC.GetContainerNumSlots(bag) or 0 do
			local link = CC.GetContainerItemLink(bag, slot)
			link = type(link) == "string" and link:match("item:[%-%d:]+")
			if link and not seen[link] then
				seen[link] = true
				local _, _, _, loc = instant(link)
				if loc and loc ~= "" and loc ~= "INVTYPE_NON_EQUIP_IGNORE" and loc ~= "INVTYPE_BAG" then out[#out + 1] = link end
			end
		end
	end
	return out
end

function Find.bagList()
	local list = {}
	for b = 0, NUM_BAG_SLOTS or 4 do list[#list + 1] = b end
	return list
end

function Find.bankList()
	local list = { BANK_CONTAINER or -1 }
	local first = (NUM_BAG_SLOTS or 4) + 1
	for b = first, first - 1 + (NUM_BANKBAGSLOTS or 6) do list[#list + 1] = b end
	return list
end

-- final: beim Schliessen. Liefert der Client die Bank nicht (0 Plaetze), bleibt der alte Stand; beim Schliessen
-- ersetzt ein leeres Ergebnis keinen vollen Stand (die Bank kann dann schon geleert gemeldet werden).
function Find.snapBank(final)
	local CC = C_Container
	local slots = CC and CC.GetContainerNumSlots or GetContainerNumSlots
	local okN, n = pcall(slots, BANK_CONTAINER or -1)
	if not (okN and tonumber(n) and n > 0) then return end
	local items = Find.scan(Find.bankList())
	local r = Find.stockRec()
	if final and next(items) == nil and type(r.bank) == "table" and next(r.bank) ~= nil then return end
	r.bank, r.bankTime = items, time()
	local okG, gear = pcall(Find.gearLinks, Find.bankList())
	r.bankGear = okG and gear or nil -- die Nummern allein verlieren Verzauberung und Anhaengsel
end

function Find.snapBags()
	local r = Find.stockRec()
	r.bags, r.bagsTime = Find.scan(Find.bagList()), time()
end

-- Ereignisse fuer die Merker; einmal beim Einloggen aufrufen.
function Find.stockInit()
	if Find.stockFrame then return end
	local f = CreateFrame("Frame")
	Find.stockFrame = f
	local bankDue, bagsDue = false, false
	local function guarded(fn)
		local ok, err = pcall(fn)
		if not ok then say("error", "Bestand nicht gemerkt: " .. tostring(err)) end
	end
	f:SetScript("OnEvent", function(_, event)
		if event == "BANKFRAME_OPENED" then
			Find.bankOpen = true
			guarded(Find.snapBank)
		elseif event == "BANKFRAME_CLOSED" then
			-- Nur wenn seit dem letzten Merker noch eine Aenderung wartet; sonst gilt der Stand von der offenen Bank.
			if Find.bankOpen and bankDue then guarded(function() Find.snapBank(true) end) end
			Find.bankOpen = false
		elseif event == "PLAYER_LOGOUT" then
			guarded(Find.snapBags)
		else
			if Find.bankOpen and not bankDue then
				bankDue = true
				C_Timer.After(0.5, function()
					bankDue = false
					if Find.bankOpen then guarded(Find.snapBank) end
				end)
			end
			if event == "BAG_UPDATE" and not bagsDue then
				bagsDue = true
				C_Timer.After(5, function()
					bagsDue = false
					guarded(Find.snapBags)
				end)
			end
		end
	end)
	for _, e in ipairs({ "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED", "BAG_UPDATE", "PLAYER_LOGOUT" }) do
		pcall(f.RegisterEvent, f, e)
	end
end

-- Bestand eines Items: { bags, bank, bankTime, polestar, alts = { { name, bags, bank } } }.
function Find.stock(id)
	local out = { bags = 0, bank = 0, alts = {} }
	local okC, n = pcall(GetItemCount, id)
	if okC and tonumber(n) then out.bags = n end
	local key = Find.charKey()
	local mine = Find.stockRec()
	if mine.bankTime and type(mine.bank) == "table" then
		out.bank, out.bankTime = mine.bank[id] or 0, mine.bankTime
	else
		local M = Polestar and Polestar.Materials
		if M and M.Have then
			local ok, _, parts = pcall(M.Have, id)
			if ok and type(parts) == "table" then out.bank, out.polestar = parts.bank or 0, true end
		end
	end
	local tail = "-" .. tostring(GetRealmName())
	for k, r in pairs(acct().stock or {}) do
		if k ~= key and type(r) == "table" and k:sub(-#tail) == tail then
			local b = type(r.bags) == "table" and r.bags[id] or 0
			local bk = type(r.bank) == "table" and r.bank[id] or 0
			if b + bk > 0 then out.alts[#out.alts + 1] = { name = r.name or k, bags = b, bank = bk } end
		end
	end
	table.sort(out.alts, function(a, b) return a.name < b.name end)
	return out
end

-- "<Item>: 12 in den Taschen, 40 auf der Bank (Stand 14.12. 10:30). Twinks: Name 20."; nil, wenn nirgends etwas liegt.
function Find.stockText(id)
	local s = Find.stock(id)
	local total = s.bags + s.bank
	for _, a in ipairs(s.alts) do total = total + a.bags + a.bank end
	if total <= 0 then return nil end
	local parts = {}
	if s.bags > 0 then parts[#parts + 1] = s.bags .. " in den Taschen" end
	if s.bank > 0 then
		local stand = s.bankTime and (" (Stand " .. date("%d.%m. %H:%M", s.bankTime) .. ")") or (s.polestar and " (laut Polestar)" or "")
		parts[#parts + 1] = s.bank .. " auf der Bank" .. stand
	end
	local text = Find.itemName(id) .. ":"
	if #parts > 0 then text = text .. " " .. table.concat(parts, ", ") .. "." else text = text .. " nichts bei diesem Charakter." end
	if #s.alts > 0 then
		local tw = {}
		for _, a in ipairs(s.alts) do tw[#tw + 1] = a.name .. " " .. (a.bags + a.bank) end
		text = text .. " Twinks: " .. table.concat(tw, ", ") .. "."
	end
	return text
end

-- Je Item (hoechstens 3) eine Bestandszeile; hat keins etwas: "Bestand: nichts davon."
function Find.stockSay(ids)
	local n, any = 0, false
	for _, id in ipairs(ids or {}) do
		if n >= 3 then break end
		n = n + 1
		local ok, text = pcall(Find.stockText, id)
		if ok and text then
			any = true
			say("important", text)
		end
	end
	if n > 0 and not any then say("important", "Bestand: nichts davon.") end
end

-- Freitext: der Treffer von Polestars Suche (Item, genauer Name zuerst) und sein Bestand.
function Find.freeStock(ns, text)
	local S2 = ns.Search
	if not (S2 and S2.Query) then return end
	local ok, results = pcall(S2.Query, text, { kinds = { item = true }, limit = 3 })
	if not (ok and type(results) == "table" and results[1]) then return end
	local pick = results[1]
	for _, r in ipairs(results) do
		if tostring(r.title or ""):lower() == text:lower() then pick = r; break end
	end
	local id = tonumber(pick.id)
	if not id then return end
	local okT, line = pcall(Find.stockText, id)
	if okT and line then say("important", line) end
end

-- Eigene Teile aus den Taschen und von der gemerkten Bank -> { { link, id, where = "Taschen" | "Bank" }, ... }. Rechnet
-- Bewertung.lua (Find.V), sind es die echten Verweise; sonst und fuer eine Bank von vor 1.37.0 nur die Nummern.
function Find.ownGear()
	local out, seen = {}, {}
	local function add(link, where)
		local id = tonumber(link:match("item:(%d+)"))
		if id and not seen[where .. link] then
			seen[where .. link] = true
			out[#out + 1] = { link = link, id = id, where = where }
		end
	end
	local function ids(list, where)
		for id in pairs(type(list) == "table" and list or {}) do add("item:" .. id, where) end
	end
	local okL, links = pcall(function() return Find.V and Find.gearLinks(Find.bagList()) end)
	if okL and links then
		for _, link in ipairs(links) do add(link, "Taschen") end
	else
		local okB, bag = pcall(function() return Find.scan(Find.bagList()) end)
		ids(okB and bag, "Taschen")
	end
	local okS, r = pcall(Find.stockRec)
	if okS and Find.V and type(r.bankGear) == "table" then
		for _, link in ipairs(r.bankGear) do add(tostring(link), "Bank") end
	elseif okS then
		ids(r.bank, "Bank")
	end
	return out
end

-- Taugt ein eigenes Teil? Traegt Platz und Gewinn in o ein: pct, delta = verzaubert wie das getragene, now = wie es ist.
-- -> "better" (Anlegen lohnt sich; needs = erst mit dieser Verzauberung), "other" (schlechter, erst ab Stufe req tragbar oder
-- nicht vergleichbar), nil, pending
function Find.ownCheck(G, o, state)
	if not state then
		local r, pend = Find.reward(G, o.id)
		if not r then return nil, pend end
		o.slot, o.delta, o.pct, o.empty = r.slot, r.delta, r.pct, r.empty
		return "better"
	end
	local V, ahead = Find.V, Find.AUSR_AHEAD
	local r, pend = V.Compare(state, o.link, true, ahead)
	if not r or r.equipped then return nil, pend end
	local now = V.Compare(state, o.link, false, ahead, r.slot) or r
	o.slot, o.delta, o.pct, o.empty, o.effect, o.now = r.slot, r.delta, r.pct, r.empty, r.effect, now.pct
	o.needs = r.better and not now.better or nil
	o.req = r.minLevel > state.c.level and r.minLevel or nil
	if r.better and not (r.effect or o.req) then return "better" end
	-- weit Schlechteres (Entzauberware, alte Stufen) bleibt weg
	if r.effect or (o.req and r.better) or (now.pct or -100) > -50 then return "other" end
	return nil
end

-- Hoechstens drei eigene Teile, die besser sind als das getragene, das beste zuerst.
function Find.betterOwned(G, state)
	local out = {}
	for _, o in ipairs(Find.ownGear()) do
		if Find.ownCheck(G, o, state) == "better" then out[#out + 1] = o end
	end
	table.sort(out, Find.better)
	while #out > 3 do out[#out] = nil end
	return out
end

---------------------------------------------------------------------------
-- Ausruestung (ab 1.5.0): Tabelle je Platz - getragen, im Besitz, Vorschlaege mit Fundort -, die Figur im
-- Knopf und die Rechnung im Hintergrund. Die reine Logik steht in Ausruestung.lua (Find.A = priv.Ausruestung), der Vergleich
-- in Bewertung.lua (Find.V), der Zweck der Skillung, solo oder Dungeon, in Skillung.lua (Find.S). Jedes Teil zaehlt
-- samt Verzauberung, ein Vorschlag, als truege er die des getragenen, ein eigenes Teil, wie es ist.
-- Gerechnet wird nur ausserhalb des Kampfs, hoechstens alle 30 Sekunden, die Quests in einer Coroutine mit etwa
-- 40 Eintraegen je Bild. Innerhalb der Coroutine steht kein pcall um eine Abgabe (Lua 5.1 erlaubt das nicht);
-- geschuetzt wird sie als Ganzes durch coroutine.resume.
-- Ein Ergebnis gilt nur fuer Talentlinie und Zweck, mit denen es gerechnet ist (st.line). Wechselt etwas davon,
-- verschwindet es sofort, und die neue Rechnung beginnt gleich, ohne die 30 Sekunden Abstand.
---------------------------------------------------------------------------

Find.AUSR_WAIT = 30 -- Sekunden zwischen zwei Rechnungen
Find.AUSR_LOOK = { 0.3, 2, 6 } -- so viele Sekunden nach einem Talentereignis wird die Linie geprueft (Bewertung liest bei 1.5 und 5 nach)
Find.AUSR_TALENTS = { ACTIVE_TALENT_GROUP_CHANGED = true, TRAIT_CONFIG_UPDATED = true, CHARACTER_POINTS_CHANGED = true, PLAYER_TALENT_UPDATE = true }
Find.ausr = { last = -1000, stamp = -1000, retries = 0, lit = {}, labels = {} }

-- Verzauberung eines getragenen Teils (Text, Zustand) aus dem Tooltip; nil, nil wenn nichts zu lesen ist.
-- Zustand: "ench", "none" (liesse sich verzaubern) oder nil. Der Platz 17 kennt Schild und Waffe, der Platz 18 das Zielfernrohr.
function Find.ausrEnchant(slot, link)
	local A = Find.A
	local lines, got = {}, false
	local enchType = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.ItemEnchantmentPermanent
	if C_TooltipInfo and C_TooltipInfo.GetInventoryItem then
		local ok, data = pcall(C_TooltipInfo.GetInventoryItem, "player", slot)
		if ok and type(data) == "table" and type(data.lines) == "table" then
			got = true
			for i, l in ipairs(data.lines) do
				local c = type(l) == "table" and l.leftColor
				lines[i] = { leftText = l.leftText, type = l.type, leftColor = type(c) == "table" and { r = c.r, g = c.g, b = c.b } or nil }
			end
		end
	end
	if not got then
		local tip = Find.ausrScanTip
		if not tip then
			tip = CreateFrame("GameTooltip", "SarevocSoftGuiderScanTip", nil, "GameTooltipTemplate")
			Find.ausrScanTip = tip
		end
		tip:SetOwner(WorldFrame, "ANCHOR_NONE")
		tip:SetInventoryItem("player", slot)
		for i = 1, tip:NumLines() do
			local fs = _G["SarevocSoftGuiderScanTipTextLeft" .. i]
			if fs then
				local r, g, b = fs:GetTextColor()
				lines[i] = { leftText = fs:GetText(), leftColor = { r = r, g = g, b = b } }
			end
		end
	end
	local id = A.enchantId(link)
	local text = A.enchantFromLines(lines, enchType, id)
	local kind
	if slot == 17 or slot == 18 then
		local fn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
		local okI, _, _, _, equipLoc, _, classID, subID = pcall(fn, link)
		if okI then
			if slot == 17 and equipLoc == "INVTYPE_SHIELD" then kind = "shield"
			elseif slot == 17 and classID == 2 then kind = "weapon"
			elseif slot == 18 and classID == 2 and (subID == 2 or subID == 3 or subID == 18) then kind = "scope" end
		end
	end
	return text, A.enchantState(slot, text, kind, id), kind
end

-- Getragene Teile: { [Platz] = { link, name, ench, enchState, kit, kind, is2H } }. name gibt es nur, solange das Spiel das Teil
-- noch laedt (etwa kurz nach dem Einloggen): Dann steht im Verweis kein Name ("[]") und im Tooltip keine Verzauberung.
function Find.ausrEquipped()
	local eq = {}
	for _, s in ipairs(Find.A.SLOTS) do
		local ok, link = pcall(GetInventoryItemLink, "player", s[1])
		if ok and link then
			local e = { link = link }
			if link:find("|h%[%s*%]|h") then
				local okI, name = pcall(GetItemInfo, link)
				e.name = "[" .. (okI and name or Find.itemName(tonumber(link:match("item:(%d+)")))) .. "]"
			end
			local okE, text, state, kind = pcall(Find.ausrEnchant, s[1], link)
			if okE then e.ench, e.enchState, e.kind = text, state, kind end
			e.kit = Find.A.isKit(s[1], Find.A.enchantId(link), e.ench)
			if s[1] == 16 then
				local fn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
				local okI, _, _, _, equipLoc = pcall(fn, link)
				e.is2H = okI and equipLoc == "INVTYPE_2HWEAPON" or false
			end
			eq[s[1]] = e
		end
	end
	return eq
end

-- Gelernte Rezepte je Charakter (SarevocSoftGuiderCharDB.recipes[Zauber] = true), gelesen beim Oeffnen eines Berufs.
function Find.recipesScan(learned)
	local db = SarevocSoftGuiderCharDB
	if type(db) ~= "table" then return end
	if type(db.recipes) ~= "table" then db.recipes = {} end
	if type(db.recipeNames) ~= "table" then db.recipeNames = {} end
	if learned then
		db.recipes[learned] = true
		if GetSpellInfo then
			local okN, n = pcall(GetSpellInfo, learned)
			if okN and type(n) == "string" and n ~= "" then db.recipeNames[learned] = n end
		end
	end
	if not (C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs and C_TradeSkillUI.GetRecipeInfo) then return end
	local ok, ids = pcall(C_TradeSkillUI.GetAllRecipeIDs)
	if not (ok and type(ids) == "table") then return end
	for _, id in ipairs(ids) do
		local okR, info = pcall(C_TradeSkillUI.GetRecipeInfo, id)
		if okR and type(info) == "table" and info.learned then
			db.recipes[id] = true
			if type(info.name) == "string" and info.name ~= "" then db.recipeNames[id] = info.name end
		end
	end
end

-- Namen der Ruestungssets in den Taschen (bekannte Sets oder Name mit "Ruestungsset" / "Armor Kit"), sortiert, ohne Doppelte.
function Find.ausrBagKits()
	local A = Find.A
	local out, seen = {}, {}
	local okB, bag = pcall(function() return Find.scan(Find.bagList()) end)
	if not (okB and type(bag) == "table") then return out end
	for id in pairs(bag) do
		local name = A.KIT_ITEMS[id]
		if not name then
			local okI, n = pcall(GetItemInfo, id)
			if okI and type(n) == "string" and (n:find("Rüstungsset", 1, true) or n:find("Armor Kit", 1, true)) then name = n end
		end
		if name and not seen[name] then seen[name] = true; out[#out + 1] = name end
	end
	table.sort(out)
	return out
end

-- Lesen mit Drossel: ohne Rezeptnummer hoechstens einmal je Sekunde, mit Rezeptnummer immer.
function Find.recipesRun(learned)
	if not learned then
		local okT, now = pcall(GetTime)
		if okT and type(now) == "number" then
			if Find.recipeLast and now - Find.recipeLast < 1 then return end
			Find.recipeLast = now
		end
	end
	pcall(Find.recipesScan, learned)
end

-- Alle zwei Sekunden: Berufsfenster offen (ProfessionsFrame, sonst TradeSkillFrame) -> lesen.
function Find.recipesTick()
	local fr = _G.ProfessionsFrame or _G.TradeSkillFrame
	if not fr or not fr.IsShown then return end
	local ok, shown = pcall(fr.IsShown, fr)
	if ok and shown then Find.recipesRun() end
end

function Find.recipesInit()
	if Find.recipeFrame then return end
	local f = CreateFrame("Frame")
	Find.recipeFrame = f
	f:SetScript("OnEvent", function(_, event, arg)
		local learned = event == "NEW_RECIPE_LEARNED" and tonumber(arg) or nil
		Find.recipesRun(learned)
		if C_Timer and C_Timer.After then
			pcall(C_Timer.After, 0.5, function() Find.recipesRun(learned) end)
			pcall(C_Timer.After, 2, function() Find.recipesRun(learned) end)
		end
	end)
	for _, e in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED", "NEW_RECIPE_LEARNED" }) do
		pcall(f.RegisterEvent, f, e)
	end
	if not Find.recipeTicker and C_Timer and C_Timer.NewTicker then
		local okK, tk = pcall(C_Timer.NewTicker, 2, Find.recipesTick)
		if okK then Find.recipeTicker = tk end
	end
end

function Find.knownRecipe(spell)
	local db = SarevocSoftGuiderCharDB
	if type(db) == "table" and type(db.recipes) == "table" and db.recipes[spell] then return true end
	if IsPlayerSpell then
		local ok, r = pcall(IsPlayerSpell, spell)
		return ok and r and true or false
	end
	return false
end

-- Vorschlaege ueber Questbelohnungen hinaus: Teile aus Polestars Codex mit Stufe von Stufe-12 bis Stufe+3, die ein Upgrade
-- sind und eine annehmbare Quelle haben (Beute ab 5 %, Haendler, bekanntes Rezept).
Find.AUSR_AHEAD = 3
Find.AUSR_BEHIND = 12
Find.AUSR_TOP = 6 -- je Platz so viele Kandidaten bekommen eine Quellensuche
Find.AUSR_SKIP_INV = { [4] = true, [18] = true, [19] = true, [24] = true, [27] = true } -- Hemd, Tasche, Wappenrock, Munition, Koecher

-- Fuehrt fn in einer eigenen Coroutine aus und reicht deren Abgaben nach aussen weiter: ein Fehler darin bricht nur fn ab.
function Find.ausrSub(fn)
	local co = coroutine.create(fn)
	while true do
		local ok = coroutine.resume(co)
		if not ok or coroutine.status(co) == "dead" then return ok end
		coroutine.yield()
	end
end

-- Kandidaten der Stufe (im Speicher gemerkt je Stufe); gibt etwa alle 300 Pruefungen ab. Nur in einer Coroutine rufen.
function Find.ausrCand(ns, DB, level)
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
	st.cand = { level = level, ids = ids }
	return ids
end

-- Sucht die Vorschlaege und haengt sie an extra; acc.pending meldet noch ladende Gegenstandsdaten.
function Find.ausrSuggest(ns, G, DB, ownedIds, extra, tick, acc, state)
	local A, Lk, C = Find.A, ns.Lookup, ns.Codex
	if not (Lk and Lk.Sources and C and C.Each and DB.Get) then return end
	local level = UnitLevel("player") or 1
	local per = {}
	for _, id in ipairs(Find.ausrCand(ns, DB, level)) do
		if not ownedIds[id] then
			tick()
			local r, pend = Find.reward(G, id, state)
			if pend then acc.pending = true end
			if r and r.slot then
				local list = per[r.slot] or {}
				per[r.slot] = list
				list[#list + 1] = { slot = r.slot, delta = r.delta, pct = r.pct, empty = r.empty, effect = r.effect, item = id }
				table.sort(list, A.better)
				while #list > Find.AUSR_TOP do list[#list] = nil end
			end
		end
	end
	for _, list in pairs(per) do
		for _, c in ipairs(list) do
			tick()
			local okS, rows = pcall(Lk.Sources, "item", c.item, true)
			if okS and type(rows) == "table" then
				for _, row in ipairs(rows) do
					local kind = A.acceptSource(row, Find.knownRecipe)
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
						extra[#extra + 1] = c
						break
					end
				end
			end
		end
	end
end

-- Die Rechnung (laeuft in einer Coroutine): Besitz, Belohnungen, Vorschlaege, Zusammenfuehrung. Schreibt das Ergebnis erst am Ende.
function Find.ausrWork(st)
	local A, V = Find.A, Find.V
	local owned, others, rewards, extra, pending = {}, {}, {}, {}, false
	local n = 0
	local function tick()
		n = n + 1
		if n % 40 == 0 then coroutine.yield() end
	end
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

-- Alles Gerechnete verwerfen, auch eine laufende Rechnung.
function Find.ausrDrop()
	local st = Find.ausr
	st.co, st.next, st.running = nil, nil, false
	if Find.ausrDriver then Find.ausrDriver:Hide() end
	st.rows, st.pending, st.noGear, st.bankSeen, st.tries = nil, nil, nil, nil, nil
	st.lit, st.labels, st.stamp, st.retries = {}, {}, -1000, 0
end

-- Gilt das Ergebnis noch fuer Talentlinie und Zweck? Sonst weg damit und sofort neu rechnen -> true nach einem Wechsel
function Find.ausrTurn()
	local st, V = Find.ausr, Find.V
	local line = st.line and V and V.Line()
	if not line or line == st.line then return false end
	Find.ausrDrop()
	st.line = line
	Find.ausrRequest(0, true)
	if not InCombatLockdown() then pcall(Find.iconsRefresh) end
	pcall(Find.ausrFill)
	return true
end

-- Nach einem Talentereignis dreimal pruefen; ein neues beginnt von vorn. Haben beide Skillungen dieselbe Linie und
-- denselben Zweck, bleibt das Ergebnis stehen, und nur die Kopfzeile wechselt.
function Find.ausrTalents()
	local st = Find.ausr
	local mine = {}
	st.look = mine
	for _, s in ipairs(Find.AUSR_LOOK) do
		C_Timer.After(s, function()
			if st.look == mine then pcall(function() return Find.ausrTurn() or Find.ausrFill() end) end
		end)
	end
end

-- Ein Schritt der Rechnung (je Bild einmal, nicht im Kampf). Fertig oder gescheitert: Treiber aus.
function Find.ausrStep()
	local st = Find.ausr
	if not st.running or not st.co or InCombatLockdown() then return end
	local ok = coroutine.resume(st.co)
	if ok and coroutine.status(st.co) ~= "dead" then return end
	st.running, st.co = false, nil
	if Find.ausrDriver then Find.ausrDriver:Hide() end
	local nxt = ok and st.next or nil
	st.next = nil
	-- Mitten in der Rechnung gewechselt: Das Ergebnis gehoert noch zur alten Linie.
	if nxt and nxt.line then st.line = nxt.line end
	if Find.ausrTurn() then return end
	if nxt then
		st.rows, st.pending, st.noGear, st.bankSeen = nxt.rows, nxt.pending, nxt.noGear, nxt.bankSeen
		st.lit, st.labels = Find.A.lit(nxt.rows), Find.A.litLabels(nxt.rows)
		st.stamp, st.tries = GetTime(), nil
		-- Laedt Polestar noch Gegenstandsdaten, kommt in 30 Sekunden ein neuer Versuch (hoechstens dreimal).
		if nxt.pending and st.retries < 3 then
			st.retries = st.retries + 1
			Find.ausrRequest(Find.AUSR_WAIT)
		else
			st.retries = 0
		end
	end
	pcall(Find.iconsRefresh)
	pcall(Find.ausrFill)
	if st.dirty then Find.ausrRequest(0) end
end

function Find.ausrStart()
	local st = Find.ausr
	if st.running or not Find.A then return end
	if InCombatLockdown() then st.waitCombat = true; return end
	local line = Find.V and Find.V.Line() or nil
	if st.line and line ~= st.line then Find.ausrDrop() end
	st.line = line
	st.dirty, st.waitCombat, st.running, st.last = false, false, true, GetTime()
	st.mark = Find.V and Find.V.Mark() or nil
	st.co = coroutine.create(function() Find.ausrWork(st) end)
	if not Find.ausrDriver then
		Find.ausrDriver = CreateFrame("Frame")
		Find.ausrDriver:SetScript("OnUpdate", function() pcall(Find.ausrStep) end)
	end
	Find.ausrDriver:Show()
end

-- Eine Rechnung anfordern: fruehestens nach `delay` Sekunden und nie naeher als 30 Sekunden an der letzten. soon (neue
-- Talentlinie): ohne diesen Abstand, auch wenn schon eine spaetere Rechnung wartet.
function Find.ausrRequest(delay, soon)
	local st = Find.ausr
	st.dirty = true
	if st.timer and not soon then return end
	local wait = math.max(delay or 0, soon and 0 or Find.AUSR_WAIT - (GetTime() - st.last))
	local mine = {}
	st.timer = mine
	C_Timer.After(math.max(wait, 0), function()
		if st.timer ~= mine then return end
		st.timer = nil
		if st.running then return end
		pcall(Find.ausrStart)
	end)
end

-- Etwas am Getragenen neu verzaubert? Dann neu rechnen. Geprueft wird hoechstens je Sekunde einmal, denn das Ereignis kommt
-- auch fuer Haltbarkeit und Munition.
function Find.ausrCheck()
	local st, V = Find.ausr, Find.V
	if not V or st.markTimer then return end
	st.markTimer = true
	C_Timer.After(1, function()
		st.markTimer = nil
		local mark = V.Mark()
		if mark ~= st.mark then
			st.mark = mark
			Find.ausrRequest(0)
		end
	end)
end

-- Zeile fuer den Tooltip eines Teils (Taschen, Beute, Haendler): So, wie es ist, ist es nicht besser, mit der Verzauberung
-- des getragenen Teils aber schon. -> links, rechts | nil
function Find.ausrTipLine(link)
	local V = Find.V
	local state = V and V.State()
	local now = state and V.Compare(state, link)
	if not now or now.better or now.equipped or now.effect then return nil end
	local plan = V.Compare(state, link, true, 0, now.slot)
	if not (plan and plan.better and plan.pct) then return nil end
	local worn = state.link[now.slot]
	local okE, text = pcall(Find.ausrEnchant, now.slot, worn)
	return "Mit deiner Verzauberung" .. (okE and text and " (" .. text .. ")" or ""), Find.A.pct(plan.pct)
end

-- Ereignisse; einmal beim Einloggen. Das Anstossen ist billig, die Rechnung selbst gedrosselt.
function Find.ausrInit()
	if Find.ausrFrame or not Find.A then return end
	local f = CreateFrame("Frame")
	Find.ausrFrame = f
	f:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_ENABLED" then
			if Find.ausr.waitCombat then Find.ausrRequest(0, not Find.ausr.rows) end -- gilt nichts mehr, dann sofort
		elseif event == "PLAYER_ENTERING_WORLD" then
			Find.ausrRequest(10)
		elseif event == "UNIT_INVENTORY_CHANGED" then
			-- Verzauberung und Getragenes im offenen Fenster sofort nachziehen, hoechstens alle 0.5 Sekunden.
			local st = Find.ausr
			if Find.ausrWin and Find.ausrWin:IsShown() and not st.fillTimer then
				st.fillTimer = true
				C_Timer.After(0.5, function()
					st.fillTimer = nil
					pcall(Find.ausrFill)
				end)
			end
			Find.ausrCheck()
		elseif Find.AUSR_TALENTS[event] then
			Find.ausrTalents()
		elseif event == "BANKFRAME_CLOSED" or event == "PLAYER_EQUIPMENT_CHANGED" then
			Find.ausrRequest(1)
		else
			Find.ausrRequest(0)
		end
	end)
	for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "BANKFRAME_CLOSED",
		"QUEST_TURNED_IN", "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED" }) do
		pcall(f.RegisterEvent, f, e)
	end
	for e in pairs(Find.AUSR_TALENTS) do pcall(f.RegisterEvent, f, e) end
	pcall(f.RegisterUnitEvent, f, "UNIT_INVENTORY_CHANGED", "player")
	local ns = Polestar
	local H = ns and ns.Hooks
	if Find.V and H and H.ItemLines and H.AddLine then
		pcall(H.ItemLines, "SarevocSoftGuider", function(tooltip, link)
			if type(link) ~= "string" or (ns.Get and not ns.Get("gear.tooltip")) then return end
			local left, right = Find.ausrTipLine(link)
			if left then H.AddLine(tooltip, left, right, 0.69, 0.72, 0.8, 0.42, 0.85, 0.6) end
		end)
	end
	pcall(Find.recipesInit)
	Find.ausrRequest(10)
end

-- Ein Bildpunkt des Bildschirms in Einheiten des Rahmens (fuer die fette Schrift); ohne Angaben 1, begrenzt auf 0.3 bis 1.
function Find.ausrPixel(frame)
	local px = 1
	local okP, _, h = pcall(GetPhysicalScreenSize)
	local okE, e = pcall(function() return frame:GetEffectiveScale() end)
	if okP and type(h) == "number" and h > 0 and okE and type(e) == "number" and e > 0 then px = 768 / (h * e) end
	if px < 0.3 then px = 0.3 elseif px > 1 then px = 1 end
	return px
end

-- Verzauberung in der Spalte "Getragen": "Verzaubert:" (bei einem Ruestungsset "Ruestungsset:", per label) golden und fett
-- (zweimal gezeichnet, um einen Bildpunkt versetzt), dahinter der Text in Gruen. Ohne Text und ohne miss bleibt alles aus.
-- miss ({ icon, text, tips } aus A.missing): statt dessen Symbol und roter fetter Melder in Zeile 2, die Tipps im Tooltip.
function Find.ausrEnchShow(cell, text, label, miss)
	local px = Find.ausrPixel(cell)
	cell.labBold:ClearAllPoints()
	cell.labBold:SetPoint("TOPLEFT", cell.lab, "TOPLEFT", px, 0)
	local lab = label or "Verzaubert:"
	cell.lab:SetText(lab)
	cell.labBold:SetText(lab)
	cell.val:SetText(text and ("|cff4cff4c" .. text .. "|r") or "")
	for _, fs in ipairs({ cell.lab, cell.labBold, cell.val }) do
		if text then fs:Show() else fs:Hide() end
	end
	cell.missTips = nil
	if not cell.miss then return end
	cell.missBold:ClearAllPoints()
	cell.missBold:SetPoint("TOPLEFT", cell.miss, "TOPLEFT", px, 0)
	if miss and not text then
		cell.missIcon:SetTexture(miss.icon == "kit" and "Interface\\Icons\\Trade_LeatherWorking" or "Interface\\Icons\\Trade_Engraving")
		cell.miss:SetText(miss.text)
		cell.missBold:SetText(miss.text)
		cell.missIcon:Show(); cell.miss:Show(); cell.missBold:Show()
		cell.missTips = miss.tips
	else
		cell.missIcon:Hide(); cell.miss:Hide(); cell.missBold:Hide()
	end
end

-- Zeile der Tabelle: nur Text und Verweise. Je Zelle zwei Zeilen (1, 2), dazu Verweis und die Angaben fuer den Rechenweg
-- (eqCalc, owCalc, rwCalc, siehe Find.ausrCalc); rw zusaetzlich Gewinn. wait: Das Spiel laedt eines der Teile noch, solange steht
-- Polestars Name da (siehe Find.ausrAwait).
function Find.ausrCells(row, level, bagKits)
	local A = Find.A
	local grey = "|cff808080"
	local c = { eq1 = grey .. "leer|r", eq2 = "", ow1 = grey .. "-|r", ow2 = "", rw1 = grey .. "-|r", rw2 = "", gain = "" }
	local e = row.equipped
	local ench = e and e.ench
	local function loaded(item)
		local okN, name = pcall(GetItemInfo, item)
		if not (okN and name) then c.wait = true; return nil end
		return name
	end
	if e then
		c.eq1, c.eqLink, c.wait = e.name or e.link, e.link, e.name and true or nil
		c.eqCalc = { link = e.link, slot = row.slot, ench = ench, worn = true }
		if e.ench or e.enchState == "ench" then
			c.eqEnch = e.ench or "ja" -- golden und fett ueber Find.ausrEnchShow, nicht in eq2; "ja", solange ihr Text fehlt
			c.eqLabel = A.enchantLabel(e.kit)
		else
			c.eqMiss = A.missing(row.slot, e, SarevocSoftGuiderCharDB and SarevocSoftGuiderCharDB.recipeNames or {}, bagKits or {})
			if not c.eqMiss and e.enchState == "none" then c.eq2 = "|cffff2020nicht verzaubert|r" end -- rot, Jus Wunsch
			if c.eqMiss or e.enchState == "none" then c.enchOpen = true end -- zaehlt in der Zusammenfassung als "noch nicht"
		end
	end
	local o, r = row.owned or row.other, row.reward
	if o then
		local link = o.link or "item:" .. o.id
		local name = loaded(link)
		c.owLink, c.ow2 = link, A.ownLine(o)
		c.owCalc = { link = link, slot = row.slot, ench = ench, plan = (o.needs or o.req) and true or false }
		if o == row.owned then
			c.ow1 = Find.itemText(link, Find.itemName(o.id))
		else
			-- nicht besser: grau, damit man sieht, dass es verglichen wurde
			c.ow1, c.ow2 = grey .. "[" .. tostring(name or Find.itemName(o.id)) .. "]|r", grey .. c.ow2 .. "|r"
		end
	end
	if r then
		loaded(r.item)
		c.rw1, c.rwLink = Find.itemText(r.item), "item:" .. r.item
		if r.req and level and r.req > level then c.rw1 = c.rw1 .. " |cff9a9a9a(ab Stufe " .. r.req .. ")|r" end
		c.rw2 = A.sourceLine(r)
		local note = A.clash(r.pct, r.second)
		c.gain = A.gain(r) .. (note and "\n|cffff9f43" .. note .. "|r" or "")
		c.rwCalc = { link = c.rwLink, slot = row.slot, ench = ench, plan = true }
	end
	return c
end

-- Rechenweg eines Teils fuer den Tooltip: Zeilen { links, rechts | nil, r, g, b }; leer, wenn Polestar vergleicht.
-- q = { link, slot, ench = Text der getragenen Verzauberung, plan = mit ihr gerechnet, worn = das getragene Teil selbst }
function Find.ausrCalc(q)
	local A, V = Find.A, Find.V
	local state = V and q and V.State()
	local x = state and V.Explain(state, q.link, q.slot, q.plan)
	if not x then return {} end
	local out = { { "Rechnung (" .. Find.S.what(state.c.spec, state.c.mode) .. ")", "Punkte", 1, 0.82, 0 } }
	local function add(left, right, r, g, b) out[#out + 1] = { left, right, r or 0.75, g or 0.75, b or 0.75 } end
	local function diff(left, pct)
		if pct >= A.NEAR then add(left, A.pct(pct), 0.3, 1, 0.3)
		elseif pct <= -A.NEAR then add(left, A.pct(pct), 1, 0.5, 0.4)
		else add(left, A.pct(pct), 1, 1, 1) end
	end
	for i = 1, math.min(#x.parts, 8) do add(A.stat(x.parts[i].key, x.parts[i].value), A.points(x.parts[i].points, true)) end
	if #x.parts == 0 then add("Keine Werte, die sich in Punkte fassen lassen (nur ein Effekt)")
	else add("Zusammen", A.points(x.sum, true), 1, 1, 1) end
	local text = q.ench and " (" .. q.ench .. ")" or ""
	if x.borrowed then add("Mit deiner Verzauberung" .. text .. " gerechnet")
	elseif x.ench and x.ench.counts then add("Verzauberung" .. (q.worn and text or "") .. " ist eingerechnet") end
	local wornEnch = state.info[q.slot] and state.info[q.slot].ench
	if wornEnch and not wornEnch.counts then add("Deine Verzauberung" .. text .. " hat keinen festen Wert und zählt nicht mit") end
	if q.worn then return out end
	local now = V.Compare(state, q.link, false, Find.AUSR_AHEAD, q.slot)
	local plan = V.Compare(state, q.link, true, Find.AUSR_AHEAD, q.slot)
	if not (now and plan) or now.equipped then return out end
	local r = q.plan and plan or now
	if r.new - x.sum > 0.05 then add("Dazu das beste Gegenstück aus den Taschen", A.points(r.new - x.sum, true)) end
	if r.empty then return out end
	add("Getragen", A.points(r.old, true), 1, 1, 1)
	if r.effect then
		add("Ein Effekt (Benutzen, Chance) lässt sich nicht in Punkte fassen")
	elseif now.pct then
		if plan.pct - now.pct >= 0.5 then
			diff("So wie es ist", now.pct)
			diff("Verzaubert wie dein Teil", plan.pct)
		else
			diff("Gegen dein Teil", now.pct)
		end
		local second = V.Second(state, q.link, q.plan, q.slot)
		if second then diff(Find.S.what(state.second.spec, state.second.mode), second) end
	end
	return out
end

function Find.ausrRowClick(row)
	local r = row and row.reward
	if not (r and r.kind == "quest" and r.quest) then return end
	local ns = Find.ready()
	if not ns then return end
	local gid, err = Find.open(ns, "quest", r.quest)
	if not gid then Find.fail(err, "Quest-Führung") end
end

-- Tooltip einer Zelle: das Teil; bei der Vorschlagszelle danach alle Vorschlaege des Platzes mit Gewinn und Fundort; darunter
-- der Rechenweg.
function Find.ausrHover(self)
	local A = Find.A
	local alts = self.alts
	if not self.link and not (alts and #alts > 0) and not self.missTips then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local shown = self.link and pcall(GameTooltip.SetHyperlink, GameTooltip, self.link)
	if not shown then GameTooltip:ClearLines() end
	if alts and #alts > 0 then
		if shown then GameTooltip:AddLine(" ") end
		GameTooltip:AddLine("Vorschläge für " .. tostring(self.label), 1, 0.82, 0)
		for _, a in ipairs(alts) do
			local note = A.clash(a.pct, a.second)
			GameTooltip:AddDoubleLine(Find.itemText(a.item), A.gain(a) .. (note and ", " .. note or ""), 1, 1, 1, 0.3, 1, 0.3)
			GameTooltip:AddLine(A.sourceLine(a), 1, 1, 1)
		end
	end
	if self.missTips and #self.missTips > 0 then
		if shown then GameTooltip:AddLine(" ") end
		GameTooltip:AddLine("Leicht zu machen:", 1, 0.82, 0)
		for _, t in ipairs(self.missTips) do GameTooltip:AddLine(t, 1, 1, 1) end
	end
	local okC, calc = pcall(Find.ausrCalc, self.calc)
	if okC and #calc > 0 then
		GameTooltip:AddLine(" ")
		for _, l in ipairs(calc) do
			if l[2] then GameTooltip:AddDoubleLine(l[1], l[2], l[3], l[4], l[5], l[3], l[4], l[5])
			else GameTooltip:AddLine(l[1], l[3], l[4], l[5]) end
		end
	end
	GameTooltip:Show()
end

Find.AUSR_X = { 6, 82, 364, 570, 966 } -- linke Kante der fuenf Spalten; "Handgelenke" braucht 70
Find.AUSR_W = { 74, 278, 200, 390, 120 }
Find.AUSR_ROW = 34

function Find.ausrBuild()
	if Find.ausrWin then return Find.ausrWin end
	local RH = Find.AUSR_ROW
	local f = CreateFrame("Frame", "SarevocSoftGuiderAusruestung", UIParent, "BasicFrameTemplateWithInset")
	f:SetSize(1120, 60 + #Find.A.SLOTS * RH + 62)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	tinsert(UISpecialFrames, "SarevocSoftGuiderAusruestung") -- Esc schliesst
	local title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	title:SetPoint("TOP", 0, -5)
	title:SetText("Ausrüstung")
	f.info = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	f.info:SetPoint("TOPLEFT", 14, -27)
	f.info:SetWidth(1090)
	f.info:SetJustifyH("LEFT")
	f.ench = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall") -- Zusammenfassung der Verzauberungen, rechts neben f.info
	f.ench:SetPoint("TOPLEFT", 14, -27)
	f.ench:SetJustifyH("LEFT")
	if f.ench.SetWordWrap then f.ench:SetWordWrap(false) end
	f.ench:Hide()
	local heads = { "Platz", "Getragen und Verzauberung", "Im Besitz", "Vorschlag und Fundort", "Gewinn" }
	for i, h in ipairs(heads) do
		local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		fs:SetPoint("TOPLEFT", 14 + Find.AUSR_X[i], -44)
		fs:SetWidth(Find.AUSR_W[i])
		fs:SetJustifyH(i == 5 and "RIGHT" or "LEFT")
		fs:SetText(h)
	end
	f.rows = {}
	for i = 1, #Find.A.SLOTS do
		local r = CreateFrame("Button", nil, f)
		r:SetSize(1092, RH)
		r:SetPoint("TOPLEFT", 14, -60 - (i - 1) * RH)
		r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
		r:SetScript("OnClick", function(self) Find.ausrRowClick(self.data) end)
		r.slotText = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		r.slotText:SetPoint("LEFT", Find.AUSR_X[1], 0)
		r.slotText:SetWidth(Find.AUSR_W[1])
		r.slotText:SetJustifyH("LEFT")
		r.gain = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		r.gain:SetPoint("LEFT", Find.AUSR_X[5], 0)
		r.gain:SetWidth(Find.AUSR_W[5])
		r.gain:SetJustifyH("RIGHT")
		r.cell = {}
		for k = 1, 3 do
			local c = CreateFrame("Button", nil, r)
			c:SetSize(Find.AUSR_W[k + 1], RH)
			c:SetPoint("LEFT", Find.AUSR_X[k + 1], 0)
			c.t1 = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			c.t1:SetPoint("TOPLEFT", 0, -3)
			c.t1:SetWidth(Find.AUSR_W[k + 1])
			c.t1:SetJustifyH("LEFT")
			c.t2 = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			c.t2:SetPoint("TOPLEFT", 0, -17)
			c.t2:SetWidth(Find.AUSR_W[k + 1])
			c.t2:SetJustifyH("LEFT")
			if c.t1.SetWordWrap then c.t1:SetWordWrap(false); c.t2:SetWordWrap(false) end
			if k == 1 then
				c.lab = c:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
				c.lab:SetPoint("TOPLEFT", 0, -17)
				c.labBold = c:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
				c.labBold:SetPoint("TOPLEFT", c.lab, "TOPLEFT", 1, 0)
				for _, fs in ipairs({ c.lab, c.labBold }) do
					fs:SetText("Verzaubert:")
					fs:SetTextColor(1, 0.82, 0)
				end
				c.val = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
				c.val:SetPoint("TOPLEFT", c.lab, "TOPRIGHT", 4, 0)
				c.val:SetPoint("TOPRIGHT", c, "TOPRIGHT", 0, -17)
				c.val:SetJustifyH("LEFT")
				if c.val.SetWordWrap then c.val:SetWordWrap(false) end
				c.lab:Hide(); c.labBold:Hide(); c.val:Hide()
				c.missIcon = c:CreateTexture(nil, "OVERLAY")
				c.missIcon:SetSize(14, 14)
				c.missIcon:SetPoint("TOPLEFT", 0, -16)
				c.miss = c:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
				c.miss:SetPoint("TOPLEFT", 18, -17)
				c.missBold = c:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
				c.missBold:SetPoint("TOPLEFT", c.miss, "TOPLEFT", 1, 0)
				for _, fs in ipairs({ c.miss, c.missBold }) do
					fs:SetWidth(Find.AUSR_W[k + 1] - 20)
					fs:SetJustifyH("LEFT")
					fs:SetTextColor(1, 0.125, 0.125) -- rot wie "nicht verzaubert", Jus Wunsch
					if fs.SetWordWrap then fs:SetWordWrap(false) end
					fs:Hide()
				end
				c.missIcon:Hide()
			end
			c:SetScript("OnEnter", Find.ausrHover)
			c:SetScript("OnLeave", GameTooltip_Hide)
			c:SetScript("OnClick", function(self) Find.ausrRowClick(self:GetParent().data) end)
			r.cell[k] = c
		end
		f.rows[i] = r
	end
	f.status = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.status:SetPoint("BOTTOMLEFT", 14, 28)
	f.status:SetWidth(900) -- rechts daneben steht der Knopf aus Skillung.lua
	f.status:SetJustifyH("LEFT")
	f.bank = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.bank:SetPoint("BOTTOMLEFT", 14, 12)
	f.bank:SetWidth(900)
	f.bank:SetJustifyH("LEFT")
	if Find.V then Find.S.attach(f, function() Find.V.Changed(); Find.ausrFill() end) end
	f:SetScript("OnShow", function()
		local st = Find.ausr
		if not st.rows or GetTime() - st.stamp > Find.AUSR_WAIT then Find.ausrRequest(0) end
	end)
	f:Hide()
	Find.ausrWin = f
	return f
end

-- Laedt das Spiel noch Teile, die im offenen Fenster stehen (wait), fuellt es sich jede halbe Sekunde neu, bis alle da sind.
-- Nach 20 Versuchen in Folge bleibt es, wie es ist: Dann kennt das Spiel den Gegenstand nicht.
function Find.ausrAwait(wait)
	local st = Find.ausr
	if not wait then st.tries = nil; return end
	if st.loadTimer or (st.tries or 0) >= 20 then return end
	st.tries, st.loadTimer = (st.tries or 0) + 1, true
	C_Timer.After(0.5, function()
		st.loadTimer = nil
		pcall(Find.ausrFill)
	end)
end

-- Tabelle fuellen: mit dem letzten Ergebnis, bis es eins gibt nur mit den getragenen Teilen. Die Spalte "Getragen" kommt
-- bei jedem Fuellen frisch aus dem Spiel, damit eine neue Verzauberung sofort erscheint.
function Find.ausrFill()
	local f = Find.ausrWin
	if not (f and f:IsShown()) then return end
	if Find.ausrTurn() then return end -- fuellt selbst
	local st = Find.ausr
	local eq = Find.ausrEquipped()
	local bagKits = Find.ausrBagKits()
	local rows = st.rows or Find.A.merge(eq, {}, {})
	local level = UnitLevel("player") or 1
	local okC, class = pcall(UnitClass, "player")
	local state = Find.V and Find.V.State() or nil
	local line, skill = nil, nil
	if state then line, skill = Find.A.line(state.c.spec, state.guessed), Find.A.skill(state.group, state.groups) end
	f.info:SetText("Stufe " .. level .. " - " .. tostring(okC and class or "?")
		.. (line and " (|cffffffff" .. line .. (skill and ", " .. skill or "") .. "|r)" or "") .. " - Vorschläge bis Stufe "
		.. (level + Find.AUSR_AHEAD) .. " - Beute ab " .. Find.A.MIN_CHANCE .. " % Chance")
	local counted, wait = {}, false
	for i, r in ipairs(f.rows) do
		local d = rows[i]
		r.data = d
		if d then
			d.equipped = eq[d.slot]
			local c = Find.ausrCells(d, level, bagKits)
			wait = wait or c.wait
			if c.eqEnch then counted[#counted + 1] = { label = d.label, state = "done" }
			elseif c.enchOpen then counted[#counted + 1] = { label = d.label, state = "open" } end
			r.slotText:SetText(d.label)
			local t1, t2 = { c.eq1, c.ow1, c.rw1 }, { c.eq2, c.ow2, c.rw2 }
			local links, calcs = { c.eqLink, c.owLink, c.rwLink }, { c.eqCalc, c.owCalc, c.rwCalc }
			for k = 1, 3 do
				local cell = r.cell[k]
				cell.t1:SetText(t1[k])
				cell.t2:SetText(t2[k])
				if cell.lab then Find.ausrEnchShow(cell, c.eqEnch, c.eqLabel, c.eqMiss) end
				cell.link, cell.calc = links[k], calcs[k]
				cell.alts = k == 3 and d.alts or nil
				cell.label = d.label
			end
			r.gain:SetText(c.gain)
			r:Show()
		else
			r:Hide()
		end
	end
	Find.ausrAwait(wait)
	if state then Find.S.show(f, state.c) end
	local sum = Find.A.enchSummary(counted)
	if sum then
		local okW, w = pcall(f.info.GetStringWidth, f.info)
		local x = 14 + (okW and tonumber(w) or 0) + 24
		f.ench:ClearAllPoints()
		f.ench:SetPoint("TOPLEFT", x, -27)
		f.ench:SetWidth(math.max(50, 1104 - x))
		f.ench:SetText(sum)
		f.ench:Show()
	else
		f.ench:SetText("")
		f.ench:Hide()
	end
	local msg
	if st.running or (not st.rows and st.dirty) then
		msg = "Rechnet " .. (InCombatLockdown() and "nach dem Kampf" or "im Hintergrund") .. (line and " für " .. line or "") .. " ..."
	elseif st.noGear then msg = "Polestars Ausrüstungsdaten fehlen - Besitz und Belohnungen lassen sich nicht vergleichen."
	elseif st.pending then msg = PENDING_HINT:gsub("^%s*%((.*)%)$", "%1")
	elseif state then msg = "|cff9a9a9a" .. Find.S.status(state) .. "|r" end
	f.status:SetText(msg or "")
	local seen = st.rows == nil or st.bankSeen
	f.bank:SetText(seen and "" or "Bank noch nicht gesehen - einmal die Bank öffnen.")
end

function Find.ausrOpen()
	local f = Find.ausrBuild()
	if f:IsShown() then f:Hide(); return end
	Find.ausr.tries = nil
	f:Show()
	Find.ausrFill()
end

-- Die Figur im grossen Knopf (48x56): Teile von DurabilityFrame nachgebaut (nur gelesen). Rueckgabe true, wenn gezeichnet.
function Find.dollDraw(btn)
	local A, st = Find.A, Find.ausr
	if not A then return false end
	local d = st.doll
	if not (d and d.ok) then
		local ok, r = pcall(A.readDoll)
		d = ok and r or nil
		st.doll = d
	end
	btn.dollTex = btn.dollTex or {}
	local list = d and d.ok and A.scale(d, 48, 56) or nil
	if list then
		for i, e in ipairs(list) do
			local t = btn.dollTex[i]
			if not t then
				t = btn:CreateTexture(nil, "OVERLAY")
				btn.dollTex[i] = t
			end
			local p = e.part
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", btn, "TOPLEFT", e.x, -e.y)
			t:SetSize(e.w, e.h)
			pcall(function()
				if p.atlas then
					t:SetAtlas(p.atlas, false)
				else
					t:SetTexture(p.tex)
					if p.coord then t:SetTexCoord(unpack(p.coord)) else t:SetTexCoord(0, 1, 0, 1) end
				end
			end)
			t:SetSize(e.w, e.h)
			if t.SetDesaturated then t:SetDesaturated(true) end
			local c = A.partLit(p, st.lit) and A.LIT or A.PLAIN
			t:SetVertexColor(c[1], c[2], c[3])
			t:Show()
		end
		for i = #list + 1, #btn.dollTex do btn.dollTex[i]:Hide() end
	else
		for _, t in ipairs(btn.dollTex) do t:Hide() end
	end
	return list ~= nil
end

-- Zusatzzeile im Tooltip des Knopfs.
function Find.ausrTip()
	local st = Find.ausr
	if not st.rows then return "Die Suche nach Upgrades läuft noch.", 0.7, 0.7, 0.7 end
	if #st.labels == 0 then return "Kein Upgrade gefunden", 0.7, 0.7, 0.7 end
	return "Upgrade gefunden: " .. table.concat(st.labels, ", "), Find.A.GREEN[1], Find.A.GREEN[2], Find.A.GREEN[3]
end

---------------------------------------------------------------------------
-- Gruppe: zu einem Gruppenmitglied reisen
---------------------------------------------------------------------------

function Find.members()
	local out = {}
	local raid = IsInRaid()
	for i = 1, raid and 40 or 4 do
		local u = (raid and "raid" or "party") .. i
		if UnitExists(u) and not UnitIsUnit(u, "player") and UnitIsConnected(u) then out[#out + 1] = u end
	end
	return out
end

-- Planer "sgfind" mit "party": ein Schritt zu der Stelle, an der das Mitglied beim Klick war.
function Find.partyGuide()
	local d = SarevocSoftGuiderCharDB
	local p = type(d) == "table" and type(d.find) == "table" and d.find.party
	if type(p) ~= "table" or not (p.map and p.x and p.y) then return nil, "noguide" end
	return { title = "Gruppe: " .. tostring(p.name), steps = { { title = "Zu " .. tostring(p.name),
		note = tostring(p.name) .. " war beim Klick hier.",
		goals = { { t = "goto", text = tostring(p.name), map = p.map, x = p.x, y = p.y } } } } }
end

function Find.partyGo(unit)
	local ns = Find.ready()
	if not ns then return end
	local K = ns.Compat
	local name = UnitName(unit) or "?"
	local okM, map, x, y = pcall(K.GetUnitMapPosition, unit)
	if not okM then map = nil end
	local okA, mine = pcall(K.GetUnitZone, "player")
	local okB, theirs = pcall(K.GetUnitZone, unit)
	if not okA then mine = nil end
	if not okB then theirs = nil end
	local P = ns.Party
	if map and P and P.PointAt and mine and theirs == mine then
		local ok, res = pcall(P.PointAt, unit)
		if ok and res then
			say("important", "Pfeil folgt " .. name .. ".")
			return
		end
	end
	if map and x and y then
		if type(SarevocSoftGuiderCharDB) ~= "table" then SarevocSoftGuiderCharDB = {} end
		local d = SarevocSoftGuiderCharDB
		if type(d.find) ~= "table" then d.find = {} end
		d.find.party = { name = name, map = map, x = x, y = y }
		local gid, err = Find.open(ns, "sgfind", "party", nil, true)
		if gid then
			say("important", name .. " ist in " .. zoneName(map) .. ": Polestar führt zu der Stelle, an der " .. name .. " beim Klick war.")
		else
			Find.fail(err, "Gruppen-Führung")
		end
		return
	end
	say("important", name .. " ist in " .. (theirs and zoneName(theirs) or "unbekannt") .. " - dorthin kann ich nicht führen.")
end

-- Die Liste unter dem Knopf, wenn es mehrere Mitglieder gibt.
function Find.partyList(owner)
	local f = Find.plist
	if not f then
		f = CreateFrame("Frame", "SarevocSoftGuiderPartyList", UIParent)
		f:SetFrameStrata("DIALOG")
		f:SetClampedToScreen(true)
		f:EnableMouse(true)
		local bg = f:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetColorTexture(0, 0, 0, 0.85)
		f.rows = {}
		Find.plist = f
		if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "SarevocSoftGuiderPartyList") end
	end
	local ns = Polestar
	local K = ns and ns.Compat
	local units = Find.members()
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", owner or UIParent, "BOTTOMLEFT", 0, -2)
	f:SetSize(230, 8 + #units * 20)
	for i, u in ipairs(units) do
		local row = f.rows[i]
		if not row then
			row = CreateFrame("Button", nil, f)
			row:SetHeight(20)
			row:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 20)
			row:SetPoint("TOPRIGHT", -4, -4 - (i - 1) * 20)
			row:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
			row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
			row.text:SetPoint("LEFT", 4, 0)
			row.text:SetPoint("RIGHT", -4, 0)
			row.text:SetJustifyH("LEFT")
			row:SetScript("OnClick", function(self)
				f:Hide()
				if self.unit then
					local ok, err = pcall(Find.partyGo, self.unit)
					if not ok then say("error", "Gruppe ging nicht: " .. tostring(err)) end
				end
			end)
			f.rows[i] = row
		end
		row.unit = u
		local _, cls = UnitClass(u)
		local c = cls and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
		local hex = c and string.format("|cff%02x%02x%02x", math.floor(c.r * 255), math.floor(c.g * 255), math.floor(c.b * 255)) or "|cffffffff"
		local okZ, zone = pcall(K.GetUnitZone, u)
		row.text:SetText(hex .. tostring(UnitName(u)) .. "|r  " .. ((okZ and zone) and zoneName(zone) or "unbekannt"))
		row:Show()
	end
	for i = #units + 1, #f.rows do f.rows[i]:Hide() end
	f:Show()
end

-- Knopf "Zum Gruppenmitglied im Ziel" (ganz hinten): das angewaehlte Gruppenmitglied, sonst wie der Knopf "Gruppe".
function Find.partyTarget(owner)
	if UnitExists("target") and not UnitIsUnit("target", "player") then
		for _, u in ipairs(Find.members()) do
			if UnitIsUnit(u, "target") then
				if Find.plist and Find.plist:IsShown() then Find.plist:Hide() end
				Find.partyGo(u)
				return
			end
		end
	end
	Find.party(owner)
end

-- Knopf "Gruppe": ein Mitglied geht gleich, mehrere zeigen die Liste (zweiter Klick schliesst sie).
function Find.party(owner)
	if Find.plist and Find.plist:IsShown() then
		Find.plist:Hide()
		return
	end
	local units = Find.members()
	if #units == 0 then
		say("important", "Kein Gruppenmitglied in Reichweite (nicht verbunden oder keine Gruppe).")
	elseif #units == 1 then
		Find.partyGo(units[1])
	else
		Find.partyList(owner or _G.SarevocSoftGuiderSearch)
	end
end

---------------------------------------------------------------------------
-- Flugmeister-Menue: oben der naechste Flugmeister im Gebiet, darunter alle Flugpunkte, die dem Charakter noch fehlen
-- (nach Reisezeit), mit Wechsel des Kontinents. Die reinen Helfer stehen zwischen den Marken (Test: tmp/ssg-flug-test.py).
---------------------------------------------------------------------------

-- FLUGLISTE BEGIN
Find.CONT = { [0] = "Östliche Königreiche", [1] = "Kalimdor", [530] = "Scherbenwelt", [571] = "Nordend" }

-- Reisezeit als Text: nil leer, "pending" drei Punkte, sonst "unter 1 min" oder "ca. N min".
function Find.flyTime(secs)
	if secs == nil then return "" end
	if secs == "pending" then return "..." end
	if type(secs) ~= "number" then return "" end
	if secs < 60 then return "unter 1 min" end
	return "ca. " .. math.floor(secs / 60 + 0.5) .. " min"
end

-- Sortiert list (Eintraege mit c, wx, wy, secs, name) an Ort und Stelle: bekannte Zeit zuerst (aufsteigend), dann
-- Luftlinie zum Spieler (nur auf dessen Kontinent pc), dann Name.
function Find.flySort(list, pc, wx, wy)
	local keys = {}
	for _, e in ipairs(list) do
		local d = math.huge
		if e.c == pc and wx and wy and e.wx and e.wy then
			local dx, dy = e.wx - wx, e.wy - wy
			d = math.sqrt(dx * dx + dy * dy)
		end
		keys[e] = d
	end
	table.sort(list, function(a, b)
		local sa, sb = a.secs, b.secs
		if (sa ~= nil) ~= (sb ~= nil) then return sa ~= nil end
		if sa and sb and sa ~= sb then return sa < sb end
		local da, db = keys[a], keys[b]
		if da ~= db then return da < db end
		return tostring(a.name) < tostring(b.name)
	end)
	return list
end

-- Index der Zeile in rows (Gebietsquellen), die zu entry gehoert: erst Flugzeile mit gleichem Namen, dann gleiche Karte
-- und fast gleiche Stelle. Nur fuehrbare Flugzeilen.
function Find.flyIndex(rows, entry)
	if type(rows) ~= "table" or type(entry) ~= "table" then return nil end
	for i, r in ipairs(rows) do
		if r.type == "flight" and r.guideable and r.label == entry.name then return i end
	end
	local ex, ey = entry.x, entry.y
	if not ex and entry.node then ex, ey = entry.node.x, entry.node.y end
	if ex and ey then
		for i, r in ipairs(rows) do
			if r.type == "flight" and r.guideable and r.map == entry.map and r.x and r.y
				and math.abs(r.x - ex) + math.abs(r.y - ey) < 0.01 then
				return i
			end
		end
	end
	return nil
end

-- Der naechste Kontinent nach c in der sortierten Liste conts (springt vom letzten zum ersten); nil unter zwei.
function Find.flyNextCont(conts, c)
	if type(conts) ~= "table" or #conts < 2 then return nil end
	for i, v in ipairs(conts) do
		if v == c then return conts[i % #conts + 1] end
	end
	return conts[1]
end
-- FLUGLISTE END

function Find.flyContName(c)
	return Find.CONT[c] or ("Kontinent " .. tostring(c))
end

-- Kontinente, die in Polestars Reisedaten vorkommen, sortiert.
function Find.flyConts(ns)
	local conts, seen = {}, {}
	local ok, data = pcall(ns.Nav.GetTravelData)
	if ok and type(data) == "table" and type(data.taxi) == "table" then
		for _, n in pairs(data.taxi) do
			local c = type(n) == "table" and n.c
			if c ~= nil and not seen[c] then seen[c] = true; conts[#conts + 1] = c end
		end
	end
	table.sort(conts)
	return conts
end

-- Zeichnet Kopf, Zeilen, Statustext und Kontinentknopf neu und passt die Hoehe an.
function Find.flightRefresh(f)
	local list, status = f.list or {}, f.status
	local N = 10
	f.head:SetText(f.cont ~= nil and ("Noch nicht entdeckt - " .. Find.flyContName(f.cont) .. " (nächste zuerst)") or "Noch nicht entdeckt")
	local n = status and 0 or math.min(#list, N)
	local maxOff = math.max(0, #list - N)
	if (f.offset or 0) > maxOff then f.offset = maxOff end
	if (f.offset or 0) < 0 then f.offset = 0 end
	for i = 1, N do
		local row = f.rows[i]
		local e = (not status) and list[(f.offset or 0) + i] or nil
		if e then
			row.entry = e
			row.name:SetText(tostring(e.name))
			row.zone:SetText(tostring(e.zone or ""))
			row.time:SetText(Find.flyTime(e.secsDone and e.secs or "pending"))
			if e.secsDone and e.secs == nil then row.time:SetText("") end
			row:Show()
		else
			row.entry = nil
			row:Hide()
		end
	end
	local body = status and 54 or (n * 20)
	if status then f.status_fs:SetText(status); f.status_fs:Show() else f.status_fs:Hide() end
	local more = (not status) and #list > N
	if more then f.more:SetText("Mausrad: " .. (#list - N) .. " weitere"); f.more:Show() else f.more:Hide() end
	local h = 54 + body + (more and 16 or 0) + 8
	local nxt = Find.flyNextCont(f.conts or {}, f.cont)
	if nxt then
		f.contBtn.fs:SetText("Anderer Kontinent: " .. Find.flyContName(nxt))
		f.contBtn:Show()
		h = h + 26
	else
		f.contBtn:Hide()
	end
	f:SetHeight(h)
end

-- Baut die Liste fuer f.cont neu (neue Tabelle) und rechnet die Reisezeiten nacheinander im Hintergrund.
function Find.flightBuild(f)
	f.gen = (f.gen or 0) + 1
	local gen = f.gen
	f.list, f.status, f.offset = {}, nil, 0
	local ns = Find.ready()
	local nav = ns and ns.Nav
	if not (nav and nav.UnknownTaxiOn) then
		f.status = "Polestars Reisedaten fehlen."
		Find.flightRefresh(f)
		return
	end
	local out = {}
	pcall(nav.UnknownTaxiOn, f.cont, out)
	local list = {}
	for _, node in ipairs(out) do
		local name = node.name
		if type(nav.travel) == "table" and nav.travel.TaxiName then
			local okN, short = pcall(nav.travel.TaxiName, node, true)
			if okN and short then name = short end
		end
		list[#list + 1] = { node = node, name = name or "?", map = node.map, zone = node.map and zoneName(node.map) or "",
			c = node.c, wx = node.wx, wy = node.wy, x = node.x, y = node.y }
	end
	if #list == 0 then
		local okS, seenT = pcall(nav.GetTaxiSeen)
		local seen = okS and type(seenT) == "table" and seenT[f.cont]
		local cn = Find.flyContName(f.cont)
		if seen then
			f.status = "Auf " .. cn .. " kennst du alle Flugpunkte."
		else
			f.status = "Öffne auf " .. cn .. " einmal die Flugkarte bei einem Flugmeister - erst dann weiß Polestar, welche Flugpunkte dir fehlen."
		end
		Find.flightRefresh(f)
		return
	end
	local okP, pc, pwx, pwy = pcall(ns.Compat.GetPlayerWorldPosition)
	if not okP then pc, pwx, pwy = nil, nil, nil end
	Find.flySort(list, pc, pwx, pwy)
	f.list = list
	Find.flightRefresh(f)
	local i = 0
	local function step()
		if f.gen ~= gen or not f:IsShown() then return end
		i = i + 1
		local e = list[i]
		if not e then
			Find.flySort(list, pc, pwx, pwy)
			Find.flightRefresh(f)
			return
		end
		local okT, secs = pcall(ns.TravelCost, nil, { map = e.node.map, x = e.node.x, y = e.node.y, f = e.node.f }, true)
		e.secs = (okT and type(secs) == "number") and secs or nil
		e.secsDone = true
		Find.flightRefresh(f)
		C_Timer.After(0.05, step)
	end
	C_Timer.After(0.05, step)
end

-- Klick auf eine Zeile: Menue zu, Gebietsquellen holen, Flugpunkt finden und fuehren.
function Find.flightGo(entry)
	local ns = Find.ready()
	if not ns then return end
	local okR, rows = pcall(ns.Lookup.Sources, "zone", entry.map)
	local idx = okR and Find.flyIndex(rows, entry) or nil
	if not idx then
		say("important", "Zu " .. tostring(entry.name) .. " gibt es keine Führung.")
	else
		local gid, err = Find.open(ns, "zone", entry.map, idx, nil, Find.rowLock(rows[idx], entry.name))
		if gid then
			say("important", "Neuer Flugpunkt " .. tostring(entry.name) .. " (" .. tostring(entry.zone) .. "): Polestar führt dich hin.")
		else
			Find.fail(err, "Flugpunkt-Suche")
		end
	end
	pcall(Hand.afterButton)
end

-- Knopf Flugmeister: Menue unter dem Knopf. Zweiter Klick auf den Knopf, Esc oder eine Wahl schliesst es.
function Find.flightMenu(owner)
	Find.lockClear("menu")
	local f = Find.flightMenuFrame
	if f and f:IsShown() and f.owner == owner then f:Hide(); return end
	local function guard(fn)
		return function(...)
			local ok, err = pcall(fn, ...)
			if not ok then say("error", "Flugmeister ging nicht: " .. tostring(err)) end
		end
	end
	if not f then
		f = CreateFrame("Frame", "SarevocSoftGuiderFlightMenu", UIParent, "BackdropTemplate")
		f:SetSize(330, 120)
		f:SetFrameStrata("DIALOG")
		f:SetClampedToScreen(true)
		f:EnableMouse(true)
		f:EnableMouseWheel(true)
		if f.SetBackdrop then
			f:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
				edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
			f:SetBackdropColor(0, 0, 0, 0.9)
		end
		tinsert(UISpecialFrames, "SarevocSoftGuiderFlightMenu") -- Esc schliesst
		f.near = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
		f.near:SetSize(314, 22)
		f.near:SetPoint("TOP", 0, -8)
		f.near:SetText("Nächster Flugmeister hier")
		f.near:SetScript("OnClick", guard(function()
			f:Hide()
			Find.service("flight")
			pcall(Hand.afterButton)
		end))
		f.head = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		f.head:SetPoint("TOPLEFT", 10, -38)
		f.head:SetWidth(310)
		f.head:SetJustifyH("LEFT")
		if f.head.SetWordWrap then f.head:SetWordWrap(false) end
		f.rows = {}
		for i = 1, 10 do
			local row = CreateFrame("Button", nil, f)
			row:SetHeight(20)
			row:SetPoint("TOPLEFT", 8, -54 - (i - 1) * 20)
			row:SetPoint("TOPRIGHT", -8, -54 - (i - 1) * 20)
			row:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
			row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
			row.name:SetPoint("LEFT", 4, 0)
			row.name:SetWidth(122)
			row.name:SetJustifyH("LEFT")
			if row.name.SetWordWrap then row.name:SetWordWrap(false) end
			row.zone = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
			row.zone:SetPoint("LEFT", 130, 0)
			row.zone:SetWidth(116)
			row.zone:SetJustifyH("LEFT")
			if row.zone.SetWordWrap then row.zone:SetWordWrap(false) end
			row.time = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
			row.time:SetPoint("RIGHT", -4, 0)
			row.time:SetWidth(60)
			row.time:SetJustifyH("RIGHT")
			row.time:SetTextColor(0.55, 1, 0.55)
			row:SetScript("OnClick", guard(function(self)
				local e = self.entry
				if not e then return end
				f:Hide()
				Find.flightGo(e)
			end))
			-- Mausrad auch ueber einer Zeile: an das Menue weitergeben.
			row:EnableMouseWheel(true)
			row:SetScript("OnMouseWheel", function(_, delta)
				local fn = f:GetScript("OnMouseWheel")
				if fn then fn(f, delta) end
			end)
			f.rows[i] = row
		end
		f.status_fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		f.status_fs:SetPoint("TOPLEFT", 10, -56)
		f.status_fs:SetWidth(310)
		f.status_fs:SetJustifyH("LEFT")
		f.status_fs:SetJustifyV("TOP")
		f.more = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		f.more:SetPoint("BOTTOM", 0, 34)
		f.contBtn = CreateFrame("Button", nil, f)
		f.contBtn:SetSize(314, 20)
		f.contBtn:SetPoint("BOTTOM", 0, 8)
		f.contBtn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
		f.contBtn.fs = f.contBtn:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
		f.contBtn.fs:SetAllPoints()
		f.contBtn.fs:SetTextColor(0.5, 0.8, 1)
		f.contBtn:SetScript("OnClick", guard(function()
			local nxt = Find.flyNextCont(f.conts or {}, f.cont)
			if nxt then
				f.cont = nxt
				Find.flightBuild(f)
			end
		end))
		f:SetScript("OnMouseWheel", function(self, delta)
			if self.status then return end
			self.offset = (self.offset or 0) - delta
			Find.flightRefresh(self)
		end)
		f:SetScript("OnHide", function(self) self.gen = (self.gen or 0) + 1 end)
		Find.flightMenuFrame = f
	end
	f.owner = owner
	f:ClearAllPoints()
	if owner then f:SetPoint("TOP", owner, "BOTTOM", 0, -2) else f:SetPoint("CENTER") end
	local ns = Find.ready()
	f.conts = {}
	f.cont = nil
	if ns and ns.Nav and ns.Nav.GetTravelData then
		f.conts = Find.flyConts(ns)
		if ns.Compat and ns.Compat.GetPlayerWorldPosition then
			local okP, pc = pcall(ns.Compat.GetPlayerWorldPosition)
			if okP then f.cont = pc end
		end
		local has = false
		for _, v in ipairs(f.conts) do if v == f.cont then has = true end end
		if not has then f.cont = f.conts[1] end
	end
	f:Show()
	local ok, err = pcall(Find.flightBuild, f)
	if not ok then say("error", "Flugmeister ging nicht: " .. tostring(err)) end
end

---------------------------------------------------------------------------
-- Stoff-Menue (ab 1.9.0, zweistufig ab 1.10.0): Stufe 1 oben "Stoff-Mobs hier im Gebiet" (wie bisher Find.cloth), darunter
-- "Deine Berufe" mit einer Zeile je gelerntem Beruf. Ein Klick auf einen Beruf oeffnet rechts Stufe 2: "Naechsten Rang
-- lernen" (der Lehrer, der den naechsten Rang nach Fertigkeit lehrt, auch in einem Dungeon - dann bis zum Eingang),
-- "Lehrer fuer Rezepte", der Verkaeufer fuer den Bedarf, Handwerkswaren und darunter die Materialsuchen (Leder, Kraeuter,
-- Erz, Fischschwaerme, Stoff). Ziele nach Reisezeit, nur Leute, mit denen die eigene Seite handelt. Die reinen Helfer stehen
-- zwischen den Marken (Test: tmp/ssg-berufe-test.py). Der Bedarfsverkaeufer wird ueber den englischen Untertitel (subName)
-- des Codex gefunden; die Tabelle unten stammt aus einer Zaehlung ueber Polestar_Codex\Npcs1-3.lua (Rolle vendor).
---------------------------------------------------------------------------

-- BERUFE BEGIN
-- Feste Reihenfolge der Berufe: Skill-Linie, deutscher Name, Schluessel des Bedarfs (nil: keiner), Text des Bedarfs.
Find.CRAFT_LINES = {
	{ line = 197, name = "Schneiderei", need = "tailoring", needText = "Schneiderbedarf" },
	{ line = 165, name = "Lederverarbeitung", need = "leather", needText = "Lederbedarf" },
	{ line = 171, name = "Alchemie", need = "alchemy", needText = "Alchemiebedarf" },
	{ line = 164, name = "Schmiedekunst", need = "smith", needText = "Schmiedebedarf" },
	{ line = 202, name = "Ingenieurskunst", need = "engineer", needText = "Ingenieursbedarf" },
	{ line = 333, name = "Verzauberkunst", need = "enchant", needText = "Verzauberbedarf" },
	{ line = 182, name = "Kräuterkunde", need = "herb", needText = "Kräuterbedarf" },
	{ line = 186, name = "Bergbau", need = "mining", needText = "Bergbaubedarf" },
	{ line = 393, name = "Kürschnerei" },
	{ line = 185, name = "Kochen", need = "cooking", needText = "Kochbedarf" },
	{ line = 129, name = "Erste Hilfe" },
	{ line = 356, name = "Angeln", need = "fishing", needText = "Angelbedarf" },
}

-- Englische Untertitel (subName) der Verkaeufer je Bedarf. "trade" ist der Rueckfall fuer alle Berufe.
Find.CRAFT_SUPPLY = {
	tailoring = { "Tailoring Supplies", "Tailoring Supplies & Specialty Goods", "Specialist Tailoring Supplies",
		"Leatherworking & Tailoring Supplies" },
	leather = { "Leatherworking Supplies", "Specialist Leatherworking Supplies", "Leather Armor & Leatherworking Supplies",
		"Leatherworking & Tailoring Supplies" },
	alchemy = { "Alchemy Supplies", "Alchemy & Herbalism Supplies", "Herbalism & Alchemy Supplies" },
	smith = { "Blacksmithing Supplies", "Blacksmithing Supplier", "Mining and Smithing Supplies" },
	engineer = { "Engineering Supplies", "Engineering Supplier", "Engineering and Mining Supplies",
		"Engineering & General Goods Supplier", "Engineering Goods" },
	enchant = { "Enchanting Supplies" },
	herb = { "Herbalism Supplier", "Alchemy & Herbalism Supplies", "Herbalism & Alchemy Supplies" },
	mining = { "Mining Supplier", "Mining Supplies", "Mining and Smithing Supplies", "Engineering and Mining Supplies" },
	cooking = { "Cooking Supplier", "Cooking Supplies" },
	fishing = { "Fishing Supplies", "Fishing Supplier", "Bait and Tackle Supplier" },
	trade = { "Trade Supplies", "Trade Supplier", "Trade Goods", "General Trade Supplier", "General Trade Goods Vendor",
		"General Trade Goods Merchant", "Trade Goods Supplies", "General & Trade Supplies" },
}

-- Die Bedarfsschluessel, zu denen ein Untertitel gehoert (ohne Beachtung der Gross- und Kleinschreibung), sortiert.
function Find.craftSubKeys(sub)
	if type(sub) ~= "string" then return {} end
	local map = Find.CRAFT_SUB
	if not map then
		map = {}
		for key, names in pairs(Find.CRAFT_SUPPLY) do
			for _, n in ipairs(names) do
				local k = n:lower()
				local t = map[k]
				if not t then t = {}; map[k] = t end
				t[#t + 1] = key
			end
		end
		for _, t in pairs(map) do table.sort(t) end
		Find.CRAFT_SUB = map
	end
	local t = map[sub:lower()]
	local out = {}
	if t then for i, k in ipairs(t) do out[i] = k end end
	return out
end

-- Die Berufe des Charakters (rankFn(skillLine) > 0) in fester Reihenfolge.
function Find.craftProfs(rankFn)
	local out = {}
	for _, p in ipairs(Find.CRAFT_LINES) do
		local ok, r = pcall(rankFn, p.line)
		r = ok and tonumber(r) or 0
		if r > 0 then
			out[#out + 1] = { line = p.line, name = p.name, rank = r, need = p.need, needText = p.needText }
		end
	end
	return out
end

-- Erste Zeile der Quellen eines NPCs, die Polestar fuehren kann, die offen ist und nicht der anderen Seite gehoert.
function Find.craftPickRow(rows)
	if type(rows) ~= "table" then return nil end
	for i, r in ipairs(rows) do
		if r.guideable and r.available and not r.hostile then return i, r end
	end
	return nil
end

-- Der Kandidat mit der kuerzesten Reisezeit (c.secs); ohne Zeit zuletzt; gleichauf entscheidet die kleinere Nummer.
function Find.craftNearest(cands)
	local best
	for _, c in ipairs(cands or {}) do
		if not best then
			best = c
		else
			local a, b = c.secs, best.secs
			if a ~= nil and (b == nil or a < b) then
				best = c
			elseif a == b and (tonumber(c.id) or 0) < (tonumber(best.id) or 0) then
				best = c
			end
		end
	end
	return best
end

-- Die n Kandidaten mit der kleinsten Luftlinie d (ohne d zuletzt), gleichauf nach Nummer. Neue Tabelle.
function Find.craftLimit(list, n)
	local out = {}
	for i, e in ipairs(list or {}) do out[i] = e end
	table.sort(out, function(a, b)
		local da, db = a.d or math.huge, b.d or math.huge
		if da ~= db then return da < db end
		return (tonumber(a.id) or 0) < (tonumber(b.id) or 0)
	end)
	for i = #out, n + 1, -1 do out[i] = nil end
	return out
end

function Find.craftHead(prof) return prof.name .. " " .. prof.rank end

-- Raenge der Berufe nach Nummer (Polestar: 1 Lehrling bis 5 Meister).
Find.CRAFT_RANKNAME = { "Lehrling", "Geselle", "Experte", "Fachmann", "Meister" }

function Find.craftRankName(i)
	return Find.CRAFT_RANKNAME[i] or ("Rang " .. tostring(i))
end

-- Material-Zeilen unter dem Trenner (Stufe 2 des Menues), je Skill-Linie. fn: Leder (Find.leatherRun), Sammeln
-- (Find.gatherRun mit word), Stoff (Find.clothRun). Kochen (185) und Verzauberkunst (333) haben keine.
Find.CRAFT_MAT = {
	[165] = { fn = "leather", here = "Leder hier im Gebiet", best = "Leder: bestes Gebiet für deine Stufe" },
	[393] = { fn = "leather", here = "Leder hier im Gebiet", best = "Leder: bestes Gebiet für deine Stufe" },
	[182] = { fn = "gather", word = "herb", here = "Kräuter hier im Gebiet", best = "Kräuter: bestes Gebiet für deine Fertigkeit" },
	[171] = { fn = "gather", word = "herb", here = "Kräuter hier im Gebiet", best = "Kräuter: bestes Gebiet für deine Fertigkeit" },
	[186] = { fn = "gather", word = "ore", here = "Erz hier im Gebiet", best = "Erz: bestes Gebiet für deine Fertigkeit" },
	[164] = { fn = "gather", word = "ore", here = "Erz hier im Gebiet", best = "Erz: bestes Gebiet für deine Fertigkeit" },
	[202] = { fn = "gather", word = "ore", here = "Erz hier im Gebiet", best = "Erz: bestes Gebiet für deine Fertigkeit" },
	[356] = { fn = "gather", word = "fish", here = "Fischschwärme hier im Gebiet", best = "Fischschwärme: bestes Gebiet für deine Fertigkeit" },
	[197] = { fn = "cloth", here = "Stoff-Mobs hier im Gebiet", best = "Stoff: bestes Gebiet für deine Stufe" },
	[129] = { fn = "cloth", here = "Stoff-Mobs hier im Gebiet", best = "Stoff: bestes Gebiet für deine Stufe" },
}

-- Die Materialzeilen eines Berufs: Liste { text, fn, word, which }, "here" zuerst. Leer ohne Eintrag.
function Find.craftMaterials(line)
	local m = Find.CRAFT_MAT[line]
	if not m then return {} end
	return {
		{ text = m.here, fn = m.fn, word = m.word, which = "here" },
		{ text = m.best, fn = m.fn, word = m.word, which = "best" },
	}
end

-- Rangzustand eines Berufs nach Polestars Daten (ns.Codex.Profession, ns.ProfessionTrainers). state: "none" (kein
-- Eintrag, Nebenberuf: jeder Lehrer der Linie gilt), "ok" (rank = Nummer des naechsten Rangs, lernbar), "low" (rank, min:
-- Fertigkeit reicht noch nicht), "top" (hoechster Rang erreicht). max = die Obergrenze, mit der gerechnet wurde.
function Find.craftRankInfo(ns, line, skill, maxRank)
	local PT = ns and ns.ProfessionTrainers
	local okR, rec = pcall(function() return ns.Codex.Profession(line) end)
	if not (PT and okR and type(rec) == "table" and type(rec.ranks) == "table" and rec.ranks[1]) then
		return { state = "none" }
	end
	if not maxRank and PT.RankFor then
		local okF, _, cap = pcall(PT.RankFor, line, skill)
		if okF then maxRank = cap end
	end
	local nextRank = PT.NextRank(line, skill or 0, maxRank)
	if nextRank then return { state = "ok", rank = nextRank, rec = rec, max = maxRank } end
	for i, r in ipairs(rec.ranks) do
		if r.max > (maxRank or 0) then return { state = "low", rank = i, min = r.minSkill, rec = rec, max = maxRank } end
	end
	return { state = "top", rec = rec, max = maxRank }
end

-- Der Rang, den der Spieler hat: der, dessen Obergrenze seine Obergrenze ist; sonst der hoechste darunter; mindestens 1.
function Find.craftHeld(rec, maxRank)
	local held = 1
	for i, r in ipairs(rec.ranks) do
		if r.max == maxRank then return i end
		if r.max <= (maxRank or 0) then held = i end
	end
	return held
end

-- Wer darf "Nächsten Rang lernen" sein: nil, wenn der Rang nicht lernbar ist (Zustand low oder top); ohne Eintrag jeder
-- Lehrer; sonst ProfessionTrainers.Accepts fuer den naechsten Rang (Seite code "A", "H" oder nil).
function Find.craftNextFilter(ns, line, code, skill, info)
	if info.state == "none" then return function() return true end end
	if info.state ~= "ok" then return nil end
	return ns.ProfessionTrainers.Accepts(line, code, skill, info.rank)
end

-- Wer darf "Lehrer für Rezepte" sein: der hoechste Rang, den der Lehrer in den Listen fuehrt, ist mindestens der Rang des
-- Spielers, und sein Tor (trainerSkill) laesst die Fertigkeit durch. Ohne Eintrag jeder Lehrer der Linie.
function Find.craftRecipeFilter(info, code, skill)
	if info.state == "none" then return function() return true end end
	local rec = info.rec
	local held = Find.craftHeld(rec, info.max)
	local top = {}
	for i, r in ipairs(rec.ranks) do
		for _, side in ipairs(code and { code } or { "A", "H" }) do
			for _, id in ipairs(r[side] or {}) do
				if not top[id] or i > top[id] then top[id] = i end
			end
		end
	end
	local gates = rec.trainerSkill or {}
	return function(id) return (top[id] or 0) >= held and (gates[id] or 0) <= (skill or 0) end
end

-- Kopfzeile der Stufe 2: "<Name> <Fertigkeit>/<Obergrenze> - nächster Rang: <Rang>"; ohne Eintrag ohne den Rangteil.
function Find.craftHead2(prof, skill, info, maxRank)
	local max = info.max or maxRank
	local t = prof.name .. " " .. tostring(skill) .. (max and ("/" .. max) or "")
	if info.state == "ok" or info.state == "low" then
		t = t .. " - nächster Rang: " .. Find.craftRankName(info.rank)
	elseif info.state == "top" then
		t = t .. " - höchster Rang"
	end
	return t
end

-- Die Zeilen der Stufe 2 fuer einen Beruf: Ziele (kind next, recipe, vendor, trade) mit key (Zwischenspeicher), src
-- ("trainer" oder "vendor"), chain, accept; off = Text, wenn der Rang nicht lernbar ist; dann ein Trenner und die
-- Materialzeilen (kind mat, ohne Reisezeit).
function Find.craftItems(ns, prof, skill, maxRank, code)
	local info = Find.craftRankInfo(ns, prof.line, skill, maxRank)
	local sk = tostring(skill) .. ":" .. tostring(info.max or maxRank)
	local items = {}
	local nxt = { kind = "next", prof = prof, key = "n" .. prof.line .. ":" .. sk, src = "trainer",
		chain = { { key = "trainer" } }, rankName = (info.rank and Find.craftRankName(info.rank)) or nil }
	nxt.accept = Find.craftNextFilter(ns, prof.line, code, skill, info)
	if not nxt.accept then
		nxt.off = (info.state == "low") and ("ab Fertigkeit " .. tostring(info.min)) or "höchster Rang erreicht"
	end
	items[#items + 1] = nxt
	items[#items + 1] = { kind = "recipe", prof = prof, key = "r" .. prof.line .. ":" .. sk, src = "trainer",
		chain = { { key = "trainer" } }, accept = Find.craftRecipeFilter(info, code, skill) }
	if prof.need and Find.CRAFT_SUPPLY[prof.need] then
		items[#items + 1] = { kind = "vendor", prof = prof, key = "v" .. prof.need, src = "vendor",
			chain = { { key = prof.need, text = prof.needText } } }
	end
	items[#items + 1] = { kind = "trade", prof = prof, key = "trade", src = "vendor",
		chain = { { key = "trade", text = "Handwerkswaren" } } }
	local mats = Find.craftMaterials(prof.line)
	if #mats > 0 then
		items[#items + 1] = { kind = "sep" }
		for _, m in ipairs(mats) do
			items[#items + 1] = { kind = "mat", prof = prof, text = m.text, fn = m.fn, word = m.word, which = m.which }
		end
	end
	return items, info
end

-- Beschriftung (erste Zeile) einer Zielzeile.
function Find.craftRowLabel(it)
	if it.kind == "next" then return "Nächsten Rang lernen" end
	if it.kind == "recipe" then return "Lehrer für Rezepte" end
	if it.kind == "vendor" then return "Verkäufer für " .. tostring(it.prof.needText) end
	return "Handwerkswaren"
end

-- Koordinaten als "68,44" (Prozent der Karte, gerundet).
function Find.craftCoord(x, y)
	if type(x) ~= "number" or type(y) ~= "number" then return nil end
	return math.floor(x + 0.5) .. "," .. math.floor(y + 0.5)
end

-- Zeilen der Stufe 2 als Anzeige: label, text, sub (graue Zeile oder nil), off (nicht klickbar, grau).
function Find.craftRowShow(it)
	local res = it.res
	local label = Find.craftRowLabel(it)
	if it.off then return label, it.off, nil, true end
	if not res then return label, "...", nil, true end
	if res.none then return label, "keiner gefunden", nil, true end
	if res.inst then
		local c = Find.craftCoord(res.x, res.y)
		return label, tostring(res.name) .. ", in " .. tostring(res.instName) .. " (Dungeon)",
			"Weg bis zum Eingang, " .. tostring(res.zone or "") .. (c and (" " .. c) or ""), false
	end
	return label, tostring(res.zone or ""), nil, false
end

-- Chatzeile zu einem Klick auf eine Zielzeile.
function Find.craftSay2(it)
	local res, prof = it.res, it.prof
	local pre
	if it.kind == "next" then
		pre = "Nächster Rang" .. (it.rankName and (" (" .. it.rankName .. ")") or "") .. " für " .. prof.name .. ": "
	elseif it.kind == "recipe" then
		pre = "Lehrer für Rezepte (" .. prof.name .. "): "
	else
		pre = "Nächster Verkäufer für " .. ((res and res.text) or prof.needText or "Handwerkswaren") .. ": "
	end
	if res.inst then
		local c = Find.craftCoord(res.x, res.y)
		return pre .. tostring(res.name) .. " steht im Dungeon " .. tostring(res.instName)
			.. " - Polestar führt dich bis zum Eingang (" .. tostring(res.zone or "") .. (c and (" " .. c) or "") .. ")."
	end
	local z = (res.zone and res.zone ~= "") and (" (" .. res.zone .. ")") or ""
	return pre .. tostring(res.name) .. z .. "."
end
-- BERUFE END

-- Zaehlt einmal alle Verkaeufer des Codex nach Untertitel (Find.craftIdx[Schluessel] = {NPC-Nummern}); in Haeppchen,
-- je Aufruf 120 Eintraege. Gibt true zurueck, wenn fertig, false wenn noch Arbeit bleibt, nil ohne Verkaeuferliste.
function Find.craftScan(ns)
	if Find.craftIdxDone then return true end
	local C = ns.Codex
	local st = Find.craftScanState
	if not st then
		local ids = C.WithRole("vendor")
		if type(ids) ~= "table" or #ids == 0 then return nil end
		st = { ids = ids, pos = 0 }
		Find.craftScanState = st
		Find.craftIdx = {}
	end
	local last = math.min(#st.ids, st.pos + 120)
	for i = st.pos + 1, last do
		local id = st.ids[i]
		local ok, npc = pcall(C.Npc, id)
		if ok and type(npc) == "table" and npc.subName and not (npc.instance and npc.instance ~= "") then
			for _, key in ipairs(Find.craftSubKeys(npc.subName)) do
				local l = Find.craftIdx[key]
				if not l then l = {}; Find.craftIdx[key] = l end
				l[#l + 1] = id
			end
		end
	end
	st.pos = last
	if last >= #st.ids then Find.craftIdxDone = true; return true end
	return false
end

-- Eingang einer Instanz, in der ein NPC steht (Codex.Instance, bei Fluegeln Dungeons.EntranceFor); nil ohne Angabe.
function Find.craftEntrance(ns, npc)
	local okI, inst = pcall(ns.Codex.Instance, npc.instance)
	if not (okI and type(inst) == "table") then return nil end
	local e = inst.entrance
	local D = ns.Dungeons
	if npc.wing and D and D.EntranceFor then
		local okE, we = pcall(D.EntranceFor, inst.key or npc.instance, npc.wing)
		if okE and type(we) == "table" then e = we end
	end
	if type(e) == "table" and e.map and e.x and e.y then return e end
	return nil
end

-- Kandidaten aus ids: die Seite stimmt, accept(id) laesst ihn durch (Rang und Tor des Lehrers), er hat Spawns oder
-- steht in einer Instanz mit bekanntem Eingang (der Eingang zaehlt fuer die Luftlinie). Vorauswahl nach Luftlinie auf dem
-- Kontinent des Spielers (pc, wx, wy): sind es hoechstens 8, kommen alle (auch von anderen Kontinenten); sonst die acht
-- naechsten auf dem Kontinent; liegt keiner auf dem Kontinent, bis zu 40 von den anderen. Ohne Spielerstelle: nach Nummer.
function Find.craftCands(ns, ids, player, pc, wx, wy, accept)
	local C, toWorld = ns.Codex, ns.Compat.MapToWorld
	local qual, near = {}, {}
	for _, id in ipairs(ids or {}) do
		if not accept or accept(id) then
			local okN, npc = pcall(C.Npc, id)
			if okN and type(npc) == "table" and ns.Lookup.SideOK(npc.faction, player) then
				local points = {}
				if type(npc.spawns) == "table" and #npc.spawns > 0 then
					points = npc.spawns
				elseif npc.instance and npc.instance ~= "" then
					local e = Find.craftEntrance(ns, npc)
					if e then points = { e } end
				end
				if #points > 0 then
					local d
					if pc and wx and wy then
						for _, s in ipairs(points) do
							if s.map and s.x and s.y then
								local okW, c, x, y = pcall(toWorld, s.map, s.x, s.y, s.f)
								if okW and c == pc then
									local dd = (x - wx) ^ 2 + (y - wy) ^ 2
									if not d or dd < d then d = dd end
								end
							end
						end
					else
						d = 0
					end
					local e = { id = id, name = npc.name, d = d }
					qual[#qual + 1] = e
					if d then near[#near + 1] = e end
				end
			end
		end
	end
	if #qual <= 8 then return Find.craftLimit(qual, 8) end
	if #near > 0 then return Find.craftLimit(near, 8) end
	return Find.craftLimit(qual, 40)
end

-- Zeichnet die Stufe 2 neu: Kopf, Zeilen, Trenner, Hoehe.
function Find.craftRefresh2(f)
	local items, status = f.items or {}, f.status
	f.head:SetText(f.headText or "")
	local y, n = -28, 0
	f.sep:Hide()
	for i = 1, #f.rows do
		local row = f.rows[i]
		local it = (not status) and items[i] or nil
		if it and it.kind == "sep" then
			f.sep:ClearAllPoints()
			f.sep:SetPoint("TOPLEFT", 8, y - 4)
			f.sep:SetPoint("TOPRIGHT", -8, y - 4)
			f.sep:Show()
			y = y - 9
			row.item = it
			row:Hide()
		elseif it then
			n = n + 1
			row.item = it
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", 6, y)
			row:SetPoint("TOPRIGHT", -6, y)
			local h
			if it.kind == "mat" then
				h = 22
				row.label:SetText(it.text)
				row.label:SetTextColor(1, 1, 1)
				row.label:ClearAllPoints()
				row.label:SetPoint("LEFT", 6, 0)
				row.text:SetText("")
				row.sub:SetText("")
				row.time:SetText("")
				row.clickable = true
			else
				local label, text, sub, off = Find.craftRowShow(it)
				h = sub and 48 or 36
				row.label:ClearAllPoints()
				row.label:SetPoint("TOPLEFT", 6, -3)
				row.label:SetText(label)
				if off then row.label:SetTextColor(0.5, 0.5, 0.5) else row.label:SetTextColor(0.5, 0.8, 1) end
				row.text:SetText(text)
				if off then row.text:SetTextColor(0.5, 0.5, 0.5) else row.text:SetTextColor(1, 1, 1) end
				row.sub:SetText(sub or "")
				local res = it.res
				row.time:SetText((res and res.id and not off) and Find.flyTime(res.secs) or "")
				row.clickable = (res and res.id and not off) and true or false
			end
			row:SetHeight(h)
			local hl = row:GetHighlightTexture()
			if hl then hl:SetAlpha(row.clickable and 1 or 0) end
			row:Show()
			y = y - h
		else
			row.item = nil
			row:Hide()
		end
	end
	if status then f.status_fs:SetText(status); f.status_fs:Show() else f.status_fs:Hide() end
	f:SetHeight(status and 70 or (-y + 10))
end

-- Baut die Stufe 2 fuer einen Beruf und rechnet die fehlenden Treffer nacheinander im Hintergrund (ein Schritt je
-- 0,05 s, Zaehler f.gen gegen veraltete Laeufe, Zwischenspeicher je Gebiet wie in 1.9.0).
function Find.craftBuild2(f, prof)
	f.gen = (f.gen or 0) + 1
	local gen = f.gen
	f.items, f.status, f.prof, f.headText = {}, nil, prof, prof.name .. " " .. tostring(prof.rank)
	local ns = Find.ready()
	if not ns then
		f.status = "Polestar ist noch nicht bereit."
		Find.craftRefresh2(f)
		return
	end
	local K = ns.Compat
	local zone = K.GetUnitZone and K.GetUnitZone("player") or nil
	local cache = Find.craftCache
	if not cache or cache.zone ~= zone then
		cache = { zone = zone, res = {} }
		Find.craftCache = cache
	end
	pcall(function() if not ns.Codex.IsLoaded() then ns.Codex.Load() end end)
	local player = ns.Lookup.PlayerInfo()
	local skill, maxRank = Find.craftSkill(ns, prof.line)
	local items, info = Find.craftItems(ns, prof, skill, maxRank, player and player.code)
	f.headText = Find.craftHead2(prof, skill, info, maxRank)
	local tasks = {}
	for _, it in ipairs(items) do
		if it.chain and not it.off then
			it.res = cache.res[it.key]
			if not it.res then tasks[#tasks + 1] = { item = it, ci = 1 } end
		end
	end
	f.items = items
	Find.craftRefresh2(f)
	if #tasks == 0 then return end
	local pc, wx, wy
	local okP, c1, x1, y1 = pcall(K.GetPlayerWorldPosition)
	if okP then pc, wx, wy = c1, x1, y1 end
	local ti, task = 0, nil
	local function finish(res, keep)
		task.item.res = res
		if keep ~= false then cache.res[task.item.key] = res end
		task = nil
		Find.craftRefresh2(f)
	end
	-- Ein Arbeitsschritt; false, wenn alles fertig ist.
	local function work()
		if not task then
			ti = ti + 1
			task = tasks[ti]
			if not task then return false end
		end
		local it = task.item
		local link = it.chain[task.ci]
		if not link then finish({ none = true }); return true end
		if not task.cands then
			local ids
			if it.src == "trainer" then
				ids = ns.Codex.WithRole("trainer:" .. it.prof.line)
			else
				local done = Find.craftScan(ns)
				if done == nil then finish({ none = true }, false); return true end
				if not done then return true end
				ids = Find.craftIdx[link.key]
			end
			task.cands = Find.craftCands(ns, ids, player, pc, wx, wy, it.accept)
			task.cj, task.found = 0, {}
			if #task.cands == 0 then task.cands = nil; task.ci = task.ci + 1 end
			return true
		end
		task.cj = task.cj + 1
		local cand = task.cands[task.cj]
		if cand then
			local okR, rows = pcall(ns.Lookup.Sources, "npc", cand.id)
			local idx, row = Find.craftPickRow(okR and rows or nil)
			if row then
				task.found[#task.found + 1] = { id = cand.id, name = cand.name, secs = row.travel, map = row.map,
					x = row.x, y = row.y, f = row.f, inst = row.instance }
			end
			return true
		end
		local best = Find.craftNearest(task.found)
		if best then
			local instName
			if best.inst then
				local okI, inst = pcall(ns.Codex.Instance, best.inst)
				instName = (okI and type(inst) == "table" and inst.name) or tostring(best.inst)
			end
			finish({ id = best.id, name = best.name or ("NPC " .. tostring(best.id)), map = best.map,
				zone = best.map and zoneName(best.map) or "", secs = best.secs, text = link.text,
				x = best.x, y = best.y, f = best.f, inst = best.inst, instName = instName })
		else
			task.cands = nil
			task.ci = task.ci + 1
		end
		return true
	end
	local function step()
		if f.gen ~= gen or not f:IsShown() then return end
		local ok, more = pcall(work)
		if not ok then
			say("error", "Berufe-Menü ging nicht: " .. tostring(more))
			return
		end
		if more then C_Timer.After(0.05, step) end
	end
	C_Timer.After(0.05, step)
end

-- Fertigkeit und Obergrenze des Berufs (Polestars Compat.GetSkillRank gibt beide); ohne Obergrenze nil.
function Find.craftSkill(ns, line)
	local K = ns and ns.Compat
	if K and K.GetSkillRank then
		local ok, s, m = pcall(K.GetSkillRank, line)
		if ok and tonumber(s) then return tonumber(s), tonumber(m) end
	end
	return Find.rank(line), nil
end

-- Klick auf eine Zielzeile: Gebietsquellen des NPCs holen, die erste fuehrbare Zeile waehlen und Polestar fuehren lassen;
-- der Weg wird zum festen Weg (Find.open setzt ihn mit dem Ziel der Zeile).
function Find.craftGo(item)
	local ns = Find.ready()
	if not ns then return end
	local res = item.res
	if not (res and res.id) then return end
	Find.lockClear("menu") -- ein Klick des Spielers: ein neuer fester Weg ersetzt den alten
	local okR, rows = pcall(ns.Lookup.Sources, "npc", res.id)
	local idx, row = Find.craftPickRow(okR and rows or nil)
	if not idx then
		say("important", "Zu " .. tostring(res.name) .. " gibt es keine Führung.")
	else
		local title = tostring(res.name)
		if row.instance then title = title .. ", in " .. tostring(res.instName) .. " (Dungeon)" end
		local gid, err = Find.open(ns, "npc", res.id, idx, nil, Find.rowLock(row, title))
		if gid then
			say("important", Find.craftSay2(item))
		else
			Find.fail(err, (item.kind == "next" or item.kind == "recipe") and "Lehrer-Suche" or "Händler-Suche")
		end
	end
	pcall(Hand.afterButton)
end

-- Klick auf eine Materialzeile: die vorhandene Suche starten.
function Find.craftMat(it)
	Find.lockClear("menu")
	if it.fn == "leather" then Find.leatherRun(it.which)
	elseif it.fn == "gather" then Find.gatherRun(it.word, it.which)
	elseif it.fn == "cloth" then Find.clothRun(it.which) end
	pcall(Hand.afterButton)
end

Find.CRAFT_BACKDROP = { bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } }

-- Die Stufe 2 (Rahmen SarevocSoftGuiderCraftMenu2), einmal gebaut: Kopf, sechs Zeilen (vier Ziele, zwei Material), Trenner.
function Find.craftFrame2()
	local f = Find.craftMenuFrame2
	if f then return f end
	f = CreateFrame("Frame", "SarevocSoftGuiderCraftMenu2", UIParent, "BackdropTemplate")
	f:SetSize(430, 200)
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	if f.SetBackdrop then
		f:SetBackdrop(Find.CRAFT_BACKDROP)
		f:SetBackdropColor(0, 0, 0, 0.9)
	end
	tinsert(UISpecialFrames, "SarevocSoftGuiderCraftMenu2") -- Esc schliesst beide Stufen
	f.head = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.head:SetPoint("TOPLEFT", 12, -10)
	f.head:SetWidth(406)
	f.head:SetJustifyH("LEFT")
	if f.head.SetWordWrap then f.head:SetWordWrap(false) end
	f.sep = f:CreateTexture(nil, "ARTWORK")
	f.sep:SetColorTexture(0.5, 0.5, 0.5, 0.5)
	f.sep:SetHeight(1)
	f.status_fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.status_fs:SetPoint("TOPLEFT", 12, -32)
	f.status_fs:SetWidth(400)
	f.status_fs:SetJustifyH("LEFT")
	f.rows = {}
	for i = 1, 8 do
		local row = CreateFrame("Button", nil, f)
		row:SetHeight(36)
		row:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
		row.label = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
		row.label:SetPoint("TOPLEFT", 6, -3)
		row.label:SetWidth(300)
		row.label:SetJustifyH("LEFT")
		if row.label.SetWordWrap then row.label:SetWordWrap(false) end
		row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		row.text:SetPoint("TOPLEFT", 6, -17)
		row.text:SetWidth(320)
		row.text:SetJustifyH("LEFT")
		if row.text.SetWordWrap then row.text:SetWordWrap(false) end
		row.sub = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
		row.sub:SetPoint("TOPLEFT", 6, -31)
		row.sub:SetWidth(380)
		row.sub:SetJustifyH("LEFT")
		if row.sub.SetWordWrap then row.sub:SetWordWrap(false) end
		row.time = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		row.time:SetPoint("TOPRIGHT", -6, -10)
		row.time:SetWidth(86)
		row.time:SetJustifyH("RIGHT")
		row.time:SetTextColor(0.55, 1, 0.55)
		row:SetScript("OnClick", function(self)
			local it = self.item
			if not (it and self.clickable) then return end
			local ok, err = pcall(function()
				local top = Find.craftMenuFrame
				if top then top:Hide() end -- verbirgt auch die Stufe 2
				f:Hide()
				if it.kind == "mat" then Find.craftMat(it) else Find.craftGo(it) end
			end)
			if not ok then say("error", "Berufe-Menü ging nicht: " .. tostring(err)) end
		end)
		row:SetScript("OnEnter", function(self)
			local it = self.item
			local res = it and it.res
			if not (self.clickable and res and res.id) then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(tostring(res.name), 1, 1, 1)
			local line = tostring(res.zone or "")
			if res.inst then line = tostring(res.instName) .. " (Dungeon) - Eingang: " .. line end
			if res.secs then line = line .. " - " .. Find.flyTime(res.secs) end
			if line ~= "" then GameTooltip:AddLine(line, 0.7, 0.7, 0.7) end
			GameTooltip:Show()
		end)
		row:SetScript("OnLeave", function() GameTooltip:Hide() end)
		f.rows[i] = row
	end
	f:SetScript("OnHide", function(self)
		self.gen = (self.gen or 0) + 1
		GameTooltip:Hide()
		local top = Find.craftMenuFrame
		if top and top.sel then top.sel = nil; Find.craftMarkRows(top) end
	end)
	Find.craftMenuFrame2 = f
	return f
end

-- Markiert in Stufe 1 den gewaehlten Beruf (gold), die anderen weiss.
function Find.craftMarkRows(f)
	for _, row in ipairs(f.rows or {}) do
		if row.prof and row:IsShown() then
			if f.sel == row.prof.line then row.name:SetTextColor(1, 0.82, 0) else row.name:SetTextColor(1, 1, 1) end
		end
	end
end

-- Klick auf einen Beruf der Stufe 1: Stufe 2 rechts daneben, oben auf gleicher Hoehe; zweiter Klick schliesst sie.
function Find.craftPick(f, row)
	local f2 = Find.craftFrame2()
	local prof = row.prof
	if f2:IsShown() and f.sel == prof.line then
		f2:Hide()
		return
	end
	f.sel = prof.line
	Find.craftMarkRows(f)
	f2:ClearAllPoints()
	f2:SetPoint("TOPLEFT", row, "TOPRIGHT", 6, 4)
	f2:Show()
	local ok, err = pcall(Find.craftBuild2, f2, prof)
	if not ok then say("error", "Berufe-Menü ging nicht: " .. tostring(err)) end
end

-- Fuellt die Stufe 1: Kopf "Deine Berufe" und eine Zeile je gelerntem Beruf; passt die Hoehe an.
function Find.craftFill(f)
	local profs = Find.craftProfs(Find.rank)
	f.sel = nil
	for i, row in ipairs(f.rows) do
		local p = profs[i]
		if p then
			row.prof = p
			row.name:SetText(Find.craftHead(p))
			row.name:SetTextColor(1, 1, 1)
			row:Show()
		else
			row.prof = nil
			row:Hide()
		end
	end
	if #profs == 0 then
		f.header:SetText("Du hast keinen Beruf gelernt.")
	else
		f.header:SetText("Deine Berufe")
	end
	f:SetHeight(54 + #profs * 22 + 6)
end

-- Knopf Stoff: Menue unter dem Knopf, zweistufig. Stufe 1: oben "Stoff-Mobs hier im Gebiet", darunter die Berufe;
-- ein Klick auf einen Beruf oeffnet rechts Stufe 2. Zweiter Klick auf den Knopf, Esc oder eine Wahl schliesst beide.
function Find.craftMenu(owner)
	local f = Find.craftMenuFrame
	if f and f:IsShown() and f.owner == owner then f:Hide(); return end
	local function guard(fn)
		return function(...)
			local ok, err = pcall(fn, ...)
			if not ok then say("error", "Berufe-Menü ging nicht: " .. tostring(err)) end
		end
	end
	if not f then
		f = CreateFrame("Frame", "SarevocSoftGuiderCraftMenu", UIParent, "BackdropTemplate")
		f:SetSize(264, 120)
		f:SetFrameStrata("DIALOG")
		f:SetClampedToScreen(true)
		f:EnableMouse(true)
		if f.SetBackdrop then
			f:SetBackdrop(Find.CRAFT_BACKDROP)
			f:SetBackdropColor(0, 0, 0, 0.9)
		end
		tinsert(UISpecialFrames, "SarevocSoftGuiderCraftMenu") -- Esc schliesst
		f.near = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
		f.near:SetSize(248, 22)
		f.near:SetPoint("TOP", 0, -8)
		f.near:SetText("Stoff-Mobs hier im Gebiet")
		f.near:SetScript("OnClick", guard(function()
			f:Hide()
			Find.lockClear("menu")
			Find.cloth()
			pcall(Hand.afterButton)
		end))
		f.header = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		f.header:SetPoint("TOPLEFT", 12, -38)
		f.header:SetWidth(240)
		f.header:SetJustifyH("LEFT")
		f.rows = {}
		for i = 1, 12 do
			local row = CreateFrame("Button", nil, f)
			row:SetHeight(22)
			row:SetPoint("TOPLEFT", 6, -54 - (i - 1) * 22)
			row:SetPoint("TOPRIGHT", -6, -54 - (i - 1) * 22)
			row:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
			row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
			row.name:SetPoint("LEFT", 10, 0)
			row.name:SetWidth(200)
			row.name:SetJustifyH("LEFT")
			if row.name.SetWordWrap then row.name:SetWordWrap(false) end
			row.arrow = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
			row.arrow:SetPoint("RIGHT", -8, 0)
			row.arrow:SetText(">")
			row:SetScript("OnClick", guard(function(self)
				if self.prof then Find.craftPick(f, self) end
			end))
			f.rows[i] = row
		end
		f:SetScript("OnHide", function()
			local f2 = Find.craftMenuFrame2
			if f2 then f2:Hide() end
			GameTooltip:Hide()
		end)
		Find.craftMenuFrame = f
	end
	f.owner = owner
	f:ClearAllPoints()
	if owner then f:SetPoint("TOP", owner, "BOTTOM", 0, -2) else f:SetPoint("CENTER") end
	local f2 = Find.craftMenuFrame2
	if f2 then f2:Hide() end
	f:Show()
	local ok, err = pcall(Find.craftFill, f)
	if not ok then say("error", "Berufe-Menü ging nicht: " .. tostring(err)) end
end

---------------------------------------------------------------------------
-- Jaeger: Munition, Tierfutter und Zaehmen. Die Knoepfe belegen nur bei Jaegern einen Platz.
---------------------------------------------------------------------------

function Find.isHunter()
	return select(2, UnitClass("player")) == "HUNTER"
end

-- Munition und Futter: { Item-ID, Stufe }, nach Stufe aufsteigend. Namen und IDs gegen Polestars Codex geprueft; die
-- Stufen sind der Rueckfall, wenn das Spiel das Item noch nicht kennt (GetItemInfo, 5. Wert, geht vor).
Find.AMMO = {
	arrow = { { 2512, 1 }, { 2515, 10 }, { 3030, 25 }, { 11285, 40 } },
	bullet = { { 2516, 1 }, { 2519, 10 }, { 3033, 25 }, { 11284, 40 } },
}
Find.FOOD = {
	meat = { { 117, 1 }, { 2287, 5 }, { 3770, 15 }, { 3771, 25 }, { 4599, 35 }, { 8952, 45 } },
	bread = { { 4540, 1 }, { 4541, 5 }, { 4542, 15 }, { 4544, 25 }, { 4601, 35 }, { 8950, 45 } },
	fish = { { 787, 1 }, { 4592, 5 }, { 4593, 15 }, { 4594, 25 }, { 21552, 35 }, { 8957, 45 } },
	cheese = { { 2070, 1 }, { 414, 5 }, { 422, 15 }, { 1707, 25 }, { 3927, 35 }, { 8932, 45 } },
	fruit = { { 4536, 1 }, { 4537, 5 }, { 4538, 15 }, { 4539, 25 }, { 4602, 35 }, { 8953, 45 } },
	fungus = { { 4604, 1 }, { 4605, 5 }, { 4606, 15 }, { 4607, 25 }, { 4608, 35 }, { 8948, 45 } },
}
Find.DIET = { "meat", "fish", "bread", "cheese", "fruit", "fungus" }
Find.DIETDE = { meat = "Fleisch", fish = "Fisch", bread = "Brot", cheese = "Käse", fruit = "Obst", fungus = "Pilz" }
Find.DIETWORD = {
	fleisch = "meat", meat = "meat", fisch = "fish", fish = "fish", brot = "bread", bread = "bread",
	["käse"] = "cheese", cheese = "cheese", obst = "fruit", fruit = "fruit",
	pilz = "fungus", pilze = "fungus", fungus = "fungus",
}

-- Benoetigte Stufe: das Spiel, sonst die Tabelle.
function Find.reqLevel(id, fallback)
	local ok, lvl = pcall(function() return (select(5, GetItemInfo(id))) end)
	if ok and tonumber(lvl) then return tonumber(lvl) end
	return fallback
end

-- Das teuerste Teil der Liste (nach Stufe aufsteigend), das `level` noch traegt: id, benoetigte Stufe.
function Find.bestFor(list, level)
	local bid, blv
	for _, e in ipairs(list) do
		local lv = Find.reqLevel(e[1], e[2])
		if lv <= level and (not blv or lv >= blv) then bid, blv = e[1], lv end
	end
	return bid, blv
end

-- Munitionsart der Waffe im Fernkampfplatz (18): "arrow", "bullet" oder nil plus Grund fuer die Meldung.
-- Ingo (Jaeger) bekam am 15.12.2026 "keine Fernkampfwaffe": die alte Fassung fragte nur das globale
-- GetItemInfoInstant mit dem Link. Jetzt C_Item zuerst, Item-ID vor Link, Rueckfall ueber den Unterklassennamen.
function Find.rangedKind()
	local okID, itemID = pcall(GetInventoryItemID, "player", 18)
	local okL, link = pcall(GetInventoryItemLink, "player", 18)
	local ref = (okID and type(itemID) == "number" and itemID) or (okL and type(link) == "string" and link) or nil
	if not ref then return nil, "Fernkampfplatz leer" end
	local fn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
	local classID, subID, subName
	if fn then
		local ok, _, _, sub, _, _, cls, sid = pcall(fn, ref)
		if ok then classID, subID, subName = cls, sid, sub end
	end
	if classID == 2 then
		if subID == 2 or subID == 18 then return "arrow" end
		if subID == 3 then return "bullet" end
	end
	local s = type(subName) == "string" and subName:lower() or ""
	local bows = s:find("bogen", 1, true) or (type(subName) == "string" and subName:find("ögen", 1, true))   -- lower() fasst Umlaute nicht sicher an
	if bows or s:find("bow", 1, true) or s:find("armbr", 1, true) then return "arrow" end
	if s:find("schuss", 1, true) or s:find("gun", 1, true) then return "bullet" end
	return nil, tostring(subName or "unbekannt") .. ", Klasse " .. tostring(classID) .. "/" .. tostring(subID)
end

function Find.ammo()
	local ns = Find.ready()
	if not ns then return end
	local okK, kind, why = pcall(Find.rangedKind)
	if not okK then kind, why = nil, "Abfrage fehlgeschlagen" end
	if not kind then
		say("important", "Keine Fernkampfwaffe, die Munition braucht (" .. tostring(why or "?") .. ").")
		return
	end
	local id, lv = Find.bestFor(Find.AMMO[kind], UnitLevel("player") or 1)
	if not id then
		say("important", "Keine passende Munition für deine Stufe gefunden.")
		return
	end
	say("important", "Munition: " .. Find.itemName(id) .. " (ab Stufe " .. lv .. ") - Polestar führt zum nächsten Händler.")
	Find.stockSay({ id })
	local gid, err = Find.open(ns, "item", id, nil, true)
	if not gid then Find.fail(err, "Munitions-Suche") end
end

function Find.petFood()
	local ns = Find.ready()
	if not ns then return end
	if not UnitExists("pet") then
		say("important", "Ruf erst dein Tier, dann weiß ich, was es frisst.")
		return
	end
	local raw = { GetPetFoodTypes() }
	local eats = {}
	for _, v in ipairs(raw) do
		for part in tostring(v):gmatch("[^,;/]+") do
			local t = Find.DIETWORD[part:match("^%s*(.-)%s*$"):lower()]
			if t then eats[t] = true end
		end
	end
	local plevel = UnitLevel("pet") or 1
	local kind, id, lv
	local names = {}
	for _, t in ipairs(Find.DIET) do
		if eats[t] then
			names[#names + 1] = Find.DIETDE[t]
			if not kind then
				local i, l = Find.bestFor(Find.FOOD[t], plevel)
				if i then kind, id, lv = t, i, l end
			end
		end
	end
	if #names == 0 then
		say("important", "Was dein Tier frisst, konnte ich nicht lesen.")
		return
	end
	if not id then
		say("important", "Kein Futter für die Stufe deines Tiers gefunden.")
		return
	end
	say("important", "Tierfutter für " .. tostring(UnitName("pet")) .. " (frisst " .. table.concat(names, ", ") .. "): "
		.. Find.itemName(id) .. " (Stufe " .. lv .. ") - Polestar führt zum nächsten Händler.")
	Find.stockSay({ id })
	local gid, err = Find.open(ns, "item", id, nil, true)
	if not gid then Find.fail(err, "Futter-Suche") end
end

-- Familien: { deutscher Name, Einschaetzung, Faehigkeiten }; Schluessel klein, deutsch und englisch.
Find.FAMILY = {}
do
	local function add(de, en, rating, skills)
		local e = { de, rating, skills }
		Find.FAMILY[de:lower()] = e
		Find.FAMILY[en:lower()] = e
	end
	add("Katze", "Cat", "hoher Schaden, gut zum Leveln", "Klaue, Spurt, Schleichen, Ducken")
	add("Raptor", "Raptor", "hoher Schaden", "Biss, Klaue, Ducken")
	add("Wolf", "Wolf", "Gruppe: Wütendes Geheul stärkt alle", "Biss, Spurt, Wütendes Geheul")
	add("Eber", "Boar", "robust, Sturmangriff hält Gegner auf", "Biss, Sturmangriff, Spurt")
	add("Bär", "Bear", "viel Leben, Tank", "Biss, Klaue")
	add("Gorilla", "Gorilla", "Tank für mehrere Gegner", "Biss, Donnerstampfen")
	add("Krabbe", "Crab", "viel Rüstung, wenig Schaden", "Klaue")
	add("Schildkröte", "Turtle", "viel Rüstung, wenig Schaden", "Biss, Panzerschild")
	add("Windnatter", "Wind Serpent", "guter Schaden mit Blitzatem", "Biss, Sturzflug, Blitzatem")
	add("Fledermaus", "Bat", "guter Schaden", "Biss, Sturzflug, Kreischen")
	add("Eule", "Owl", "guter Schaden", "Klaue, Sturzflug, Kreischen")
	add("Aasvogel", "Carrion Bird", "guter Schaden", "Biss, Klaue, Sturzflug, Kreischen")
	add("Spinne", "Spider", "guter Schaden", "Biss")
	add("Skorpid", "Scorpid", "robust, Gift", "Klaue, Skorpidgift")
	add("Hyäne", "Hyena", "solide", "Biss, Spurt")
	add("Krokilisk", "Crocolisk", "robust", "Biss")
	add("Weitschreiter", "Tallstrider", "solide", "Biss, Spurt")
end

function Find.tame()
	if not UnitExists("target") or UnitIsPlayer("target") then
		say("important", "Ziel ein Wildtier an und drück den Knopf.")
		say("important", "Gut zum Leveln: Katze und Raptor (Schaden), Eber (Sturmangriff), Wolf (in der Gruppe), Windnatter (Blitzatem). Eher zum Tanken: Bär, Gorilla, Schildkröte, Krabbe.")
		return
	end
	local family = UnitCreatureFamily("target")
	if not family or family == "" then
		say("important", "Das kann man nicht zähmen.")
		return
	end
	local e = Find.FAMILY[family:lower()]
	local lvl = UnitLevel("target") or 0
	local head = tostring(UnitName("target")) .. " (Stufe " .. (lvl > 0 and lvl or "??") .. ", " .. (e and e[1] or family) .. "): "
	local text
	if e then
		text = head .. e[2] .. ". Kann lehren: " .. e[3] .. "."
	else
		text = head .. "dazu habe ich keine Einschätzung."
	end
	if lvl > (UnitLevel("player") or 1) then text = text .. " Zu hoch für dich (ab Stufe " .. lvl .. " zähmbar)." end
	say("important", text)
end

-- SUG-BEGIN
-- Vorschlagsliste unter dem Suchfeld (1.26.0): ab 3 Buchstaben Orte, Flugpunkte, Questgeber, Quests, Berufsmaterial, Gebiete,
-- Dungeons und NPCs aus Polestar. Alles Felder von Find (200-Locals-Grenze). Jede Quelle einzeln im pcall, fehlt sie, wird sie uebersprungen.
Find.SUG_GROUPS = { "Orte", "Flugpunkte", "Questgeber", "Quests", "Berufsmaterial", "Gebiete", "Dungeons", "NPCs" }
Find.SUG_PER_GROUP, Find.SUG_TOTAL = 4, 12
Find.SUG_SERVICES = {
	{ key = "bank", words = { "bank", "bankier" }, label = "Bank" },
	{ key = "innkeeper", words = { "gasthaus", "gastwirt", "wirt" }, label = "Gasthaus" },
	{ key = "flight", words = { "flug", "flugmeister", "greif", "windreiter" }, label = "Flugmeister" },
	{ key = "repair", words = { "reparatur", "reparieren", "schmied" }, label = "Reparatur" },
	{ key = "class", words = { "klassenlehrer", "lehrer" }, label = "Klassenlehrer" },
	{ key = "trainer", words = { "berufslehrer" }, label = "Berufslehrer" },
	{ key = "auction", words = { "auktion", "auktionshaus" }, label = "Auktionshaus" },
	{ key = "mailbox", words = { "post", "briefkasten" }, label = "Briefkasten" },
	{ key = "stable", words = { "stall", "stallmeister" }, label = "Stallmeister" },
	{ key = "vendor", words = { "händler", "haendler" }, label = "Händler" },
	{ key = "reagents", words = { "reagenzien" }, label = "Reagenzien" },
	{ key = "food", words = { "essen", "trinken", "proviant" }, label = "Essen und Trinken" },
	{ key = "riding", words = { "reiten", "reitlehrer" }, label = "Reitlehrer" },
}
Find.sugGen = 0

-- Kleinschreibung mit deutschen Umlauten (string.lower laesst Ae Oe Ue stehen), getrimmt
function Find.sugFold(s)
	s = tostring(s or "")
	-- nur ASCII-Grossbuchstaben von Hand: lower() kann je nach Gebietsschema UTF-8-Bytes zerstoeren
	s = s:gsub("[A-Z]", function(c) return string.char(c:byte() + 32) end)
	s = s:gsub("Ä", "ä"):gsub("Ö", "ö"):gsub("Ü", "ü")
	return (s:match("^%s*(.-)%s*$"))
end

-- Alle Questgeber-IDs, einmal gebaut und gemerkt
-- Stufenfenster (1.27.0, Ju: "immer das zu einem Char passt, max 2 Stufen unterhalb"): Quelle, Quest oder Dungeon
-- passt, wenn ihr Bereich lo..hi das Fenster Stufe - SUG_BELOW .. Stufe + SUG_ABOVE beruehrt. Ohne Angabe passt es.
Find.SUG_BELOW, Find.SUG_ABOVE = 2, 3
function Find.sugFits(lo, hi)
	lo, hi = tonumber(lo), tonumber(hi)
	if not lo and not hi then return true end
	lo, hi = lo or hi, hi or lo
	local lvl = (UnitLevel and UnitLevel("player")) or 1
	return hi >= lvl - Find.SUG_BELOW and lo <= lvl + Find.SUG_ABOVE
end

-- Die beste passende Quelle eines Materials: erste von Polestar gereihte, fuehrbare Zeile, deren Gegner zur Stufe
-- passt (Kraeuter, Erz und Haendler haben keine Stufe und passen). -> Zeilennummer, Zeile | nil
function Find.sugItemSource(id)
	local Lk = Polestar and Polestar.Lookup
	if not (Lk and Lk.Sources) then return nil end
	local list = Lk.Sources("item", id)
	if type(list) ~= "table" then return nil end
	for i, row in ipairs(list) do
		if row.guideable and row.available ~= false then
			local npc = row.src and row.src.npc and Polestar.Codex and Polestar.Codex.Npc and Polestar.Codex.Npc(row.src.npc)
			if not npc or Find.sugFits(npc.level, npc.levelMax) then return i, row end
		end
	end
	return nil
end

function Find.sugGivers()
	-- set[npc]: true = vergibt eine Quest, die zur Stufe passt; false = vergibt nur unpassende (neu gebaut bei Stufenwechsel)
	if Find.sugGiverSet and Find.sugGiverLevel == ((UnitLevel and UnitLevel("player")) or 1) then return Find.sugGiverSet end
	local set = {}
	pcall(function()
		if not (Polestar and Polestar.Codex and Polestar.Codex.Each and Polestar.Codex.Quest) then return end
		local ids = {}
		Polestar.Codex.Each("quest", function(id) ids[#ids + 1] = id end)
		for i = 1, #ids do
			local q = Polestar.Codex.Quest(ids[i])
			local npcs = q and q.start and q.start.npc
			if type(npcs) == "table" then
				for _, n in pairs(npcs) do set[n] = set[n] or Find.sugFits(q.level) end
			elseif npcs then
				set[npcs] = set[npcs] or Find.sugFits(q.level)
			end
		end
	end)
	Find.sugGiverSet = set
	Find.sugGiverLevel = (UnitLevel and UnitLevel("player")) or 1
	return set
end

function Find.sugInCombat()
	return (InCombatLockdown and InCombatLockdown()) or (UnitAffectingCombat and UnitAffectingCombat("player")) or false
end

-- Reine Logik: Text -> Liste { group, kind, id, title, sub, known, node, key }, gruppiert und begrenzt
function Find.sugCollect(text)
	local q = Find.sugFold(text)
	local out = {}
	if #q < 3 or Find.sugInCombat() then return out end
	local by = {}
	for _, g in ipairs(Find.SUG_GROUPS) do by[g] = {} end
	local function add(g, e)
		local list = by[g]
		if #list < Find.SUG_PER_GROUP then
			e.group = g
			list[#list + 1] = e
		end
	end
	-- 1. Dienste
	pcall(function()
		if not (Polestar and Polestar.Nav and Polestar.Nav.nearby and Polestar.Nav.nearby.Find) then return end
		for _, sv in ipairs(Find.SUG_SERVICES) do
			local hit = false
			for _, w in ipairs(sv.words) do
				local fw = Find.sugFold(w)
				if fw:sub(1, #q) == q or q:sub(1, #fw) == fw then hit = true break end
			end
			if hit then
				local ok, place, seconds = pcall(Polestar.Nav.nearby.Find, sv.key)
				if ok and place then
					local zone = (Polestar.Compat and Polestar.Compat.GetMapName and Polestar.Compat.GetMapName(place.map)) or ""
					local sub = tostring(place.name or "") .. ", " .. tostring(zone)
					if seconds then sub = sub .. ", etwa " .. math.max(1, math.floor(seconds / 60 + 0.5)) .. " min" end
					add("Orte", { kind = "service", key = sv.key, title = "Nächste Stelle: " .. sv.label, sub = sub })
				end
			end
		end
	end)
	-- 2. Flugpunkte
	pcall(function()
		if not (Polestar and Polestar.Nav and Polestar.Nav.GetTravelData) then return end
		local data = Polestar.Nav.GetTravelData()
		local taxi = data and data.taxi
		if type(taxi) ~= "table" then return end
		local pf = UnitFactionGroup and UnitFactionGroup("player")
		local mask = pf == "Alliance" and 1 or pf == "Horde" and 2 or 3
		local pclass = UnitClass and select(2, UnitClass("player"))
		local known = {}
		pcall(function() known = Polestar.Nav.GetKnownTaxiNodes() or {} end)
		local first, rest = {}, {}
		for _, node in ipairs(taxi) do
			local f = node.faction or 3
			if (f == 3 or f == mask) and (node.class == nil or node.class == pclass) then
				local disp = node.name
				pcall(function()
					if Polestar.Nav.travel and Polestar.Nav.travel.TaxiName then disp = Polestar.Nav.travel.TaxiName(node) or disp end
				end)
				local fd, fe = Find.sugFold(disp), Find.sugFold(node.name)
				if fd:find(q, 1, true) or fe:find(q, 1, true) then
					local isKnown = known[node.id] and true or false
					local e = { kind = "flight", id = node.id, node = node, known = isKnown, title = tostring(disp or node.name),
						sub = isKnown and "bekannt" or "noch nicht entdeckt" }
					if fd:sub(1, #q) == q or fe:sub(1, #q) == q then first[#first + 1] = e else rest[#rest + 1] = e end
				end
			end
		end
		for _, e in ipairs(first) do add("Flugpunkte", e) end
		for _, e in ipairs(rest) do add("Flugpunkte", e) end
	end)
	-- 3. Codex-Suche
	pcall(function()
		if not (Polestar and Polestar.Search and Polestar.Search.Status and Polestar.Search.Query) then return end
		if not Polestar.Search.Status() then return end
		local res = Polestar.Search.Query(tostring(text), { kinds = { npc = true, quest = true, zone = true, instance = true, item = true }, limit = 40, perKind = 10 })
		if type(res) ~= "table" then return end
		local pinfo
		for _, r in ipairs(res) do
			pcall(function()
				local sub = r.subtitle
				if sub == nil and Polestar.Search.Subtitle then sub = Polestar.Search.Subtitle(r) end
				local title = tostring(r.title or "")
				if r.kind == "npc" then
					local rec = Polestar.Codex.Npc(r.id)
					if not rec or type(rec.spawns) ~= "table" or #rec.spawns == 0 then return end
					if rec.rare or rec.elite or rec.boss then return end
					if Polestar.Lookup and Polestar.Lookup.SideOK then
						pinfo = pinfo or (Polestar.Lookup.PlayerInfo and Polestar.Lookup.PlayerInfo())
						if not Polestar.Lookup.SideOK(rec.faction, pinfo) then return end
					end
					local gv = Find.sugGivers()[r.id]
					local giver = gv == true
					local roles = type(rec.roles) == "table" and #rec.roles > 0
					if not (giver or roles) then return end -- auch: vergibt nur Quests, die nicht zur Stufe passen
					local zone = Polestar.Compat.GetMapName(rec.spawns[1].map) or ""
					if rec.subName and rec.subName ~= "" then zone = zone .. " <" .. rec.subName .. ">" end
					add(giver and "Questgeber" or "NPCs", { kind = "npc", id = r.id, title = title, sub = zone })
				elseif r.kind == "quest" then
					if Polestar.Compat.IsQuestCompleted(r.id) then return end
					local qr = Polestar.Codex.Quest and Polestar.Codex.Quest(r.id)
					if qr and not Find.sugFits(qr.level) then return end
					add("Quests", { kind = "quest", id = r.id, title = title, sub = sub or "" })
				elseif r.kind == "zone" then
					add("Gebiete", { kind = "zone", id = r.id, title = title, sub = sub or "" })
				elseif r.kind == "instance" then
					local inst = Polestar.Codex.Instance and Polestar.Codex.Instance(r.id)
					local lv = inst and inst.levels
					if type(lv) == "table" and not Find.sugFits(lv[1], lv[2] or lv[#lv]) then return end
					add("Dungeons", { kind = "instance", id = r.id, title = title, sub = sub or "" })
				elseif r.kind == "item" then
					local class = GetItemInfoInstant and select(6, GetItemInfoInstant(r.id))
					if class == nil and GetItemInfo then class = select(12, GetItemInfo(r.id)) end
					if class == 7 then
						local idx, row = Find.sugItemSource(r.id)
						if not idx then return end -- keine Fundstelle fuer deine Stufe
						local where = row.zone and ("Fundstelle: " .. row.zone) or "beste Fundstelle für deine Stufe"
						local npc = row.src and row.src.npc and Polestar.Codex.Npc(row.src.npc)
						if npc and npc.level then where = where .. " (Stufe " .. Find.levels(npc.level, npc.levelMax) .. ")" end
						add("Berufsmaterial", { kind = "item", id = r.id, index = idx, title = title, sub = where })
					end
				end
			end)
		end
	end)
	for _, g in ipairs(Find.SUG_GROUPS) do
		for _, e in ipairs(by[g]) do
			if #out < Find.SUG_TOTAL then out[#out + 1] = e end
		end
	end
	return out
end

-- Anspringen: je Art der richtige Weg ueber Polestar
function Find.sugGo(e)
	if not e then return end
	local ok, err = pcall(function()
		Find.lockClear("search")
		local k = e.kind
		if k == "service" then
			Polestar.Nav.nearby.Go(e.key)
		elseif k == "flight" then
			local n = e.node
			Polestar.Nav.SetTarget(n.map, n.x, n.y, e.title, n.f, "flightmaster", n.z)
			say("important", "Flugpunkt: " .. e.title .. ".")
		elseif k == "zone" then
			openZone(e.id)
		else
			local ns = Find.ready()
			if not ns then return end
			if k == "npc" then
				local gid, ferr = Find.open(ns, "npc", e.id)
				if gid then return end
				local rec = Polestar.Codex.Npc(e.id)
				local spawns = rec and rec.spawns
				local best
				if type(spawns) == "table" and #spawns > 0 then
					best = spawns[1]
					local pc, px, py = Polestar.Compat.GetPlayerWorldPosition()
					if pc then
						local bd
						for _, s in ipairs(spawns) do
							local c, wx, wy = Polestar.Compat.MapToWorld(s.map, s.x, s.y, s.f)
							if c == pc and wx and wy then
								local d = (wx - px) ^ 2 + (wy - py) ^ 2
								if not bd or d < bd then bd, best = d, s end
							end
						end
					end
				end
				if best then
					Polestar.Nav.SetTarget(best.map, best.x, best.y, e.title, best.f == "e" and "e" or nil, nil, best.z)
				else
					Find.fail(ferr, "NPC-Suche")
				end
			elseif k == "quest" then
				local gid, ferr = Find.open(ns, "quest", e.id)
				if not gid then Find.fail(ferr, "Quest-Suche") end
			elseif k == "item" then
				local gid, ferr = Find.open(ns, "item", e.id, e.index)
				if not gid then Find.fail(ferr, "Material-Suche") end
			elseif k == "instance" then
				local gid, ferr = Find.open(ns, "instance", e.id)
				if not gid then Find.fail(ferr, "Dungeon-Suche") end
			end
		end
	end)
	if not ok then say("error", "Suche ging nicht: " .. tostring(err)) end
end

function Find.sugHide()
	Find.sugGen = Find.sugGen + 1
	Find.sugSel = nil
	if Find.sugFrame then Find.sugFrame:Hide() end
end

-- Zeilen aus dem Pool nehmen
function Find.sugRow(i)
	local f = Find.sugFrame
	f.rows = f.rows or {}
	local r = f.rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, f)
	r:SetHeight(20)
	r:RegisterForClicks("LeftButtonUp")
	r.hl = r:CreateTexture(nil, "HIGHLIGHT")
	r.hl:SetAllPoints()
	r.hl:SetColorTexture(1, 1, 1, 0.12)
	r.sel = r:CreateTexture(nil, "BACKGROUND")
	r.sel:SetAllPoints()
	r.sel:SetColorTexture(0.9, 0.75, 0.2, 0.25)
	r.sel:Hide()
	r.title = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	r.title:SetPoint("LEFT", 6, 0)
	r.title:SetJustifyH("LEFT")
	r.title:SetWordWrap(false)
	r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	r.sub:SetPoint("RIGHT", -6, 0)
	r.sub:SetJustifyH("RIGHT")
	r.sub:SetWordWrap(false)
	r:SetScript("OnClick", function(self, button)
		if button == "LeftButton" and self.entry then
			local e = self.entry
			Find.sugHide()
			if Find.searchBox then Find.searchBox:ClearFocus() end
			Find.sugGo(e)
		end
	end)
	f.rows[i] = r
	return r
end

function Find.sugEnsure()
	if Find.sugFrame then return Find.sugFrame end
	local f = CreateFrame("Frame", "SarevocSoftGuiderSuggest", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	f:SetFrameStrata("DIALOG")
	f:SetWidth(300)
	f:SetPoint("TOPRIGHT", Find.searchBox, "BOTTOMRIGHT", 33, -2) -- rechts, dort steht das Feld fest
	if f.SetBackdrop then
		f:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			tile = true, tileSize = 16, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
		f:SetBackdropColor(0.04, 0.04, 0.07, 0.96)
	end
	f:EnableMouse(true)
	f:Hide()
	f:RegisterEvent("PLAYER_REGEN_DISABLED")
	f:SetScript("OnEvent", function(self) Find.sugHide() end)
	Find.sugFrame = f
	return f
end

-- Liste zeichnen: Kopfzeilen 16 px, Eintraege 20 px
function Find.sugRender(list)
	local f = Find.sugEnsure()
	for _, r in ipairs(f.rows or {}) do r:Hide(); r.entry = nil; r.sel:Hide() end
	f.hdrs = f.hdrs or {}
	for _, h in ipairs(f.hdrs) do h:Hide() end
	Find.sugEntries = {}
	local y, ri, hi, last = -4, 0, 0, nil
	for _, e in ipairs(list) do
		if e.group ~= last then
			last = e.group
			hi = hi + 1
			local h = f.hdrs[hi]
			if not h then
				h = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
				h:SetJustifyH("LEFT")
				f.hdrs[hi] = h
			end
			h:ClearAllPoints()
			h:SetPoint("TOPLEFT", 8, y)
			h:SetText(e.group)
			h:Show()
			y = y - 16
		end
		ri = ri + 1
		local r = Find.sugRow(ri)
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", 4, y)
		r:SetPoint("TOPRIGHT", -4, y)
		r.entry = e
		r.title:SetText(e.title)
		if e.kind == "flight" and e.known then r.title:SetTextColor(0.2, 1, 0.2) else r.title:SetTextColor(1, 1, 1) end
		r.sub:SetText(e.sub or "")
		r.title:SetWidth(0)
		local avail = 284
		local subw = math.min(r.sub:GetStringWidth() or 0, avail * 0.45)
		r.sub:SetWidth(subw)
		r.title:SetWidth(math.max(40, avail - subw - 6))
		r:Show()
		Find.sugEntries[ri] = r
		y = y - 20
	end
	f:SetHeight(-y + 4)
	Find.sugSel = nil
	f:Show()
end

function Find.sugSelect(i)
	local rows = Find.sugEntries or {}
	for n, r in ipairs(rows) do if r.sel then if n == i then r.sel:Show() else r.sel:Hide() end end end
	Find.sugSel = i
end

function Find.sugUpdate(text)
	local ok, err = pcall(function()
		local list = Find.sugCollect(text)
		if #list == 0 then Find.sugHide() return end
		Find.sugRender(list)
	end)
	if not ok then
		Find.sugHide()
		say("error", "Suche ging nicht: " .. tostring(err))
	end
end

function Find.sugAttach(box)
	local oldEnter = box:GetScript("OnEnterPressed")
	local oldEsc = box:GetScript("OnEscapePressed")
	box:SetAltArrowKeyMode(false)
	box:SetScript("OnEnterPressed", function(self)
		local sel = Find.sugSel and Find.sugEntries and Find.sugEntries[Find.sugSel]
		if sel and sel.entry and Find.sugFrame and Find.sugFrame:IsShown() then
			local e = sel.entry
			Find.sugHide()
			self:ClearFocus()
			Find.sugGo(e)
		else
			Find.sugHide()
			if oldEnter then oldEnter(self) end
		end
	end)
	box:SetScript("OnEscapePressed", function(self)
		Find.sugHide()
		if oldEsc then oldEsc(self) else self:ClearFocus() end
	end)
	box:HookScript("OnTextChanged", function(self, userInput)
		if not userInput then return end
		local t = Find.sugFold(self:GetText())
		Find.sugGen = Find.sugGen + 1
		local gen = Find.sugGen
		if #t < 3 then
			if Find.sugFrame then Find.sugFrame:Hide() end
			Find.sugSel = nil
			return
		end
		C_Timer.After(0.25, function()
			if gen ~= Find.sugGen then return end
			local ok, err = pcall(Find.sugUpdate, self:GetText())
			if not ok then say("error", "Suche ging nicht: " .. tostring(err)) end
		end)
	end)
	box:SetScript("OnArrowPressed", function(self, key)
		local n = Find.sugEntries and #Find.sugEntries or 0
		if n == 0 or not (Find.sugFrame and Find.sugFrame:IsShown()) then return end
		local i = Find.sugSel
		if key == "DOWN" then i = (i or 0) + 1; if i > n then i = 1 end
		elseif key == "UP" then i = (i or 2) - 1; if i < 1 then i = n end
		else return end
		Find.sugSelect(i)
	end)
	box:HookScript("OnEditFocusLost", function()
		local gen = Find.sugGen + 1
		Find.sugGen = gen
		C_Timer.After(0.2, function()
			if gen == Find.sugGen and Find.sugFrame then Find.sugFrame:Hide(); Find.sugSel = nil end
		end)
	end)
end
-- SUG-END

-- Das Suchfeld: Stichwort oder freier Text. Jeder Fehler bleibt im pcall und kommt als deutsche Zeile in den Chat.
local function runSearch(text)
	local orig = tostring(text or ""):match("^%s*(.-)%s*$")
	local word = orig:lower()
	if word == "" then return end
	Find.lockClear("search")
	local kind = Find.WORDS[word]
	local ok, err = pcall(function()
		if kind == "flight" or kind == "inn" then Find.service(kind)
		elseif kind == "gear" then Find.gear()
		elseif kind == "skin" then Find.skin()
		elseif kind == "gold" then Find.gold()
		elseif kind == "level" then Find.level()
		elseif kind == "class" then Find.class()
		elseif kind == "herb" or kind == "ore" or kind == "fish" then Find.gather(kind)
		elseif kind == "cloth" then Find.cloth()
		elseif kind == "party" then Find.party()
		elseif kind == "ammo" then Find.ammo()
		elseif kind == "petfood" then Find.petFood()
		elseif kind == "tame" then Find.tame()
		else
			local ns = Find.ready()
			if not ns then return end
			Find.freeStock(ns, orig)
			if ns.Lookup.Show then ns.Lookup.Show(orig) else say("error", "Polestars Suche fehlt.") end
		end
	end)
	if not ok then say("error", "Suche ging nicht: " .. tostring(err)) end
end

-- Knopfflaechen durchscheinend (1.2.1): nur die Bilder des Knopfs (Rahmen, Flaeche, gedrueckt, gesperrt) bekommen
-- diese Deckkraft; die Schrift und das Aufleuchten unter der Maus bleiben voll. 1 = wie Polestar, 0 = unsichtbar.
Find.BUTTON_ALPHA = 0.6
function Find.softButton(btn)
	local hi = btn.GetHighlightTexture and btn:GetHighlightTexture()
	for _, r in ipairs({ btn:GetRegions() }) do
		if r ~= hi and r.GetObjectType and r:GetObjectType() == "Texture" then r:SetAlpha(Find.BUTTON_ALPHA) end
	end
	return btn
end

local function makeBar()
	local gf = _G.PolestarGuideFrame
	if bar or not gf then return bar ~= nil end
	bar = CreateFrame("Frame", "SarevocSoftGuiderBar", gf)
	bar:SetSize(318, 106)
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
		Find.lockClear("reload")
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
	local n = Find.softButton(CreateFrame("Button", nil, bar, "UIPanelButtonTemplate"))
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
	local b = Find.softButton(CreateFrame("Button", nil, bar, "UIPanelButtonTemplate"))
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
		local btn = Find.softButton(CreateFrame("Button", nil, bar, "UIPanelButtonTemplate"))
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
	-- Dritte Reihe: bis zu 10 Symbolknoepfe, y = -49 bis -75; passen mehr, folgt darunter eine zweite Reihe (y = -79, dann rutschen Suchfeld und Fragezeichen um 30 px). Vierte Reihe: Suchfeld mit Fragezeichen, 7 px tiefer
	-- (1.2.1). Der linke Rand der Eingabebox ragt 5 px ueber den Rahmen, darum steht sie 5 px weiter rechts als die Symbole
	-- darueber; das Fragezeichen schliesst rechts bei x = 318 ab, wie die volle Reihe. Links daneben steht die Figur fuer
	-- die Ausruestung (x = 0 bis 48, y = -49 bis -105); die Lage setzt Find.iconsRefresh.
	Find.makeRow(bar)
	local box = CreateFrame("EditBox", "SarevocSoftGuiderSearch", bar, "InputBoxTemplate")
	box:SetSize(262, 20)
	box:SetPoint("TOPLEFT", 27, -82)
	Find.barFrame, Find.searchBox = bar, box
	box:SetAutoFocus(false)
	box:SetMaxLetters(60)
	box:SetScript("OnEnterPressed", function(self)
		runSearch(self:GetText())
		self:ClearFocus()
	end)
	box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	do local okA, errA = pcall(Find.sugAttach, box); if not okA then say("error", "Suche ging nicht: " .. tostring(errA)) end end
	box:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Suchen: Wort eingeben und Enter drücken")
		GameTooltip:Show()
	end)
	box:SetScript("OnLeave", GameTooltip_Hide)
	local help = Find.softButton(CreateFrame("Button", nil, bar, "UIPanelButtonTemplate"))
	help:SetSize(22, 22)
	help:SetPoint("TOPLEFT", 296, -81)
	Find.helpBtn = help
	help:SetText("?")
	help:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Suchwörter")
		GameTooltip:AddLine("flug - nächster Flugmeister", 1, 1, 1)
		GameTooltip:AddLine("gasthaus - nächstes Gasthaus", 1, 1, 1)
		GameTooltip:AddLine("gear - Quest mit Ausrüstungs-Upgrade", 1, 1, 1)
		GameTooltip:AddLine("leder - bestes Kürschner-Gebiet", 1, 1, 1)
		GameTooltip:AddLine("gold - beste Beute für deine Stufe", 1, 1, 1)
		GameTooltip:AddLine("leveln - bestes Gebiet zum Leveln", 1, 1, 1)
		GameTooltip:AddLine("klasse - offene Klassenquests", 1, 1, 1)
		GameTooltip:AddLine("kräuter, erz, fisch - Fundstellen im Gebiet", 1, 1, 1)
		GameTooltip:AddLine("stoff - Mobs mit Stoffdrops", 1, 1, 1)
		GameTooltip:AddLine("gruppe - zu einem Gruppenmitglied", 1, 1, 1)
		GameTooltip:AddLine("munition, futter, zähmen - für Jäger", 1, 1, 1)
		GameTooltip:AddLine("ab 3 Buchstaben - Vorschläge: Orte, Flugpunkte, Questgeber, Quests, Berufsmaterial, Gebiete, Dungeons", 1, 1, 1, true)
		GameTooltip:AddLine("alles andere - Polestar-Suche", 1, 1, 1)
		GameTooltip:AddLine("Ein gewählter Weg bleibt fest, bis du dort bist oder einen anderen Knopf drückst.", 0.7, 0.7, 0.7, true)
		GameTooltip:Show()
	end)
	help:SetScript("OnLeave", GameTooltip_Hide)
	bar:SetShown(S().showBar and true or false)
	refreshModeButtons()
	Find.iconsRefresh()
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
		local waitPre = d.prequest and not focus.prequestOn()
		local waitHand = d.handin and not Hand.on() -- Polestar holt den Runden-Reiter erst einige Sekunden nach dem Einloggen zurueck
		if ((waitPre or waitHand) or (not d.recheck and not dungeonOn() and not playedZone())) and tries < 15 then
			C_Timer.After(2, tidy)
			return
		end
		if waitPre then d.prequest = nil end -- Reiter kam nicht zurueck: Modus aufgeben
		if waitHand then d.handin = nil end -- ebenso die Abgaberunde
		tidyAtLogin()
		-- Neu-laden-Knopf: nach dem Neuladen das Gebiet neu pruefen.
		if dungeonOn() or focus.prequestOn() or Hand.on() then
			d.recheck = nil
		elseif d.recheck then
			d.recheck = nil
			C_Timer.After(1, checkZone)
		else
			closeForPlayed()
		end
		Find.tabStart()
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
	if b and not Find.locked() then E.SelectTab(b) end -- fester Weg: nicht zurueckspringen
	focus.gid, focus.quest, focus.back = nil, nil, nil
	db().focusTab = nil
end

local function focusQuest(questId)
	if not S().questieFocus then return end
	local ns = Polestar
	if type(questId) ~= "number" or not (ns and ns.Lookup and ns.Lookup.Guide and ns.Engine and ns.Engine.GetTabs) then return end
	if questId == focus.quest then return end
	if Find.locked() then return end -- fester Weg: der Questie-Fokus oeffnet keinen Reiter daneben
	local tabs, active = ns.Engine.GetTabs()
	local cur = tabs[active] and tabs[active].guideId
	if cur and cur ~= focus.gid then focus.back = cur end
	if focus.gid then
		local i = focus.own and tabIndexOf(focus.gid)
		if i then ns.Engine.CloseTab(i, true) end
		focus.gid, focus.quest = nil, nil
	end
	-- Ein Reiter, der schon offen war, bleibt nach dem Fokus offen. Ausser dem eigenen von vor dem /reload (focusTab).
	local had = {}
	for _, t in ipairs(ns.Engine.GetTabs()) do had[t.guideId] = true end
	local gid, err = ns.Lookup.Guide("quest", questId)
	if gid then
		focus.gid, focus.quest, focus.own = gid, questId, not had[gid] or db().focusTab == gid
		db().focusTab = focus.own and gid or nil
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
	Find.iconsRefresh()
	if Find.Menu.marksRefresh then Find.Menu.marksRefresh() end -- Zeichen.lua
	if Find.Menu.chanRefresh then Find.Menu.chanRefresh() end -- Chat.lua
	if Find.Menu.textRefresh then Find.Menu.textRefresh() end -- Texte.lua
	if Find.Menu.notesRefresh then Find.Menu.notesRefresh() end -- Melder.lua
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
	{ key = "closeTabs", label = "Reiter automatisch schließen",
		tip = "Fertige Guides gehen von selbst zu, und neben dem aktiven Reiter bleibt höchstens einer offen. Bei einem neuen Gebiet oder Dungeon gehen die anderen Reiter gleich zu. In Polestar stehen sie unter Zuletzt geschlossen.",
		rec = "an" },
	{ key = "keepRoute", label = "Levelroute dabei behalten",
		tip = "Beim Schließen der Reiter bleibt die Levelroute zusätzlich offen.", rec = "aus" },
	{ key = "tidyLogin", label = "Doppelte Reiter beim Einloggen schließen",
		tip = "Schließt beim Einloggen doppelte Gebiet-Reiter.", rec = "an" },
	{ key = "rememberDropped", label = "Abgebrochene Quests merken",
		tip = "Abgebrochene Quests werden nicht wieder vorgeschlagen.", rec = "an" },
	{ key = "rememberRepeat", label = "Erledigte Wiederholbare merken",
		tip = "Abgegebene wiederholbare Quests werden nicht wieder vorgeschlagen.", rec = "an" },
	{ key = "questieFocus", label = "Questie-Fokus führt Polestar",
		tip = "Fokussierst du eine Quest in Questie, führt Polestar zu genau dieser Quest.", rec = "an" },
	{ key = "questChat", label = "Quest per Doppelklick in den Chat",
		tip = "Doppelklickst du in Questies Liste auf eine Quest, schreibt der SoftGuider sie als Link in den Kanal, in den auch deine nächste Nachricht ginge. Ein einfacher Klick tut weiter, was in Questie eingestellt ist; öffnet er die Karte, erscheint sie einen Augenblick später.",
		rec = "an" },
	{ key = "showBar", label = "Knopfleiste anzeigen",
		tip = "Zeigt die Knopfleiste unter dem Polestar-Fenster (samt Neu-laden-Knopf).", rec = "an" },
	{ key = "markBar", label = "Zeichen und Pings anzeigen",
		tip = "Zeigt eine eigene Leiste mit den acht Zielmarkierungen und den vier Pings, nur die Symbole ohne Hintergrund. Zum Verschieben erscheint links ein Griff, sobald die Maus auf der Leiste ist; ein Rechtsklick darauf öffnet ihre Einstellungen. Gesetzte Zeichen stehen groß über dem Gegner.", rec = "an" },
	{ key = "chanBar", label = "Kanalknöpfe am Chatfenster",
		tip = "Zeigt am Chatfenster kleine Knöpfe für Sagen, Gruppe, Schlachtzug, Gilde, Flüstern und deine nummerierten Kanäle, jeden in der Farbe seines Kanals. Ein Klick stellt das Eingabefeld um und öffnet es. Betrittst du eine Gruppe, geht deine nächste Nachricht dorthin, nach dem Verlassen wieder ins Sagen. Mit Rechtsklick auf einen Knopf wählst du aus, welche Knöpfe da sind, ob sie unten links oder oben rechts stehen, wie durchsichtig ihr Hintergrund ist und ob der Kanal mit der Gruppe wechselt.",
		rec = "an" },
	{ key = "textBar", label = "Emote- und Textknöpfe am Chatfenster",
		tip = "Zeigt oben am Chatfenster rechts neben den Reitern bis zu 12 kleine Bilder. Ein Klick sendet das Emote oder den Text dahinter; unter der Maus steht, was und wohin. Rechtsklick auf ein Bild oder \"Bilder und Texte festlegen\" weiter unten: Bild und Text selbst wählen.",
		rec = "an" },
	{ key = "ahRead", label = "Preise im Auktionshaus lesen",
		tip = "Öffnest du das Auktionshaus, liest der SoftGuider im Hintergrund einmal alle Angebote, höchstens alle 15 Minuten. Er hält an, sobald du selbst suchst, kaufst oder verkaufst. Mit den Preisen rechnen der Tooltip, das Beutefenster, die Liste \"Beste Beute\" und die beiden Meldungen.",
		rec = "an" },
	{ key = "ahTip", label = "Händler oder Auktionshaus im Tooltip",
		tip = "Zeigt an jedem Gegenstand, was der Händler zahlt, was im Auktionshaus nach der Gebühr übrig bleibt und was mehr bringt: in der Tasche, bei der Beute, beim Würfeln und bei Links im Chat.",
		rec = "an" },
	{ key = "prequestZone", label = "Dungeon-Vorquests im Gebiet zeigen",
		tip = "Der Gebiet-Reiter nimmt offene Vorquests für Dungeons deiner Stufe mit, deren Geber hier steht - auch über der üblichen Stufengrenze. Erledigt markierte Dungeons zählen nicht.",
		rec = "an" },
	{ key = "specAuto", label = "Spezialisierung automatisch erkennen",
		tip = "Polestar bewertet Ausrüstung und wählt Talente nach dem Talentbaum mit den meisten Punkten. Einmal je Charakter und Profil auf 'automatisch' gestellt, danach folgt Polestar selbst jeder Änderung. Wählst du danach in Polestar selbst etwas, bleibt das stehen.",
		rec = "an" },
	{ key = "lootNote", label = "Wertvolle Beute melden",
		tip = "Findest du etwas, das nach der Gebühr mindestens 1 Gold einbringt, erscheint oben eine große Meldung und eine Zeile im Chat; in der Gruppe schon beim Auswürfeln. Die Grenze und den Platz stellst du weiter unten bei \"Meldungen\" ein.",
		rec = "an" },
	{ key = "farmNote", label = "Lohnende Gegner melden",
		tip = "Kommst du an einem Gegner vorbei, der viel mehr einbringt als auf deiner Stufe üblich, erscheint oben eine Meldung. Dieselbe Art meldet er erst wieder, wenn du ihr 15 Minuten lang nicht begegnet bist; in Dungeons bleibt er still. Grenze und Platz: weiter unten bei \"Meldungen\".",
		rec = "an" },
	-- Steht mit Absicht zuletzt: Darunter folgt die Quellenangabe.
	{ key = "ahNet", label = "Preise aus dem Netz übernehmen",
		tip = "Das kleine Programm SoftGuider Preisholer holt die Preise des Auktionshauses auf deinen PC, stündlich, solange WoW läuft. Der SoftGuider übernimmt sie beim Einloggen und danach beim Spielen von selbst, ohne dass du zum Auktionshaus gehst. Das Programm liegt mit im Download des SoftGuiders, im Ordner SoftGuider-Preisholer.",
		rec = "an" },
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

-- Installierte Fassung aus dem TOC (1.16.0) fuer die Zeile unter dem Titel der Einstellungsseite. Ohne Angabe oder
-- bei einem Fehler nil: dann bleibt die Zeile weg.
function Bloecke.versionText()
	local ok, v = pcall(function()
		local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
		return get and get("SarevocSoftGuider", "Version")
	end)
	if ok and type(v) == "string" and v ~= "" then return "Version " .. v end
	return nil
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
		return cb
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
	-- Darunter grau die installierte Fassung; der Platz bis zur ersten Ueberschrift reicht dafuer.
	local ver = Bloecke.versionText()
	if ver then label(ver, 8, y - 22, 300, "GameFontDisable") end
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
	local half = math.floor(#GENERAL / 2) -- bei ungerader Zahl steht rechts eine mehr
	for i, g in ipairs(GENERAL) do
		local right = i > half
		local x = right and 350 or 8
		local gy = y - ((right and i - half - 1 or i - 1) * ROWH)
		local tip = { title = g.label, text = g.tip, rec = g.rec }
		local hit = hitFrame(x, gy, 330, tip)
		label(g.label, x + 28, gy - 8, 295)
		makeCheck(hit, x, gy - 1, function() return S()[g.key] end, function(v)
			S()[g.key] = v
			settingsChanged()
		end, tip)
	end
	-- Die Quelle der Preise zu nennen ist die Bedingung dafuer, sie zu benutzen
	y = y - (#GENERAL - half) * ROWH
	label(Find.P and Find.P.CREDIT or "", 378, y + 2, 318, "GameFontDisableSmall")
	y = y - 14
	local chatTip = CHAT_TIP
	hitFrame(0, y, 690, chatTip)
	label("Chatmeldungen", 8, y - 8, 260)
	makeDrop(COLX[1], y, CHAT_ITEMS, function() return S().chat end, function(v)
		S().chat = v
		settingsChanged()
	end, chatTip)
	y = y - ROWH
	label("Emote- und Textknöpfe", 8, y - 8, 260)
	local texts = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
	texts:SetSize(230, 24)
	texts:SetPoint("TOPLEFT", content, "TOPLEFT", COLX[1], y - 2)
	texts:SetText("Bilder und Texte festlegen ...")
	texts:SetScript("OnClick", function() Find.Menu.openTexts() end)
	y = y - ROWH
	label("Meldungen", 8, y - 8, 260)
	local notes = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
	notes:SetSize(230, 24)
	notes:SetPoint("TOPLEFT", content, "TOPLEFT", COLX[1], y - 2)
	notes:SetText("Grenzen und Platz festlegen ...")
	notes:SetScript("OnClick", function()
		-- Sonst verdeckt sie die Muster. Wer noch etwas zu uebernehmen hat, behaelt sie: Beim Ausblenden ginge es verloren.
		if not InCombatLockdown() and not SettingsPanel:HasUnappliedSettings() then HideUIPanel(SettingsPanel) end
		Find.Menu.openNotes()
	end)
	y = y - ROWH - 12

	-- Knopfzeile: gilt je Charakter (SarevocSoftGuiderCharDB.iconBar), nicht fuer das Konto.
	label("Knopfzeile (dieser Charakter)", 8, y, 400, "GameFontNormal")
	y = y - 24
	local autoTip = { title = "Automatisch nach Klasse und Berufen",
		text = "Die Knopfzeile unter dem Polestar-Fenster zeigt bis zu 10 Knöpfe je Reihe; was nicht in die erste Reihe passt, steht in einer zweiten Reihe darunter. Die Ausrüstung steht als große Figur links daneben. Die Knöpfe: Meiste Erfahrung, Flugmeister (öffnet ein Menü mit dem nächsten Flugmeister und allen Flugpunkten, die dir noch fehlen), Gasthaus, Ausrüstung und Klassenquest immer, Leder, Kräuter, Erz und Fischschwärme, wenn dieser Charakter den Beruf hat, Stoff (öffnet ein Menü: Stoff-Mobs im Gebiet und je Beruf der nächste Lehrer und Verkäufer für den Bedarf) bei jedem Beruf, und zuletzt Gold, solange Platz ist. Ganz hinten steht immer der Knopf zum angewählten Gruppenmitglied. Ausgeschaltet wählst du die Knöpfe selbst.",
		rec = "an" }
	local autoHit = hitFrame(0, y, 690, autoTip)
	label("Automatisch nach Klasse und Berufen", 36, y - 8, 400)
	makeCheck(autoHit, 8, y - 1, function() return Find.cfg().auto end, function(v)
		Find.setAuto(v)
		refreshAll()
		Find.iconsRefresh()
	end, autoTip)
	y = y - ROWH
	label("Erweitert:", 8, y, 200, "GameFontNormal")
	y = y - 24
	local boxes = {}
	for i, b in ipairs(Find.BTN) do
		if b.always then break end -- das rote X steht zuletzt und laesst sich nicht abwaehlen
		local right = i > 8
		local x = right and 350 or 8
		local by = y - ((right and i - 9 or i - 1) * ROWH)
		local tip = { title = Find.btnTitle(b), text = b.tip }
		local hit = hitFrame(x, by, 330, tip)
		local lab = label(Find.btnTitle(b), x + 28, by - 8, 295)
		local cb = makeCheck(hit, x, by - 1, function()
			local c = Find.cfg()
			if c.auto then
				local r1, r2, side = Find.autoList()
				for _, s in ipairs(r1) do
					if s == b then return true end
				end
				for _, s in ipairs(r2) do
					if s == b then return true end
				end
				return b == side
			end
			return c.on[b.key]
		end, function(v)
			local c = Find.cfg()
			if c.auto then refreshAll(); return end
			if v and not c.on[b.key] and Find.countOn() >= 20 then
				say("error", "Höchstens 20 Knöpfe.")
				refreshAll()
				return
			end
			c.on[b.key] = v or nil
			Find.iconsRefresh()
		end, tip)
		boxes[#boxes + 1] = { cb = cb, lab = lab, b = b }
	end
	refreshers[#refreshers + 1] = function()
		local auto = Find.cfg().auto
		for _, e in ipairs(boxes) do
			e.lab:SetText(Find.btnTitle(e.b))
			if auto then
				e.cb:Disable()
				e.lab:SetTextColor(0.5, 0.5, 0.5)
			else
				e.cb:Enable()
				e.lab:SetTextColor(1, 1, 1)
			end
		end
	end
	y = y - 8 * ROWH - 12

	local reset = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
	reset:SetSize(190, 24)
	reset:SetPoint("TOPLEFT", content, "TOPLEFT", 8, y)
	reset:SetText("Empfohlene Einstellungen")
	reset:SetScript("OnClick", function()
		local acc = acct()
		acc.settings = copyOf(DEFAULTS)
		acc.setup = {}
		if type(SarevocSoftGuiderCharDB) == "table" then SarevocSoftGuiderCharDB.iconBar = nil end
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
			if not (E and E.GetTabs and E.ReloadTab and Lk and Lk.BuildGuide and ns.RegisterGuide) then return end
			-- Offene Reiter sammeln: der Gebiet-Reiter des gespielten Gebiets und Vorquest-Reiter.
			local zoneGid = map and ("lookup/sgzone/" .. map) or nil
			local todo = {}
			for _, t in ipairs(E.GetTabs()) do
				local gid = t.guideId
				if type(gid) == "string" then
					local arg = gid:match("^lookup/sgprequest/(.+)$")
					if gid == "lookup/sgfind/class" then
						todo[#todo + 1] = { gid = gid, kind = "sgfind", arg = "class" }
					elseif gid == zoneGid then
						todo[#todo + 1] = { gid = gid, kind = "sgzone", arg = map }
					elseif arg then
						todo[#todo + 1] = { gid = gid, kind = "sgprequest", arg = arg }
					end
				end
			end
			for _, t in ipairs(todo) do
				local def = Lk.BuildGuide(t.kind, t.arg)
				if type(def) == "table" and def.id == t.gid and ns.RegisterGuide(def) then E.ReloadTab(t.gid) end
			end
		end)
		if not ok then say("error", "Gebiet-Reiter nicht neu gebaut: " .. tostring(err)) end
	end
	C_Timer.After(2, run)
end

---------------------------------------------------------------------------
-- REITER AUFRAEUMEN (seit 1.32.0, Ju: "abgeschlossene Guides auch schliessen", "maximal ein Reiter und ein weiterer"):
-- Nennt Polestar einen Guide fertig, geht sein Reiter nach Find.TAB_WAIT Sekunden zu; danach bleiben hoechstens
-- Find.TAB_MAX Reiter offen. Haengt an S().closeTabs. Gearbeitet wird nie in einer Meldung von Polestar, sondern kurz
-- danach (Find.tabPass) und nicht im Kampf. Geschlossen wird nicht leise: Zuletzt geschlossen holt jeden zurueck.
---------------------------------------------------------------------------
Find.TAB_MAX = 2
Find.TAB_WAIT = 4 -- vorher endet der Questie-Fokus (1 s), plant die Abgaberunde neu (1,5 s), baut refreshZoneTab neu (2 s)
-- Nur fuer diese Sitzung, je Reiter-Kennung: since = seit wann fertig, live = war noch etwas zu tun, used = Reihenfolge
-- des Anwaehlens (hoeher = spaeter), asked = Polestar hat schon nach dem naechsten Guide gefragt, said = wann "Am Ziel"
-- im Chat stand (Find.tabArrived).
Find.tabs = { since = {}, live = {}, used = {}, asked = {}, said = {}, n = 0 }

-- Stand aus Polestars Reiterliste merken. true, wenn es etwas aufzuraeumen geben kann.
function Find.tabNote(list, active)
	local T, open, work = Find.tabs, {}, #list > Find.TAB_MAX
	for _, t in ipairs(list) do
		local gid = t.guideId
		open[gid] = true
		if not T.used[gid] then T.n = T.n + 1; T.used[gid] = T.n end
		if t.complete then
			T.since[gid] = T.since[gid] or GetTime()
			work = true
		else
			T.since[gid], T.asked[gid], T.live[gid] = nil, nil, true
		end
	end
	if list[active] then T.n = T.n + 1; T.used[list[active].guideId] = T.n end
	for gid in pairs(T.used) do
		if not open[gid] then T.used[gid], T.since[gid], T.asked[gid], T.live[gid], T.said[gid] = nil, nil, nil, nil, nil end
	end
	return work
end

-- Bietet Polestar nach diesem Guide einen weiteren an (Levelroute), der noch nicht offen ist?
function Find.tabNext(gid)
	local E = Polestar.Engine
	local ok, id = pcall(E.NextGuide, gid)
	if ok and id then
		local okS, state = pcall(E.GetGuideState, id)
		return okS and state ~= nil and not Find.lockTab(id)
	end
	local okC, choice = pcall(E.GetRouteChoice, gid)
	return okC and type(choice) == "table"
end

-- Darf dieser fertige Reiter zu? front: er ist gerade der aktive.
function Find.tabDone(t, front)
	local ns, T, gid = Polestar, Find.tabs, t.guideId
	if not t.complete then return false end
	-- War er beim Oeffnen schon fertig, sieht der Spieler ihn sich an - ausser bei einem Ziel, an dem er schon steht.
	if front and not (T.live[gid] or T.said[gid]) then return false end
	if gid == Hand.GID and Hand.job then return false end -- die Abgaberunde rechnet gerade ihre naechste Strecke
	if ns.Free and ns.Free.IsGuide and ns.Free.IsGuide(gid) then return false end -- freier Modus: ein Modus, kein Guide
	-- "started" heisst hier: nur durch weggeklickte Schritte leer, Polestar bietet das Zurueckholen an.
	local ok, state = pcall(ns.Engine.GetGuideState, gid)
	if not (ok and (state == "done" or state == "passed")) then return false end
	if not T.asked[gid] and Find.tabNext(gid) then return false end -- sonst kaeme die Frage nach dem naechsten Guide nie
	-- Polestars Einsammel-Reiter eines Dungeons traegt nach dem Lauf den Knopf zum Abgeben.
	local keys = gid:match("^lookup/pickups?/(.+)$")
	if keys then
		local okP, open = pcall(function()
			for key in keys:gmatch("[^,]+") do
				local p = ns.Dungeons.HandinPlan(key)
				if p and #p.hand + #p.unfinished + #p.inside + #p.unplaced > 0 then return true end
			end
		end)
		if okP and open then return false end
	end
	return true
end

-- Vorrang beim Offenbleiben: was der SoftGuider gerade fuehrt, vor allem anderen.
function Find.tabRank(gid)
	local d = db()
	if type(d.lock) == "table" and d.lock.gid == gid then return 4 end
	if gid == Hand.GID and Hand.state() then return 3 end
	if gid == focus.prequestGid() then return 2 end
	local z = zoneOfGuide(gid)
	return z and z == d.playing and 1 or 0
end

-- Nummer des Reiters, der neben dem aktiven bleibt: nach Vorrang, sonst der zuletzt benutzte. only: nur solche.
function Find.tabBest(tabs, active, only)
	local best, top
	for i, t in ipairs(tabs) do
		if i ~= active and (not only or only(t.guideId)) then
			local v = Find.tabRank(t.guideId) * 1e6 + (Find.tabs.used[t.guideId] or 0)
			if not top or v > top then best, top = i, v end
		end
	end
	return best
end

-- Der Reiter geht gleich zu: was im SoftGuider an ihm haengt, endet mit ihm. done: fertig, nicht nur verdraengt.
function Find.tabEnded(gid, done)
	local d = db()
	if type(d.lock) == "table" and d.lock.gid == gid then Find.lockClear("tab", true) end
	if gid == Hand.GID then Hand.stop(false) end
	if done and gid == focus.prequestGid() then d.prequest = nil end -- sonst gilt der Modus wieder, wenn du ihn zurueckholst
	if gid == focus.gid then focus.gid, focus.quest, focus.own, focus.back = nil, nil, nil, nil end
	if gid == d.focusTab then d.focusTab = nil end
	if done and d.playing and gid == "lookup/sgzone/" .. d.playing then d.playing = nil end
end

-- Ein Durchgang. Gibt zurueck, in wie vielen Sekunden noch einmal nachzusehen ist, sonst nil.
function Find.tabPass()
	local ns, T = Polestar, Find.tabs
	local E, UI = ns and ns.Engine, ns and ns.UI
	if not (S().closeTabs and E and E.GetTabs and E.CloseTab and E.SelectTab) then return nil end
	if InCombatLockdown and InCombatLockdown() then return 2 end
	if refreshDue then return 1 end -- der Gebiet-Reiter wird gleich neu gebaut und ist dann vielleicht nicht mehr fertig
	local tabs, active = E.GetTabs()
	if not Find.tabNote(tabs, active) then return nil end
	-- Fragt Polestar gerade nach dem naechsten Guide, bleibt alles, wie es ist, bis das Fenster zu ist.
	local GE, RC = UI and UI.GuideEnd, UI and UI.RouteChoice
	if GE and GE.IsShown and GE.IsShown() or RC and RC.IsShown and RC.IsShown() then
		if tabs[active] then T.asked[tabs[active].guideId] = true end
		return 2
	end
	-- 1. Fertige zu, der aktive zuletzt.
	local names, zone, again = {}, false, nil
	for _ = 1, 6 do
		local pick
		for i, t in ipairs(tabs) do
			if Find.tabDone(t, i == active) then
				local left = Find.TAB_WAIT - (GetTime() - T.since[t.guideId])
				if left > 0 then again = math.min(again or left, left)
				elseif not pick or pick == active then pick = i end
			end
		end
		if not pick then break end
		local gid, title = tabs[pick].guideId, tabs[pick].title
		local said = T.said[gid] and GetTime() - T.said[gid] < 60 -- "Am Ziel" steht gerade erst im Chat, das genuegt
		Find.tabEnded(gid, true)
		if pick == active then -- erst den bleibenden nach vorn, dann springt die Fuehrung nur einmal
			local i = Find.tabBest(tabs, active)
			if i then pcall(E.SelectTab, i) end -- (ein fester Weg geht in tabBest vor, sein Haken greift also nicht)
		end
		E.CloseTab(Find.lockTab(gid) or pick, false)
		if Find.lockTab(gid) then break end
		if not said then
			names[#names + 1] = title or gid
			zone = zone or gid:sub(1, 14) == "lookup/sgzone/"
		end
		tabs, active = E.GetTabs()
		Find.tabNote(tabs, active)
	end
	if #names > 0 then
		say("important", "Fertig: " .. table.concat(names, ", ") .. (#names == 1 and ". Der Reiter ist zu." or ". Die Reiter sind zu.")
			.. (zone and " Für das nächste Gebiet drück Gebiet prüfen." or ""))
	end
	if again then return again end -- gleich geht noch einer zu: erst dann zaehlen
	-- 2. Hoechstens zwei: der aktive und einer daneben.
	if #tabs <= Find.TAB_MAX or not tabs[active] then return nil end
	local keep = { [active] = true }
	local best = Find.tabBest(tabs, active)
	keep[best] = true
	if S().keepRoute then -- Levelroute dabei behalten: sie bleibt zusaetzlich
		local function route(gid) return gid:sub(1, 7) ~= "lookup/" end
		if not (route(tabs[active].guideId) or route(tabs[best].guideId)) then
			local r = Find.tabBest(tabs, active, route)
			if r then keep[r] = true end
		end
	end
	for i = #tabs, 1, -1 do
		if not keep[i] then
			Find.tabEnded(tabs[i].guideId, false)
			E.CloseTab(i, false)
			say("all", "Höchstens zwei Reiter: " .. tostring(tabs[i].title) .. " geschlossen (Polestar: Zuletzt geschlossen).")
		end
	end
	return nil
end

-- Einen Durchgang bestellen; steht schon einer an, genuegt der.
function Find.tabSoon(sec)
	local T = Find.tabs
	if T.due then return end
	T.due = true
	C_Timer.After(sec, function()
		T.due = false
		local ok, again = pcall(Find.tabPass)
		if ok then
			if again then Find.tabSoon(again) end
		elseif not T.failed then
			T.failed = true -- einmal je Sitzung genuegt
			say("error", "Reiter aufräumen: " .. tostring(again))
		end
	end)
end

-- Der feste Weg meldet "Am Ziel": sein Reiter darf zu, sobald Polestar ihn fertig nennt.
function Find.tabArrived(gid)
	Find.tabs.said[gid] = GetTime()
	Find.tabSoon(Find.TAB_WAIT)
end

-- Nach dem Einloggen, sobald Polestar seine Reiter zurueckgeholt hat: zuhoeren und einmal aufraeumen.
function Find.tabStart()
	local ns, T = Polestar, Find.tabs
	if T.on or not (ns and ns.On and ns.Engine and ns.Engine.GetTabs) then return end
	T.on = true
	ns.On("TABS_CHANGED", function(list, active)
		if type(list) == "table" and Find.tabNote(list, active) then Find.tabSoon(1) end
	end)
	ns.On("GUIDE_END", function(gid) -- im Hintergrund fertig: Polestar fragt erst, wenn der Reiter vorn ist
		local i, active = Find.lockTab(gid)
		if i and i == active then T.asked[gid] = true end
	end)
	ns.On("ROUTE_CHOICE", function(gid) if gid then T.asked[gid] = true end end)
	local tabs, active = ns.Engine.GetTabs()
	for _, t in ipairs(tabs) do -- von vorher liegen geblieben: auch der aktive darf zu
		T.live[t.guideId] = true
		-- Nach einer Levelroute fragt Polestar nur einmal je Charakter; das war dann schon.
		if ns.Engine.GuideEnded and ns.Engine.GuideEnded(t.guideId) then T.asked[t.guideId] = true end
	end
	if Find.tabNote(tabs, active) then Find.tabSoon(5) end
end
-- REITER AUFRAEUMEN END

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

---------------------------------------------------------------------------
-- Navi-Protokoll (1.25.0): schreibt jedes Ziel, das Polestars Pfeil bekommt, still in SarevocSoftGuiderDB.navlog
-- (die letzten Find.NAVI_MAX), mit Gebiet des Ziels, Standort des Spielers und der Pruefung, in welchem Gebiet die
-- Koordinate wirklich liegt. Liegt sie woanders, eine Chatzeile (nicht im Kampf). Angemeldet ueber
-- Polestar.Nav.RegisterModule (OnTarget). Nur lesen, an Polestar wird nichts geaendert.
---------------------------------------------------------------------------
Find.NAVI_MAX = 30

-- Die Zone (mapType 3), zu der eine Karte gehoert; Unterkarten (Hoehlen, Stadtteile) steigen auf.
function Find.naviZoneOf(map)
	if not (map and C_Map and C_Map.GetMapInfo) then return map end
	for _ = 1, 12 do
		local info = C_Map.GetMapInfo(map)
		if not info or (info.mapType or 3) <= 3 or not info.parentMapID or info.parentMapID == 0 then break end
		map = info.parentMapID
	end
	return map
end

-- In welcher Zone liegt der Punkt (map, x, y in 0..100, f) wirklich? Ueber Weltkoordinaten auf die Kontinentkarte und
-- dort C_Map.GetMapInfoAtPosition. Gibt die Zone oder nil (nicht pruefbar).
function Find.naviZoneAt(map, x, y, f)
	local K = Polestar and Polestar.Compat
	if not (K and K.MapToWorld and K.WorldToMap and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfoAtPosition) then return nil end
	local zone = Find.naviZoneOf(map)
	local zi = zone and C_Map.GetMapInfo(zone)
	local cont = zi and zi.parentMapID
	if not cont or cont == 0 then return nil end
	local c, wx, wy = K.MapToWorld(map, x, y, f)
	if not (c and wx and wy) then return nil end
	local cx, cy = K.WorldToMap(c, wx, wy, cont)
	if not (cx and cy) or cx < 0 or cx > 100 or cy < 0 or cy > 100 then return nil end
	local at = C_Map.GetMapInfoAtPosition(cont, cx / 100, cy / 100)
	if not (at and at.mapID) then return nil end
	return Find.naviZoneOf(at.mapID)
end

function Find.naviName(map)
	local K = Polestar and Polestar.Compat
	local n = map and K and K.GetMapName and K.GetMapName(map)
	return n or (map and tostring(map)) or "?"
end

-- Ein neues Pfeilziel (Polestars Nav-Ziel oder nil).
function Find.naviOnTarget(t)
	if type(t) ~= "table" then return end
	local map, x, y = tonumber(t.map), tonumber(t.x), tonumber(t.y)
	if not (map and x and y) then return end
	local key = map .. ":" .. string.format("%.2f:%.2f", x, y)
	if key == Find.naviLast then return end
	Find.naviLast = key
	local K = Polestar and Polestar.Compat
	local here = K and K.GetUnitZone and K.GetUnitZone("player")
	local zone = Find.naviZoneOf(map)
	local okAt, at = pcall(Find.naviZoneAt, map, x, y, t.f)
	if not okAt then at = nil end
	local fight = InCombatLockdown and InCombatLockdown() or (UnitAffectingCombat and UnitAffectingCombat("player")) or false
	local e = {
		zeit = date("%Y-%m-%d %H:%M:%S"), char = UnitName and UnitName("player") or nil,
		ziel = type(t.label) == "string" and t.label or nil, art = type(t.kind) == "string" and t.kind or nil,
		stop = type(t.stop) == "string" and t.stop or nil,
		map = map, mapName = Find.naviName(map), x = x, y = y, f = t.f,
		zone = zone, zoneName = Find.naviName(zone),
		hier = here, hierName = Find.naviName(here),
		liegtIn = at, liegtInName = at and Find.naviName(at) or nil,
		pruefung = (at == nil and "unpruefbar") or (at == zone and "ok") or "falsch",
		kampf = fight or nil,
	}
	local acc = SarevocSoftGuiderDB
	if type(acc) ~= "table" then return end
	if type(acc.navlog) ~= "table" then acc.navlog = {} end
	local log = acc.navlog
	table.insert(log, 1, e)
	while #log > Find.NAVI_MAX do table.remove(log) end
	if e.pruefung == "falsch" and not fight then
		print(TAG .. "Navi: Ziel " .. (e.ziel or "?") .. " steht als " .. e.zoneName .. ", liegt aber in "
			.. e.liegtInName .. ". Fürs Protokoll gemerkt.")
	end
end

function Find.naviInit()
	if Find.naviOn then return end
	local N = Polestar and Polestar.Nav
	if not (N and N.RegisterModule) then return end
	Find.naviOn = true
	N.RegisterModule({ OnTarget = function(_, t)
		local ok, err = pcall(Find.naviOnTarget, t)
		if not ok then Find.naviErr = tostring(err) end
	end })
	if N.GetTarget then pcall(Find.naviOnTarget, N.GetTarget()) end
end

local setup = CreateFrame("Frame")
setup:RegisterEvent("ADDON_LOADED")
setup:RegisterEvent("PLAYER_LOGIN")
setup:RegisterEvent("QUEST_TURNED_IN")
setup:RegisterEvent("QUEST_ACCEPTED")
setup:RegisterEvent("QUEST_REMOVED")
setup:RegisterEvent("QUEST_LOG_UPDATE")
setup:SetScript("OnEvent", function(_, event, name)
	if event == "QUEST_ACCEPTED" or event == "QUEST_TURNED_IN" or event == "QUEST_REMOVED" then refreshZoneTab() end
	if event == "QUEST_TURNED_IN" or event == "QUEST_REMOVED" then C_Timer.After(1.5, Hand.after) end
	if event == "QUEST_LOG_UPDATE" then Hand.logUpdate() end
	if event == "ADDON_LOADED" and name == "SarevocSoftGuider" then
		if Polestar and Polestar.Lookup and Polestar.Lookup.RegisterPlanner then
			Polestar.Lookup.RegisterPlanner("sgzone", zoneGuide)
			Polestar.Lookup.RegisterPlanner(DUNGEON_PLANNER, dungeonGuide)
			Polestar.Lookup.RegisterPlanner("sgprequest", prequestGuide)
			Polestar.Lookup.RegisterPlanner("sgfind", Find.guide)
			Polestar.Lookup.RegisterPlanner("sghandin", Hand.guide)
		end
	elseif event == "PLAYER_LOGIN" then
		if originalActive() then
			print(TAG .. "JuPolestar ist aktiv, der SoftGuider bleibt aus.")
			frame:UnregisterAllEvents()
			setup:UnregisterAllEvents()
			return
		end
		C_Timer.After(2, waitForWindow)
		-- Fester Weg: Haken auf Polestars Umschalten, und nach /reload den Zeitgeber fuer die Ankunft wieder starten.
		C_Timer.After(3, function()
			local ok, err = pcall(function()
				Find.lockHook()
				if db().lock then Find.lockStart() end
			end)
			if not ok then say("error", "Fester Weg: " .. tostring(err)) end
		end)
		Bloecke.install()
		pcall(Bloecke.vorquestZeichen)
		hookQuestie()
		registerSettings()
		Find.stockInit()
		pcall(Find.ausrInit)
		pcall(Find.recipesInit)
		pcall(Find.beuteInit)
		pcall(Find.priceInit)
		pcall(Find.goldInit)
		C_Timer.After(4, function() pcall(Find.naviInit) end)
		C_Timer.After(15, startBookWatch)
		C_Timer.After(8, Spec.notice)
		C_Timer.After(5, function()
			local ok, err = pcall(applyMetric)
			if not ok then say("error", "Meter für TomTom und OpenMap nicht gesetzt: " .. tostring(err)) end
		end)
	elseif event == "QUEST_TURNED_IN" and focus.quest and name == focus.quest then
		C_Timer.After(1, endFocus)
	end
end)

-- Ausfuhr fuer Zeichen.lua (haengt marksRefresh an), Chat.lua (haengt chanRefresh an), Texte.lua (haengt textRefresh und
-- openTexts an), Melder.lua (haengt openNotes, notesRefresh und startNotes an) und SarevocSoftGuider_Minimap.lua (Knopf am Minimap-Rand mit Menue; haengt toggleButton an): eine Tabelle im
-- Addon-Namespace, kein neues Top-Level-local, weil die Hauptfunktion nahe an der 200-local-Grenze ist. Die Funktionen tun,
-- was die Knoepfe der Knopfleiste tun.
Find.Menu = {
	originalActive = originalActive,
	checkZone = checkZone,
	nextZone = nextZone,
	reload = function() db().recheck = true; ReloadUI() end,
	mode = function() return db().mode, dungeonOn() end,
	auto = function() if dungeonOn() then setDungeonOn(false) end; setMode(nil) end,
	solo = function()
		if dungeonOn() then setDungeonOn(false); setMode("solo")
		elseif db().mode == "solo" then setMode(nil) else setMode("solo") end
	end,
	group = function()
		if dungeonOn() then setDungeonOn(false); setMode("group")
		elseif db().mode == "group" then setMode(nil) else setMode("group") end
	end,
	openDungeons = openDungeons,
	handIn = function() Hand.start() end,
	flight = function(owner) Find.flightMenu(owner) end,
	runSearch = runSearch,
	openSettings = openSettings,
	showBar = function() return S().showBar and true or false end,
	toggleBar = function() S().showBar = not S().showBar; settingsChanged() end,
	showMarks = function() return S().markBar and true or false end, -- Leiste fuer Zeichen und Pings (Zeichen.lua)
	toggleMarks = function() S().markBar = not S().markBar; settingsChanged() end,
	showChan = function() return S().chanBar and true or false end, -- Kanalknoepfe am Chatfenster (Chat.lua)
	toggleChan = function() S().chanBar = not S().chanBar; settingsChanged() end,
	showText = function() return S().textBar and true or false end, -- Emote- und Textknoepfe am Chatfenster (Texte.lua)
	toggleText = function() S().textBar = not S().textBar; settingsChanged() end,
	showQuest = function() return S().questChat and true or false end, -- Doppelklick in Questies Liste (Questklick.lua)
	setOn = function(key, on) S()[key] = on; settingsChanged() end,
}
if select(2, ...) then select(2, ...).Menu = Find.Menu end

SLASH_SOFTGUIDER1 = "/softguider"
SlashCmdList.SOFTGUIDER = function(msg)
	if originalActive() then
		print(TAG .. "JuPolestar ist aktiv, der SoftGuider bleibt aus.")
		return
	end
	msg = (msg or ""):lower():match("^%s*(.-)%s*$")
	if msg == "gebiet" then checkZone(); return end
	if msg == "gebiete" then nextZone(); return end
	if msg == "minimap" then
		local M = Find.Menu
		if not (M and M.toggleButton) then print(TAG .. "Der Minimap-Knopf ist nicht geladen."); return end
		print(TAG .. (M.toggleButton() and "Minimap-Knopf aus - zurück mit /softguider minimap." or "Minimap-Knopf an."))
		return
	end
	if msg == "ah" and Find.P then print(TAG .. Find.P.report()); return end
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
