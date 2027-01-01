-- Flugpunktwahl.lua (ab 1.48.0): waehlt aus, welche Flugpunkte von einem Ort im Dungeon aus verfolgt werden.
--
-- Eingaben: nodes aus Dungeondaten.lua ({ Kontinent, Seite, Nord, West, Hoehe } je Nummer); refused: Flugpunkte, die
-- das Spiel nicht annimmt, als { [Nummer] = true }; eye = { north, west, yaw }, ungefaehrer Ort und Gier der Kamera.
-- Ergebnis: Nummern. Diese Datei fragt das Spiel nie; umgeschaltet wird in Verfolgung.lua.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
local F = {}
priv.Flugpunktwahl = F

local ROUND = 14 -- Flugpunkte je Runde
local SECTORS = 12 -- Himmelsrichtungen, aus denen je einer kommen soll
local NEAR = 500 -- Yards; naehere Flugpunkte verschieben sich beim Laufen zu schnell
local FRONT = math.rad(40) -- so weit neben der Bildmitte steht eine Marke noch sicher im Bild

local function direction(node, eye)
	return math.atan2(node[4] - eye.west, node[3] - eye.north)
end

local function usable(nodes, refused, eye)
	local all = {}
	for id, node in pairs(nodes) do
		local far = math.sqrt((node[3] - eye.north) ^ 2 + (node[4] - eye.west) ^ 2)
		if far >= NEAR and not refused[id] then all[#all + 1] = { id = id, far = far, at = direction(node, eye) } end
	end
	table.sort(all, function(a, b) return a.far < b.far end)
	return all
end

-- Flugpunkte fuer eine ganze Rechnung: je Himmelsrichtung der naechste, dann die naechsten uebrigen. Nachbarn in der
-- Liste liegen weit auseinander, damit auch eine abgebrochene Runde rundum geschaut hat.
function F.round(nodes, refused, eye)
	local all, taken, ring = usable(nodes, refused, eye), {}, {}
	for pass = 1, 2 do
		for _, one in ipairs(all) do
			local sector = math.floor(one.at / (2 * math.pi) * SECTORS)
			if #ring < ROUND and not one.used and (pass == 2 or not taken[sector]) then
				one.used, taken[sector] = true, true
				ring[#ring + 1] = one
			end
		end
	end
	table.sort(ring, function(a, b) return a.at < b.at end)
	local out, step = {}, #ring % 5 == 0 and 3 or 5
	for i = 0, #ring - 1 do out[i + 1] = ring[i * step % #ring + 1].id end
	return out
end

-- Winkel zwischen Blickrichtung und Flugpunkt, 0 bis pi.
function F.turn(node, eye)
	return math.abs((direction(node, eye) - eye.yaw + math.pi) % (2 * math.pi) - math.pi)
end

-- Der Flugpunkt, an dem sich die Blickrichtung am besten ablesen laesst: moeglichst mitten im Bild. Liegt dort keiner,
-- dann moeglichst genau hinter der Kamera, denn am Seitenrand haengt der Ort der Marke auch von der Neigung ab.
function F.anchor(nodes, refused, eye)
	local best, least
	for _, one in ipairs(usable(nodes, refused, eye)) do
		local off = F.turn(nodes[one.id], eye)
		if off > FRONT then off = FRONT + math.pi - off end
		if not least or off < least then best, least = one.id, off end
	end
	return best
end
