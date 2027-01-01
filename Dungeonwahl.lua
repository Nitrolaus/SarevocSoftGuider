-- Dungeonwahl.lua (ab 1.48.0): was der Spieler am Pfeil im Dungeon waehlen kann, im Menue und mit /way.
--
-- Eingaben: z aus Dungeonziele.lua, das Stockwerk der Figur, eine getippte Zeile.
-- Ergebnisse: gewaehlte Ziele landen ueber Dungeonziele.lua beim Pfeil; C.way gibt zurueck, was dem Spieler zu sagen
-- ist.
-- Grenze: Prozente gibt es nur, wo Blizzard eine Karte des Stockwerks hat, siehe Dungeonkarte.lua.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
local K, Z = priv.Dungeonkarte, priv.Dungeonziele
local C = {}
priv.Dungeonwahl = C

local ROWS = 14 -- so viele Questziele zeigt das Menue hoechstens
local HOW = "So geht es: /way 48 62 oder /way 48 62 Truhe, mit Stockwerk davor auch für ein anderes."
local SEARCHING = "Der Standort wird noch gesucht. Versuch es gleich noch einmal."
local NO_MAP = "Zu diesem Stockwerk gibt es keine Karte von Blizzard, deshalb auch keine Koordinaten."

---------------------------------------------------------------- /way

local function percent(word)
	local value = word and word:match("^%d+%.?%d*$") and tonumber(word)
	return value and value <= 100 and value or nil
end

-- Zerlegt "48 62", "48.5, 62.1 Truhe", "#227 48 62" oder "Tueftlerhof 48 62". Ergebnis: Ort davor, x, y, Text danach.
local function parse(message)
	local words = {}
	for word in message:gsub("(%d)[%.,]%s+(%d)", "%1 %2"):gmatch("%S+") do
		words[#words + 1] = word:gsub("(%d),(%d)", "%1.%2")
	end
	for i = 1, #words - 1 do
		local x, y = percent(words[i]), percent(words[i + 1])
		if x and y then return table.concat(words, " ", 1, i - 1), x, y, table.concat(words, " ", i + 2) end
	end
	return nil
end

local function same(a, b)
	return a:lower() == b:lower()
end

-- Welches Stockwerk gemeint ist und ob der Name ueberhaupt in diesen Dungeon gehoert. Ohne Namen und beim Namen des
-- Dungeons ("Scharlachrotes Kloster" auch ohne den Fluegel) ist es das der Figur, nil, solange das unbekannt ist.
local function meant(z, place, here)
	if place == "" then return here, true end
	for _, floor in ipairs(z.map.floors) do
		if place == "#" .. floor or same(place, K.name(floor)) then return floor, true end
	end
	for _, dungeon in ipairs(z.map.dungeons) do
		local whole = same(place, dungeon.name)
		local inside = not here or z.wing[here] == dungeon
		if inside and (whole or same(place, dungeon.name:match("^[^:]+"))) then return here, true end
		if whole then return dungeon.floors[1], true end
	end
	return nil, false
end

-- Fuehrt /way im Dungeon aus. here: Stockwerk der Figur oder nil. Ergebnis: ob die Zeile hierher gehoerte, und ein Satz
-- fuer den Spieler. Gehoerte sie nicht hierher, meint sie ein Gebiet draussen, und Polestar bekommt sie.
function C.way(z, here, message)
	local word = message:match("^%s*(%S*)"):lower()
	if word == "reset" or word == "clear" then
		Z.choose(z, nil)
		return true, "Der Pfeil zeigt wieder das nächste Questziel."
	end
	local place, x, y, text = parse(message)
	if not place then return true, HOW end
	local floor, ours = meant(z, place, here)
	if not ours then return false end
	if not floor then return true, SEARCHING end
	if not K.official(floor) then return true, NO_MAP end
	local north, west = K.yards(floor, x, y)
	Z.way(z, floor, north, west, text ~= "" and text or ("%.0f, %.0f"):format(x, y))
	return true, ("Der Pfeil zeigt auf %.1f, %.1f (%s)."):format(x, y, K.name(floor))
end

---------------------------------------------------------------- Menue

local function bossLabel(boss)
	return boss.label .. (boss.killed and " (besiegt)" or boss.rare and " (selten)" or "")
end

-- Die Bosse stehen in einem Untermenue, grosse Dungeons haben ueber zwanzig. Gibt es mehrere Fluegel, sind sie danach
-- geordnet.
local function bossMenu(z, root, chosen, choose)
	local menu, wing = root:CreateButton("Bosse"), nil
	for _, boss in ipairs(z.bosses) do
		if #z.map.dungeons > 1 and boss.dungeon ~= wing then
			wing = boss.dungeon
			menu:CreateTitle(wing.name)
		end
		menu:CreateRadio(bossLabel(boss), chosen, choose, boss):SetEnabled(not boss.killed)
	end
end

-- Fuellt das Kontextmenue des Spiels. changed: nach jeder Wahl aufgerufen; hide: blendet den Pfeil aus.
function C.menu(z, root, changed, hide)
	local function chosen(target) return z.fixed == target end
	local function choose(target)
		Z.choose(z, target)
		changed()
	end
	root:CreateTitle("Pfeil im Dungeon")
	root:CreateRadio("Von selbst: nächstes Questziel", function() return z.fixed == nil end, function() choose(nil) end)
	if z.fixed and z.fixed.kind == "way" then
		root:CreateRadio("Koordinaten: " .. z.fixed.label, chosen, choose, z.fixed)
	end
	if #z.quests > 0 then root:CreateTitle("Questziele") end
	for i = 1, math.min(#z.quests, ROWS) do
		root:CreateRadio(z.quests[i].label, chosen, choose, z.quests[i])
	end
	root:CreateDivider()
	bossMenu(z, root, chosen, choose)
	root:CreateTitle("Koordinaten: /way 48 62 eintippen")
	root:CreateButton("Pfeil im Dungeon ausschalten", hide)
end
