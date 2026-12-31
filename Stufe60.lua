-- Stufe60.lua (ab 1.47.0): Auf der Hoechststufe bringt keine Quest mehr Erfahrung. Dann wird in der Knopfleiste aus
-- "Nächstes Gebiet" der Knopf "Meine Ziele" und aus "Meiste Erfahrung" der Knopf "Ruf"; das Menue am Minimap-Knopf
-- folgt. Umgeschaltet wird beim Einloggen, beim Aufstieg und mit der Einstellung maxGoals; darunter bleibt alles, wie
-- es ist.
--
-- Eingaben: Stufe des Charakters, Einstellung, die Fenster aus Ziele.lua. Ergebnis: andere Texte, Hinweise, Bilder und
-- Klicks an zwei vorhandenen Knoepfen. Es kommt keiner dazu, die Leiste bleibt so gross wie vorher.
--
-- Grenze: Fehlt nach einem Update eine der neuen Dateien, bis WoW neu gestartet ist, gilt die Hoechststufe nicht.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
local Find = priv.Find

local PICTURE = "Interface\\AddOns\\SarevocSoftGuider\\Ruf.tga" -- gezeichnet von tools/rufbild.py
local NEEDS = { "tools", "goalShow", "goalsOpen", "repOpen", "repScan" } -- aus Hauptdatei, Zielfenster, Ziele und Ruf
local SETTLE = 1 -- Sekunden: Beim Aufstieg nennt UnitLevel noch kurz die alte Stufe

function Find.maxed()
	for _, name in ipairs(NEEDS) do
		if not Find[name] then return false end
	end
	local L = Polestar and Polestar.Levels
	local max = L and L.MAX_LEVEL or GetMaxPlayerLevel and GetMaxPlayerLevel()
	return max and Find.tools.S().maxGoals and UnitLevel("player") >= max or false
end

---------------------------------------------------------------- Der Symbolknopf: "Meiste Erfahrung" oder "Ruf"

local entry
for _, b in ipairs(Find.BTN) do
	if b.key == "level" then entry = b end
end
-- look: Der Knopf oeffnet nur ein Fenster; wer nachsieht, verliert das gewaehlte Ziel nicht (Find.runBtn).
local BELOW = { title = entry.title, tip = entry.tip, icon = entry.icon, run = entry.run, look = false }
local MAX = { title = "Ruf", look = true,
	tip = "Zeigt, bei welchen Fraktionen für dich noch Quests offen sind. Hak eine an, dann führt dich Polestar "
		.. "von Quest zu Quest.",
	icon = function() return PICTURE, true end,
	run = function() Find.repOpen() end }

---------------------------------------------------------------- Der breite Knopf: "Nächstes Gebiet" oder "Meine Ziele"

local below -- Text, Klick und Hinweis, wie die Hauptdatei sie gesetzt hat

local function goalsTip(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:AddLine("Meine Ziele")
	GameTooltip:AddLine("Was sich auf der Höchststufe noch lohnt: Raidzugang, Ruf, bessere Ausrüstung, die Wochenquest "
		.. "und Gebiete mit offenen Quests. Hak eines an, dann führt dich Polestar hin.", 1, 1, 1, true)
	GameTooltip:Show()
end

local function zoneButton(max)
	local n = Find.zoneBtn
	if not n then return end -- die Leiste entsteht erst mit Polestars Fenster
	below = below or { text = n:GetText(), click = n:GetScript("OnClick"), enter = n:GetScript("OnEnter") }
	n:SetText(max and "Meine Ziele" or below.text)
	n:SetScript("OnClick", max and function() Find.goalsOpen() end or below.click)
	n:SetScript("OnEnter", max and goalsTip or below.enter)
end

---------------------------------------------------------------- Umschalten

-- Sagt je Charakter einmal, was sich geaendert hat
local function tell()
	local d = Find.tools.db()
	if d.maxSeen then return end
	d.maxSeen = true
	Find.tools.say("important", "Du bist auf der Höchststufe. In der Leiste stehen jetzt \"Meine Ziele\" und \"Ruf\" "
		.. "statt Erfahrung. Von selbst startet nichts.")
end

function Find.maxRefresh()
	local max = Find.maxed()
	for k, v in pairs(max and MAX or BELOW) do entry[k] = v end
	zoneButton(max)
	Find.iconsRefresh()
	if max then tell() end
end

local M = Find.Menu
local zones = M.nextZone
M.nextZone = function() if Find.maxed() then Find.goalsOpen() else zones() end end
M.zoneText = function() return Find.maxed() and "Meine Ziele ..." or nil end

local levels = CreateFrame("Frame")
levels:RegisterEvent("PLAYER_LEVEL_UP")
levels:SetScript("OnEvent", function() C_Timer.After(SETTLE, Find.maxRefresh) end)
