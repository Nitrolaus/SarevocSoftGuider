-- Standort.lua (ab 1.48.0): rechnet aus Zielmarken zurueck, wo die Kamera steht und wohin sie schaut.
--
-- Eingaben: ein Auftrag und eine Lage, von der die Suche ausgeht.
--   Auftrag: window (Zielmarke.lua), readings = { { north, west, height, x, y }, ... } mit dem Ort des Flugpunkts in
--     Yards und dem Ort seiner Marke ab Bildmitte; dazu nach Bedarf free (welche Werte der Lage gesucht sind), scale,
--     rounds, hold und pause.
--   Lage: { Nord, West, Hoehe, Gier, Neigung, edge, back }, Winkel im Bogenmass, Gier 0 = Norden, linksherum;
--     Neigung nach unten positiv; edge und back sind die Grenzwinkel des Fensters.
-- Ergebnis: die Lage, bei der die Marken am besten passen. Ob sie gut genug passt, sagt S.fit.
--
-- Verfahren: kleinste Quadrate nach Levenberg und Marquardt, Ableitungen aus kleinen Schritten. Ablesungen, die weit
-- danebenliegen, zaehlen fast nicht (Cauchy): Eine Marke, die noch unterwegs war, verdirbt so nicht das Ganze.
-- Grenze: Dreht sich die Kamera waehrend der Ablesungen, passt keine Lage. Bewegung kennt die Rechnung nicht.
-- Kosten: je Runde und Ablesung sechsmal W.place. pause() kommt vor jedem Durchgang, damit der Aufrufer sie verteilt.
-- Lizenz: GPLv3, siehe LICENSE.

local _, priv = ...
local W = priv.Zielmarke
local S = {}
priv.Standort = S

local sin, cos, sqrt, log, abs = math.sin, math.cos, math.sqrt, math.log, math.abs
local NORTH, WEST, HEIGHT, YAW, TILT, EDGE, BACK = 1, 2, 3, 4, 5, 6, 7
local VALUES = 7
local STEP = { 0.5, 0.5, 0.5, 2e-4, 2e-4, 2e-4, 2e-4 } -- Schrittweite der Ableitungen, Yards und Bogenmass
local STEEPEST = 1.4 -- Neigung in Bogenmass; darueber hinaus steht die Rechnung kopf
local EYES = 1.7 -- so weit ueber den Fuessen liegt der Punkt, um den die Kamera kreist
local FAR_OFF = 3 -- ab so vielen Einheiten gilt eine Ablesung als daneben
local COARSE = { { 60, 12 }, { 8, 12 } } -- Suche ohne Vorwissen: erlaubte Abweichung und Runden je Stufe
local DIRECTIONS = 4

S.PLACE = { NORTH, WEST, HEIGHT, YAW, TILT }
S.VIEW = { YAW, TILT }
S.LENS = { NORTH, WEST, HEIGHT, YAW, TILT, EDGE, BACK }

-- Schreibt je Ablesung zwei Zahlen nach out: wie weit die gerechnete Marke rechts und ueber der gelesenen liegt.
local function deviations(job, place, out)
	if job.pause then job.pause() end
	local w, readings = job.window, job.readings
	W.turn(w, place[EDGE], place[BACK])
	local sinYaw, cosYaw, sinTilt, cosTilt = sin(place[YAW]), cos(place[YAW]), sin(place[TILT]), cos(place[TILT])
	for i = 1, #readings do
		local r = readings[i]
		local north, west, height = r.north - place[NORTH], r.west - place[WEST], r.height - place[HEIGHT]
		local far = sqrt(north * north + west * west + height * height)
		local level = north * cosYaw + west * sinYaw
		local x, y = W.place(w, (north * sinYaw - west * cosYaw) / far, (sinTilt * level + cosTilt * height) / far,
			(cosTilt * level - sinTilt * height) / far, height / far, sinTilt, cosTilt)
		out[2 * i - 1], out[2 * i] = x - r.x, y - r.y
	end
	return out
end

-- hold bindet Werte lose an den Anfang: { [Wert] = Breite }. Sonst bleibt unbestimmt, was die Marken nicht verraten.
local function cost(job, place, dev)
	local sum, scale = 0, job.scale * job.scale
	for i = 1, #dev, 2 do sum = sum + log(1 + (dev[i] * dev[i] + dev[i + 1] * dev[i + 1]) / scale) end
	for value, width in pairs(job.hold or {}) do
		local off = (place[value] - job.start[value]) / width
		sum = sum + off * off
	end
	return sum
end

local function moved(place, free, step)
	local new = {}
	for i = 1, VALUES do new[i] = place[i] end
	for a = 1, #free do new[free[a]] = new[free[a]] + step[a] end
	return new
end

-- Ableitungen der Abweichungen nach jedem gesuchten Wert.
local function slopes(job, place, dev)
	local all, probe = {}, {}
	for a, value in ipairs(job.free) do
		local size, slope = STEP[value], {}
		local before = place[value]
		place[value] = before + size
		deviations(job, place, probe)
		place[value] = before
		for i = 1, #dev do slope[i] = (probe[i] - dev[i]) / size end
		all[a] = slope
	end
	return all
end

-- Normalgleichungen: Matrix und rechte Seite, jede Ablesung nach ihrer Abweichung gewichtet.
local function equations(job, place, dev, slope)
	local free, scale = job.free, job.scale * job.scale
	local matrix, right, weight = {}, {}, {}
	for i = 1, #dev, 2 do
		weight[i] = 1 / (scale + dev[i] * dev[i] + dev[i + 1] * dev[i + 1])
		weight[i + 1] = weight[i]
	end
	for a = 1, #free do
		matrix[a], right[a] = {}, 0
		for i = 1, #dev do right[a] = right[a] - weight[i] * slope[a][i] * dev[i] end
		for b = 1, a do
			local sum = 0
			for i = 1, #dev do sum = sum + weight[i] * slope[a][i] * slope[b][i] end
			matrix[a][b], matrix[b][a] = sum, sum
		end
		local width = job.hold and job.hold[free[a]]
		if width then
			matrix[a][a] = matrix[a][a] + 1 / (width * width)
			right[a] = right[a] - (place[free[a]] - job.start[free[a]]) / (width * width)
		end
	end
	return matrix, right
end

local function swapPivot(m, column)
	local best = column
	for row = column + 1, #m do
		if abs(m[row][column]) > abs(m[best][column]) then best = row end
	end
	m[column], m[best] = m[best], m[column]
	return abs(m[column][column]) > 1e-14
end

-- Loest das Gleichungssystem mit um `damping` verstaerkter Diagonale (Gauss); nil, wenn es keine Loesung hat.
local function solve(matrix, right, damping)
	local size, m, step = #right, {}, {}
	for a = 1, size do
		m[a] = {}
		for b = 1, size do m[a][b] = matrix[a][b] end
		m[a][a], m[a][size + 1] = m[a][a] * (1 + damping), right[a]
	end
	for a = 1, size do
		if not swapPivot(m, a) then return nil end
		for row = a + 1, size do
			local part = m[row][a] / m[a][a]
			for b = a, size + 1 do m[row][b] = m[row][b] - part * m[a][b] end
		end
	end
	for a = size, 1, -1 do
		local sum = m[a][size + 1]
		for b = a + 1, size do sum = sum - m[a][b] * step[b] end
		step[a] = sum / m[a][a]
	end
	return step
end

-- Ein Schritt bergab: verstaerkt die Daempfung, bis er etwas bringt. Ergebnis nil, wenn keiner mehr hilft.
local function downhill(job, place, before, matrix, right)
	for _ = 1, 8 do
		local step = solve(matrix, right, job.damping)
		local new = step and moved(place, job.free, step)
		if new and abs(new[TILT]) < STEEPEST then
			local dev = deviations(job, new, {})
			local now = cost(job, new, dev)
			if now < before then return new, dev, now end
		end
		job.damping = job.damping * 6
	end
	return nil
end

-- Verbessert die Lage, bis sich nichts mehr tut. Ergebnis: neue Lage, Restkosten.
function S.refine(job, place)
	job.free, job.scale, job.rounds = job.free or S.PLACE, job.scale or 1.5, job.rounds or 25
	job.start, job.damping = place, 1e-3
	place = moved(place, {}, {})
	local dev = deviations(job, place, {})
	local left = cost(job, place, dev)
	for _ = 1, job.rounds do
		local new, newDev, now = downhill(job, place, left, equations(job, place, dev, slopes(job, place, dev)))
		if not new then break end
		local gain, way = left - now, abs(new[NORTH] - place[NORTH]) + abs(new[WEST] - place[WEST])
		place, dev, left = new, newDev, now
		if gain < 1e-5 and way < 2e-3 then break end
		job.damping = math.max(job.damping / 5, 1e-7)
	end
	return place, left
end

-- Sucht ohne Vorwissen ueber die Blickrichtung: Vom ungefaehren Ort aus wird grob in mehrere Richtungen probiert.
-- Ergebnis ist die beste grobe Lage; S.refine macht daraus eine genaue.
function S.search(job, guess)
	local best, least
	for i = 1, DIRECTIONS do
		local place = moved(guess, {}, {})
		place[YAW], place[TILT] = 2 * math.pi * i / DIRECTIONS, 0.3
		local left
		for _, stage in ipairs(COARSE) do
			job.scale, job.rounds = stage[1], stage[2]
			place, left = S.refine(job, place)
		end
		if not least or left < least then best, least = place, left end
	end
	job.scale, job.rounds = nil, nil
	return best
end

-- Wie gut die Lage zu den Ablesungen passt: mittlere Abweichung (Median) in Einheiten, Zahl der danebenliegenden und
-- die Abweichung, unter der vier von fuenf bleiben.
function S.fit(job, place)
	local dev, off, bad = deviations(job, place, {}), {}, 0
	for i = 1, #dev, 2 do
		local d = sqrt(dev[i] * dev[i] + dev[i + 1] * dev[i + 1])
		off[#off + 1] = d
		if d > FAR_OFF then bad = bad + 1 end
	end
	table.sort(off)
	return off[math.floor(#off / 2) + 1], bad, off[math.ceil(#off * 0.8)]
end

-- Wie genau die Ablesungen den Ort der Kamera festlegen, nach einem S.refine: seine Streuung in Yards, wenn jede um
-- eine Einheit danebenliegt. Liegen fast alle Ziele neben und hinter der Kamera, ist sie gross; dann passt auch ein Ort
-- weit daneben noch auf Bruchteile einer Einheit.
function S.spread(job, place)
	local dev = deviations(job, place, {})
	local matrix = equations(job, place, dev, slopes(job, place, dev))
	local sum = 0
	for row = 1, 3 do
		local unit = {}
		for a = 1, #job.free do unit[a] = a == row and 1 or 0 end
		local column = solve(matrix, unit, 0)
		if not column then return math.huge end
		sum = sum + column[row]
	end
	return sqrt(sum) / job.scale
end

-- Wie viele der Ziele vor der Kamera liegen. Bei null bleibt die Lage unbestimmt: Neben und hinter der Kamera verraet
-- eine Marke nur, in welcher Richtung ihr Ziel liegt, und die aendert sich nicht, wenn die Kamera entlang ihrer
-- Hochachse wandert. Bei steilem Blick sind das schnell hundert Yards daneben.
function S.ahead(job, place)
	local sinYaw, cosYaw, sinTilt, cosTilt = sin(place[YAW]), cos(place[YAW]), sin(place[TILT]), cos(place[TILT])
	local count = 0
	for _, r in ipairs(job.readings) do
		local north, west, height = r.north - place[NORTH], r.west - place[WEST], r.height - place[HEIGHT]
		local ahead = cosTilt * (north * cosYaw + west * sinYaw) - sinTilt * height
		if abs(math.atan2(north * sinYaw - west * cosYaw, ahead)) <= place[EDGE] then count = count + 1 end
	end
	return count
end

-- Die Fuesse der Figur, wenn die Kamera um den vollen Abstand zoom hinter ihr steht.
function S.feet(place, zoom)
	local level = cos(place[TILT]) * zoom
	return place[NORTH] + level * cos(place[YAW]), place[WEST] + level * sin(place[YAW]),
		place[HEIGHT] - sin(place[TILT]) * zoom - EYES
end

-- Umgekehrt: setzt die Kamera hinter eine Figur, die bei (north, west, height) steht.
function S.behind(place, north, west, height, zoom)
	local level = cos(place[TILT]) * zoom
	place[NORTH], place[WEST] = north - level * cos(place[YAW]), west - level * sin(place[YAW])
	place[HEIGHT] = height + EYES + sin(place[TILT]) * zoom
	return place
end
