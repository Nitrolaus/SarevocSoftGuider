-- Dungeonziele.lua (ab 1.48.0): entscheidet, wohin der Pfeil im Dungeon zeigt.
--
-- Es gibt Questziele aus dem Questlog, Bosse und eingetippte Koordinaten. Von selbst kommt immer das naechste offene
-- Questziel an die Reihe. Was der Spieler waehlt, geht vor, bis es erledigt oder abgewaehlt ist; Bosse waehlt nur er.
-- Eingaben: die Karte aus Dungeonkarte.lua, das Questlog als Tabelle (Z.refresh) und der Ort der Figur. Das Spiel fragt
-- diese Datei nie.
-- Ergebnis: Z.aim nennt Ziel und Stelle; z.quests und z.bosses sind die Listen fuer das Menue.
--   Ziel: { kind = "quest" | "boss" | "way", label, note, dungeon, rare, spots = { { floor, north, west }, ... } }
-- Grenze: Entfernungen sind Luftlinie. Hoehen fehlen, deshalb zaehlt ein anderes Stockwerk pauschal weiter weg.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
local Z = {}
priv.Dungeonziele = Z

local KIND, COUNT, NTH, OF, ITEM, PLACES = 1, 2, 3, 4, 5, 6 -- Werte eines Questziels in Dungeondaten.lua

local OTHER_FLOOR, OTHER_WING = 150, 1000 -- Yards Zuschlag fuer ein anderes Stockwerk, einen anderen Fluegel
local WIDE, EVERYWHERE = 12, 1000 -- mehr Stellen hat nur, was sich unterwegs erledigt; so viel weiter weg zaehlt es
local KEEP = 25 -- Yards, die ein anderes Ziel naeher liegen muss, damit der Pfeil umschwenkt
local ARRIVED, LEFT = 10, 20 -- Yards: dort gewesen ist, wer erst so nahe und danach so weit weg war
local SEEN = 15 -- Yards um eine besuchte Stelle; was dort noch liegt, hat der Spieler mit gesehen

---------------------------------------------------------------- Aufbau

local function bosses(dungeons)
	local all = {}
	for _, dungeon in ipairs(dungeons) do
		for _, boss in ipairs(dungeon.bosses) do
			all[#all + 1] = { kind = "boss", label = boss[1], dungeon = dungeon, rare = boss[5],
				spots = { { floor = boss[2], north = boss[3], west = boss[4] } } }
		end
	end
	return all
end

-- Beginnt einen Besuch. map: aus Dungeonkarte.lua.
function Z.open(map)
	local z = { map = map, known = {}, quests = {}, bosses = bosses(map.dungeons), visited = {}, wing = {} }
	for _, dungeon in ipairs(map.dungeons) do
		for _, floor in ipairs(dungeon.floors) do z.wing[floor] = dungeon end
	end
	return z
end

local function spotsOf(goal)
	local spots = {}
	for floor, places in pairs(goal[PLACES]) do
		for i = 1, #places, 2 do spots[#spots + 1] = { floor = floor, north = places[i], west = places[i + 1] } end
	end
	return spots
end

-- Der Eintrag im Questlog, der zu einem Ziel gehoert, oder nil, wenn er sich nicht eindeutig finden laesst: zuerst der
-- einzige, der den Gegenstand nennt, sonst der n-te seiner Art, wenn Zahl und Menge stimmen.
local function objective(goal, entries, item)
	local same, named, count = {}, nil, 0
	for _, entry in ipairs(entries) do
		if entry.type == goal[KIND] then
			same[#same + 1] = entry
			if item and entry.text and entry.text:find(item, 1, true) then named, count = entry, count + 1 end
		end
	end
	if count == 1 then return named end
	local nth = same[goal[NTH]]
	return #same == goal[OF] and nth and nth.numRequired == goal[COUNT] and nth or nil
end

-- Uebernimmt das Questlog. log[Quest] = { title, complete, objectives }, objectives wie C_QuestLog.GetQuestObjectives;
-- itemName(Gegenstand) nennt den deutschen Namen oder nil.
function Z.refresh(z, log, itemName)
	z.quests = {}
	for _, target in pairs(z.known) do target.open = false end
	for _, dungeon in ipairs(z.map.dungeons) do
		for quest, goals in pairs(dungeon.quests) do
			local entry = log[quest]
			for i, goal in ipairs(entry and not entry.complete and goals or {}) do
				local found = objective(goal, entry.objectives, goal[ITEM] > 0 and itemName(goal[ITEM]))
				local target = z.known[goal] or { kind = "quest", dungeon = dungeon, spots = spotsOf(goal) }
				z.known[goal] = target
				target.label, target.note = found and found.text or entry.title, entry.title
				target.open, target.order = not (found and found.finished), quest * 100 + i
				if target.open then z.quests[#z.quests + 1] = target end
			end
		end
	end
	table.sort(z.quests, function(a, b) return a.order < b.order end)
	if z.fixed and z.fixed.kind == "quest" and not z.fixed.open then z.fixed = nil end
end

---------------------------------------------------------------- Wahl des Spielers

-- Waehlt ein Ziel aus den Listen; nil heisst wieder von selbst das naechste Questziel.
function Z.choose(z, target)
	z.fixed = target
end

-- Eingetippte Koordinaten; sie gelten, bis der Spieler dort war.
function Z.way(z, floor, north, west, label)
	local spots = { { floor = floor, north = north, west = west } }
	Z.choose(z, { kind = "way", label = label, dungeon = z.wing[floor], spots = spots })
end

-- Das Questziel nach dem gerade gezeigten, reihum. Gibt es keins, bleibt die Wahl, wie sie ist.
function Z.next(z)
	if #z.quests == 0 then return end
	local at = 0
	for i, target in ipairs(z.quests) do
		if target == z.target then at = i end
	end
	Z.choose(z, z.quests[at % #z.quests + 1])
end

-- Ein Boss ist besiegt; name ist der deutsche Name aus dem Ereignis des Spiels.
function Z.killed(z, name)
	for _, boss in ipairs(z.bosses) do
		if boss.label == name then
			boss.killed = true
			if z.fixed == boss then z.fixed = nil end
		end
	end
end

---------------------------------------------------------------- Ziel und Stelle

-- a und b: { floor, north, west }, Stellen oder der Ort der Figur.
local function distance(a, b)
	return math.sqrt((a.north - b.north) ^ 2 + (a.west - b.west) ^ 2)
end

-- at: der Ort der Figur; at.floor ist nil, solange das Stockwerk unbekannt ist.
local function cost(z, target, spot, at)
	local far = distance(spot, at)
	if #target.spots > WIDE then far = far + EVERYWHERE end
	if not at.floor or spot.floor == at.floor then return far end
	return far + OTHER_FLOOR + (z.wing[at.floor] ~= target.dungeon and OTHER_WING or 0)
end

-- Die naechste Stelle eines Ziels, an der der Spieler noch nicht war; visit laesst immer mindestens eine uebrig.
local function nearest(z, target, at)
	local best, least
	for _, spot in ipairs(target.spots) do
		if not z.visited[spot] then
			local far = cost(z, target, spot, at)
			if not least or far < least then best, least = spot, far end
		end
	end
	return best, least
end

-- Merkt sich, dass der Spieler an dieser Stelle war und gesehen hat, was daneben liegt. War er damit ueberall, beginnt
-- es von vorn, nur nicht gleich wieder hier. Liegt alles hier, bleibt der Pfeil: Erledigt ist es erst, wenn das Spiel
-- das sagt.
local function visit(z, target, spot)
	local function seen(other) return other.floor == spot.floor and distance(other, spot) <= SEEN end
	local elsewhere, unseen = 0, 0
	for _, other in ipairs(target.spots) do
		if not seen(other) then
			elsewhere = elsewhere + 1
			if not z.visited[other] then unseen = unseen + 1 end
		end
	end
	if elsewhere == 0 then return end
	for _, other in ipairs(target.spots) do
		if seen(other) then
			z.visited[other] = true
		elseif unseen == 0 then
			z.visited[other] = nil
		end
	end
end

-- War der Spieler an der gezeigten Stelle und ist wieder weg, kommt die naechste; Koordinaten sind damit erledigt.
local function leave(z, at)
	local spot = z.spot
	if not spot then return end
	local far = distance(spot, at)
	local here = not at.floor or spot.floor == at.floor
	if here and far < ARRIVED then z.near = true end
	if not z.near or far < LEFT then return end
	z.near = nil
	if z.target.kind == "way" then
		z.fixed = nil
	else
		visit(z, z.target, spot)
	end
end

-- Ziel und Stelle, auf die der Pfeil zeigen soll, oder nil. Ein paar Mal in der Sekunde aufzurufen.
function Z.aim(z, at)
	leave(z, at)
	local best, spot, least
	for _, target in ipairs(z.fixed and { z.fixed } or z.quests) do
		local place, far = nearest(z, target, at)
		if target == z.target then
			if not z.visited[z.spot] and cost(z, target, z.spot, at) - KEEP <= far then place = z.spot end
			far = far - KEEP
		end
		if not least or far < least then best, spot, least = target, place, far end
	end
	if spot ~= z.spot then z.near = nil end
	z.target, z.spot = best, spot
	return best, spot
end
