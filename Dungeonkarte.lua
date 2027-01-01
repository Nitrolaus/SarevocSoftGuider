-- Dungeonkarte.lua (ab 1.48.0): rechnet in einem Dungeon zwischen Yards, Stockwerken und Kartenprozenten um.
--
-- Eingaben: Dungeondaten.lua und Orte als Nord und West in Yards im Koordinatensystem der Instanz.
-- Ergebnisse: das Stockwerk zu einem Ort, seine Prozentangabe und der Weg zurueck, dazu was der Standortsuche hilft:
-- von wo sie ausgehen kann und welche Orte moeglich sind.
-- Prozente: WoW Forever hat zu keinem Dungeon eine Karte. Sie gelten auf Blizzards Karten aus dem heutigen WoW, so wie
-- die Koordinaten auf Wowheads Seiten dazu. Die neuen Dungeons gibt es dort nicht, also haben sie keine Prozente.
-- Grenze: Hoehen kennen die Daten nicht. Liegen zwei Stockwerke uebereinander, entscheidet zuerst der Raumname, den das
-- Spiel nennt, dann der naechste bekannte Ort.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
local D = priv.Dungeondaten
local K = {}
priv.Dungeonkarte = K

local min, max, huge = math.min, math.max, math.huge

local OFF_MAP = 300 -- Yards; weiter liegt kein Raum von den bekannten Orten seines Dungeons weg
local HIGHEST = 1000 -- Yards; so weit ueber oder unter Null reicht kein Dungeon
local HEIGHTS = { 0, 250, -250 } -- von diesen Hoehen aus sucht die Ortung, die wahre steht nicht in den Daten
local STAY = 10 -- Yards, die ein anderes Stockwerk naeher liegen muss, damit die Anzeige wechselt

-- Haengt Orte { Nord, West, Nord, West, ... } an die bekannten eines Stockwerks an.
local function add(map, floor, places)
	local known = map.spots[floor]
	for i = 1, #places do known[#known + 1] = places[i] end
end

local function collect(map, dungeon)
	for _, boss in ipairs(dungeon.bosses) do add(map, boss[2], { boss[3], boss[4] }) end
	for _, goals in pairs(dungeon.quests) do
		for _, goal in ipairs(goals) do
			for floor, places in pairs(goal[6]) do add(map, floor, places) end
		end
	end
end

-- Die Karte der Instanz mit dieser Kennung oder nil, wenn die Daten sie nicht kennen.
function K.open(instance)
	local keys = D.INSTANCES[instance]
	if not keys then return nil end
	local map = { instance = instance, dungeons = {}, floors = {}, spots = {}, rooms = D.ROOMS[instance] or {} }
	for _, key in ipairs(keys) do
		local dungeon = D.DUNGEONS[key]
		map.dungeons[#map.dungeons + 1] = dungeon
		for _, floor in ipairs(dungeon.floors) do
			if not map.spots[floor] then
				map.floors[#map.floors + 1], map.spots[floor] = floor, {}
				for _, way in ipairs(D.FLOORS[floor].ways or {}) do add(map, floor, way) end
			end
		end
	end
	for _, dungeon in ipairs(map.dungeons) do collect(map, dungeon) end
	return map
end

function K.name(floor)
	return D.FLOORS[floor].name
end

---------------------------------------------------------------- Prozente

-- Ob es zu diesem Stockwerk eine Karte von Blizzard gibt, auf der Prozentangaben etwas bedeuten.
function K.official(floor)
	return D.FLOORS[floor].map ~= nil
end

-- Ort in Prozent, von links und von oben; nil ohne Karte.
function K.percent(floor, north, west)
	local r = D.FLOORS[floor].map
	if not r then return nil end
	return (r[4] - west) / (r[4] - r[2]) * 100, (r[3] - north) / (r[3] - r[1]) * 100
end

function K.yards(floor, x, y)
	local r = D.FLOORS[floor].map
	if not r then return nil end
	return r[3] - y / 100 * (r[3] - r[1]), r[4] - x / 100 * (r[4] - r[2])
end

---------------------------------------------------------------- Stockwerk

local function covers(floor, north, west)
	local r = D.FLOORS[floor].map
	return not r or north >= r[1] and north <= r[3] and west >= r[2] and west <= r[4]
end

-- Abstand zum naechsten bekannten Ort eines Stockwerks.
local function nearest(map, floor, north, west)
	local best, spots = huge, map.spots[floor]
	for i = 1, #spots, 2 do
		best = min(best, (spots[i] - north) ^ 2 + (spots[i + 1] - west) ^ 2)
	end
	return math.sqrt(best)
end

-- Das Stockwerk zu einem Ort. room: Name des Raums, wie ihn das Spiel nennt; before: das zuletzt gemeldete Stockwerk.
-- nil, wenn der Ort auf keiner Karte liegt.
function K.floor(map, north, west, room, before)
	local named = map.rooms[room]
	if named and covers(named, north, west) then return named end
	local best, least = nil, huge
	for _, floor in ipairs(map.floors) do
		if covers(floor, north, west) then
			local off = nearest(map, floor, north, west)
			if floor == before then off = off - STAY end
			if off < least then best, least = floor, off end
		end
	end
	return least <= OFF_MAP and best or nil
end

---------------------------------------------------------------- Hilfe fuer die Standortsuche

local function middle(spots)
	local north1, north2, west1, west2 = huge, -huge, huge, -huge
	for i = 1, #spots, 2 do
		north1, north2 = min(north1, spots[i]), max(north2, spots[i])
		west1, west2 = min(west1, spots[i + 1]), max(west2, spots[i + 1])
	end
	return (north1 + north2) / 2, (west1 + west2) / 2
end

-- Orte { Nord, West, Hoehe }, von denen eine Suche ohne Vorwissen ausgehen kann: die Mitte jedes Stockwerks.
function K.homes(map)
	local homes = {}
	for _, height in ipairs(HEIGHTS) do
		for _, floor in ipairs(map.floors) do
			if #map.spots[floor] > 0 then
				local north, west = middle(map.spots[floor])
				homes[#homes + 1] = { north, west, height }
			end
		end
	end
	return homes
end

-- Ob ein gerechneter Ort ueberhaupt in diesem Dungeon liegen kann.
function K.plausible(map, north, west, height)
	if math.abs(height) > HIGHEST then return false end
	for _, floor in ipairs(map.floors) do
		if nearest(map, floor, north, west) <= OFF_MAP then return true end
	end
	return false
end
